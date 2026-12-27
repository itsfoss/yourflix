import 'dart:convert';
import 'dart:io';

import 'paths.dart';

/// User settings, stored in ~/.config/yourflix/config.json (mode 0600,
/// because it holds API keys).
class AppConfig {
  String tmdbKey;
  List<String> libraries;
  String language;

  AppConfig({this.tmdbKey = '', List<String>? libraries, this.language = 'en-US'})
      : libraries = libraries ?? [];

  /// TMDB key compiled into the app with --dart-define=TMDB_KEY=…, the way Jellyfin
  /// ships one. Empty in builds made without it. The user's own key, if set, wins.
  static const builtInTmdbKey = String.fromEnvironment('TMDB_KEY');

  bool get hasOwnTmdbKey => tmdbKey.trim().isNotEmpty;
  static bool get hasBuiltInTmdbKey => builtInTmdbKey.isNotEmpty;

  /// The key actually used: the user's own, else the built-in one, else empty.
  String get effectiveTmdbKey => hasOwnTmdbKey ? tmdbKey.trim() : builtInTmdbKey;
  bool get hasTmdbKey => effectiveTmdbKey.isNotEmpty;
  bool get usingBuiltInTmdbKey => !hasOwnTmdbKey && hasBuiltInTmdbKey;

  static Future<AppConfig> load() async {
    final file = File(AppPaths.configFile);
    if (!await file.exists()) return AppConfig();
    try {
      final json = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      return AppConfig(
        tmdbKey: json['tmdbKey'] as String? ?? '',
        libraries: (json['libraries'] as List?)?.cast<String>() ?? [],
        language: json['language'] as String? ?? 'en-US',
      );
    } catch (_) {
      return AppConfig();
    }
  }

  Future<void> save() async {
    final file = File(AppPaths.configFile);
    await file.parent.create(recursive: true);
    final json = const JsonEncoder.withIndent('  ').convert({
      'tmdbKey': tmdbKey,
      'libraries': libraries,
      'language': language,
    });
    // Write to a temp file and rename, so a crash never leaves a half-written config.
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(json, flush: true);
    await Process.run('chmod', ['600', tmp.path]);
    await tmp.rename(file.path);
  }
}
