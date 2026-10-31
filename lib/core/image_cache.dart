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
    return _inFlight.putIfAbsent(url, () => _fetch(url).whenComplete(() => _inFlight.remove(url)));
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
