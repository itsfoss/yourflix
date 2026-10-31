import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import 'config.dart';
import 'filename_parser.dart';
import 'models.dart';
import 'paths.dart';
import 'tmdb.dart';

/// Something the user can press play on: a file plus where to start.
class PlayTarget {
  final LibraryItem item;
  final String path;
  final EpisodeFile? episode;
  final WatchProgress? progress;

  const PlayTarget(this.item, this.path, {this.episode, this.progress});

  bool get isResume => progress?.started ?? false;
}

/// App state: config, the scanned library, metadata matching and watch progress.
class Library extends ChangeNotifier {
  AppConfig config = AppConfig();
  List<LibraryItem> items = [];
  Map<String, WatchProgress> progress = {};

  bool scanning = false;
  String status = '';
  Timer? _saveTimer;

  Tmdb? get tmdb => config.hasTmdbKey ? Tmdb(config.tmdbKey, language: config.language) : null;

  List<LibraryItem> get movies => items.where((i) => !i.isShow).toList()..sort(_byTitle);
  List<LibraryItem> get shows => items.where((i) => i.isShow).toList()..sort(_byTitle);
  List<LibraryItem> get recentlyAdded => [...items]..sort((a, b) => b.added.compareTo(a.added));

  static int _byTitle(LibraryItem a, LibraryItem b) => a.title.toLowerCase().compareTo(b.title.toLowerCase());

  Future<void> load() async {
    config = await AppConfig.load();
    try {
      final lib = File(AppPaths.libraryFile);
      if (await lib.exists()) {
        final list = jsonDecode(await lib.readAsString()) as List;
        items = list.map((j) => LibraryItem.fromJson(j)).toList();
      }
      final prog = File(AppPaths.progressFile);
      if (await prog.exists()) {
        final map = jsonDecode(await prog.readAsString()) as Map<String, dynamic>;
        progress = map.map((k, v) => MapEntry(k, WatchProgress.fromJson(v)));
      }
    } catch (e) {
      debugPrint('Failed to load library: $e');
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------- settings

  Future<void> setTmdbKey(String key) async {
    config.tmdbKey = key.trim();
    await config.save();
    notifyListeners();
    // Items scanned without a key never got a chance to match.
    for (final i in items) {
      if (i.meta == null) i.matchAttempted = false;
    }
    unawaited(matchAll());
  }

  Future<void> addLibrary(String dir) async {
    if (config.libraries.contains(dir)) return;
    config.libraries.add(dir);
    await config.save();
    notifyListeners();
    await scan();
  }

  Future<void> removeLibrary(String dir) async {
    config.libraries.remove(dir);
    await config.save();
    await scan();
  }

  // ---------------------------------------------------------------- scanning

  Future<void> scan() async {
    if (scanning) return;
    scanning = true;
    _setStatus('Scanning folders…');

    final existing = {for (final i in items) i.id: i};
    final found = <String, LibraryItem>{};

    for (final root in config.libraries) {
      await for (final file in _videoFiles(root)) {
        final parsed = parseVideoPath(file.path);
        if (parsed.isEpisode) {
          final id = 'show:${normalizeTitle(parsed.title)}';
          final show = found.putIfAbsent(id, () {
            final old = existing[id];
            return LibraryItem(
              id: id, kind: MediaKind.show, parsedTitle: parsed.title, parsedYear: parsed.year,
              added: old?.added, meta: old?.meta, matchAttempted: old?.matchAttempted ?? false,
            );
          });
          if (!show.episodes.any((e) => e.season == parsed.season && e.episode == parsed.episode)) {
            show.episodes.add(EpisodeFile(file.path, parsed.season!, parsed.episode!));
          }
        } else {
          final id = 'movie:${file.path}';
          final old = existing[id];
          found[id] = LibraryItem(
            id: id, kind: MediaKind.movie, parsedTitle: parsed.title, parsedYear: parsed.year,
            moviePath: file.path, added: old?.added, meta: old?.meta, matchAttempted: old?.matchAttempted ?? false,
          );
        }
      }
    }

    for (final show in found.values.where((i) => i.isShow)) {
      show.sortEpisodes();
    }
    items = found.values.toList();
    scanning = false;
    _setStatus('');
    await _saveLibrary();
    await matchAll();
  }

  Stream<File> _videoFiles(String root) async* {
    final dir = Directory(root);
    if (!await dir.exists()) return;
    try {
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is! File) continue;
        final rel = p.relative(entity.path, from: root);
        if (p.split(rel).any((part) => part.startsWith('.'))) continue;
        if (!videoExtensions.contains(p.extension(entity.path).toLowerCase())) continue;
        final name = p.basename(entity.path).toLowerCase();
        if (name.contains('sample') && (await entity.length()) < 300 * 1024 * 1024) continue;
        yield entity;
      }
    } on FileSystemException catch (e) {
      debugPrint('Skipping unreadable folder: $e');
    }
  }

  // ---------------------------------------------------------------- metadata

  bool _matching = false;

