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

  bool get hasTmdbKey => tmdbKey.trim().isNotEmpty;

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
