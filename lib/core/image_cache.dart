import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;

import 'paths.dart';

/// Disk cache for TMDB images, so posters load instantly and work offline.
class DiskImageCache {
  static final _inFlight = <String, Future<File?>>{};
  static final _client = http.Client();

  static Future<File?> get(String url) {
    // The callback must not return the removed future: whenComplete would wait for it,
    // and it is this same future, so it would never complete.
    return _inFlight.putIfAbsent(url, () => _fetch(url).whenComplete(() {
          _inFlight.remove(url);
        }));
  }

  // Background downloads queued by [prefetch].
  static final _queue = <String>[];
  static final _queued = <String>{};
  static int _workers = 0;
  static int _failuresInARow = 0;
  static const _maxWorkers = 4;
  static const _giveUpAfter = 8;

  /// Download these images in the background, a few at a time, skipping any already on disk.
  /// After several failures in a row (offline, or TMDB blocked) the rest of the queue is
  /// dropped; the next library scan queues whatever is still missing.
  static void prefetch(Iterable<String> urls) {
    for (final url in urls) {
      if (_queued.contains(url) || _fileFor(url).existsSync()) continue;
      _queued.add(url);
      _queue.add(url);
    }
    while (_workers < _maxWorkers && _queue.isNotEmpty) {
      _workers++;
      unawaited(_work());
    }
  }

  static Future<void> _work() async {
    try {
      while (_queue.isNotEmpty) {
        final url = _queue.removeAt(0);
        final file = await get(url);
        _queued.remove(url);
        _failuresInARow = file == null ? _failuresInARow + 1 : 0;
        if (_failuresInARow >= _giveUpAfter) {
          _queued.removeAll(_queue);
          _queue.clear();
          _failuresInARow = 0;
        }
      }
    } finally {
      _workers--;
    }
  }

  static File? cachedSync(String url) {
    final file = _fileFor(url);
    return file.existsSync() ? file : null;
  }

  static File _fileFor(String url) {
    final name = sha1.convert(url.codeUnits).toString();
    return File(p.join(AppPaths.imageCacheDir, '$name${p.extension(url)}'));
  }

  static Future<File?> _fetch(String url) async {
    final file = _fileFor(url);
    if (await file.exists()) return file;
    try {
      final res = await _client.get(Uri.parse(url)).timeout(const Duration(seconds: 20));
      if (res.statusCode != 200) return null;
      await file.parent.create(recursive: true);
      final tmp = File('${file.path}.part');
      await tmp.writeAsBytes(res.bodyBytes, flush: true);
      await tmp.rename(file.path);
      return file;
    } catch (_) {
      return null;
    }
  }
}