  /// Fetch TMDB metadata for anything that doesn't have it yet.
  Future<void> matchAll() async {
    final api = tmdb;
    if (api == null || _matching) return;
    _matching = true;
    try {
      final todo = items.where((i) => i.meta == null && !i.matchAttempted).toList();
      for (var n = 0; n < todo.length; n++) {
        final item = todo[n];
        _setStatus('Fetching details ${n + 1}/${todo.length}: ${item.parsedTitle}');
        try {
          final hit = await api.bestMatch(item.parsedTitle, item.kind, year: item.parsedYear);
          if (hit != null) item.meta = await _details(api, item, hit.id);
          item.matchAttempted = true;
        } on TmdbException catch (e) {
          _setStatus(e.message);
          if (e.message.contains('rejected')) return;
        } catch (e) {
          debugPrint('Match failed for ${item.parsedTitle}: $e');
        }
        if (n % 5 == 4) await _saveLibrary();
        notifyListeners();
      }
      // Shows already matched may have new seasons on disk.
      for (final show in items.where((i) => i.isShow && i.meta != null)) {
        final missing = show.seasons.where((s) => !show.meta!.episodes.keys.any((k) => k.startsWith('$s:')));
        if (missing.isNotEmpty) show.meta = await _withSeasons(api, show.meta!, missing);
      }
      _setStatus('');
      await _saveLibrary();
    } finally {
      _matching = false;
    }
  }

  Future<Metadata> _details(Tmdb api, LibraryItem item, int tmdbId) async {
    if (!item.isShow) return api.movie(tmdbId);
    return _withSeasons(api, await api.show(tmdbId), item.seasons);
  }

  Future<Metadata> _withSeasons(Tmdb api, Metadata meta, Iterable<int> seasons) async {
    final eps = Map<String, EpisodeMeta>.from(meta.episodes);
    for (final s in seasons) {
      try {
        eps.addAll(await api.season(meta.tmdbId, s));
      } catch (_) {}
    }
    return meta.withEpisodes(eps);
  }

  /// User picked a different TMDB entry in "Fix match".
  Future<void> rematch(LibraryItem item, SearchResult result) async {
    final api = tmdb;
    if (api == null) return;
    item.meta = await _details(api, item, result.id);
    item.matchAttempted = true;
    notifyListeners();
    await _saveLibrary();
  }

  Future<void> refreshMetadata() async {
    for (final i in items) {
      i.meta = null;
      i.matchAttempted = false;
    }
    notifyListeners();
    await matchAll();
  }

  // ---------------------------------------------------------------- progress

  void updateProgress(String path, Duration position, Duration duration) {
    if (duration.inMilliseconds <= 0) return;
    progress[path] = WatchProgress(position.inMilliseconds, duration.inMilliseconds, DateTime.now());
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(seconds: 2), _saveProgress);
  }

  void setWatched(String path, bool watched) {
    if (watched) {
      final d = progress[path]?.durationMs ?? 1;
      progress[path] = WatchProgress(d, d, DateTime.now());
    } else {
      progress.remove(path);
    }
    notifyListeners();
    _saveProgress();
  }

  EpisodeFile? nextEpisode(LibraryItem show, String path) {
    final i = show.episodes.indexWhere((e) => e.path == path);
    return (i >= 0 && i + 1 < show.episodes.length) ? show.episodes[i + 1] : null;
  }

  /// What "Play" should do for an item: resume, play the next episode, or start from the top.
  PlayTarget? playTarget(LibraryItem item) {
    if (!item.isShow) {
      return item.moviePath == null ? null : PlayTarget(item, item.moviePath!, progress: progress[item.moviePath]);
    }
    if (item.episodes.isEmpty) return null;
    final watched = item.episodes.where((e) => progress[e.path] != null).toList()
      ..sort((a, b) => progress[b.path]!.updated.compareTo(progress[a.path]!.updated));
    if (watched.isEmpty) return PlayTarget(item, item.episodes.first.path, episode: item.episodes.first);
    final last = watched.first;
    final lp = progress[last.path]!;
    if (!lp.finished) return PlayTarget(item, last.path, episode: last, progress: lp);
    final next = nextEpisode(item, last.path) ?? item.episodes.first;
    return PlayTarget(item, next.path, episode: next);
  }

  /// Items with something half-watched (or a next episode waiting), most recent first.
  List<PlayTarget> get continueWatching {
    final out = <(DateTime, PlayTarget)>[];
    final cutoff = DateTime.now().subtract(const Duration(days: 90));
    for (final item in items) {
      final times = item.allPaths.map((p) => progress[p]).whereType<WatchProgress>().where((w) => w.updated.isAfter(cutoff));
      if (times.isEmpty) continue;
      final latest = times.map((w) => w.updated).reduce((a, b) => a.isAfter(b) ? a : b);
      final target = playTarget(item);
      if (target == null) continue;
      final finishedMovie = !item.isShow && (target.progress?.finished ?? false);
      final finishedShow = item.isShow && item.episodes.every((e) => progress[e.path]?.finished ?? false);
      if (finishedMovie || finishedShow) continue;
      out.add((latest, target));
    }
    out.sort((a, b) => b.$1.compareTo(a.$1));
    return out.map((e) => e.$2).toList();
  }

  // ---------------------------------------------------------------- persistence

  void _setStatus(String s) {
    status = s;
    notifyListeners();
  }

  Future<void> _saveLibrary() => _writeJson(AppPaths.libraryFile, items.map((i) => i.toJson()).toList());

  Future<void> _saveProgress() => _writeJson(AppPaths.progressFile, progress.map((k, v) => MapEntry(k, v.toJson())));

  Future<void> _writeJson(String path, Object data) async {
    final file = File(path);
    await file.parent.create(recursive: true);
    final tmp = File('$path.tmp');
    await tmp.writeAsString(jsonEncode(data), flush: true);
    await tmp.rename(path);
  }

  Future<void> flush() async {
    _saveTimer?.cancel();
    await _saveProgress();
  }
}
