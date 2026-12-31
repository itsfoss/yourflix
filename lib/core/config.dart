import 'dart:convert';
import 'dart:io';

import 'models.dart';
import 'paths.dart';

/// User settings, stored in ~/.config/yourflix/config.json (mode 0600,
/// because it holds API keys).
class AppConfig {
  String tmdbKey;

  /// The user's own OMDb key, for IMDb data.
  String omdbKey;

  /// The source the user picked. IMDb only takes effect with an OMDb key.
  MetaSource preferredSource;
  List<String> libraries;

  /// Language for details from TMDB. The interface itself is in English.
  String language;

  /// Ask GitHub once a day whether a newer version is out.
  bool checkUpdates;

  /// Draw videos with the graphics card. Off is slower, but gets around drivers
  /// that show a black or garbled picture.
  bool hardwareVideo;

  /// When GitHub was last asked, and the newest version it reported.
  DateTime? lastUpdateCheck;
  String latestVersion;

  /// A version the user chose to skip; its notice isn't shown again.
  String skippedVersion;

  AppConfig({
    this.tmdbKey = '',
    this.omdbKey = '',
    this.preferredSource = MetaSource.tmdb,
    List<String>? libraries,
    this.language = defaultLanguage,
    this.checkUpdates = true,
    this.hardwareVideo = true,
    this.lastUpdateCheck,
    this.latestVersion = '',
    this.skippedVersion = '',
  })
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

  bool get hasOmdbKey => omdbKey.trim().isNotEmpty;

  /// The source actually used: IMDb only when picked and an OMDb key is set, else TMDB.
  MetaSource get effectiveSource =>
      preferredSource == MetaSource.imdb && hasOmdbKey ? MetaSource.imdb : MetaSource.tmdb;

  static Future<AppConfig> load() async {
    final file = File(AppPaths.configFile);
    if (!await file.exists()) return AppConfig();
    try {
      return AppConfig.fromJson(jsonDecode(await file.readAsString()) as Map<String, dynamic>);
    } catch (_) {
      return AppConfig();
    }
  }

  factory AppConfig.fromJson(Map<String, dynamic> json) => AppConfig(
        tmdbKey: json['tmdbKey'] as String? ?? '',
        omdbKey: json['omdbKey'] as String? ?? '',
        preferredSource: MetaSource.parse(json['preferredSource'] as String?),
        libraries: (json['libraries'] as List?)?.cast<String>() ?? [],
        language: json['language'] as String? ?? defaultLanguage,
        checkUpdates: json['checkUpdates'] as bool? ?? true,
        hardwareVideo: json['hardwareVideo'] as bool? ?? true,
        lastUpdateCheck: DateTime.tryParse(json['lastUpdateCheck'] as String? ?? ''),
        latestVersion: json['latestVersion'] as String? ?? '',
        skippedVersion: json['skippedVersion'] as String? ?? '',
      );

  Map<String, dynamic> toJson() => {
        'tmdbKey': tmdbKey,
        'omdbKey': omdbKey,
        'preferredSource': preferredSource.name,
        'libraries': libraries,
        'language': language,
        'checkUpdates': checkUpdates,
        'hardwareVideo': hardwareVideo,
        if (lastUpdateCheck != null) 'lastUpdateCheck': lastUpdateCheck!.toIso8601String(),
        'latestVersion': latestVersion,
        'skippedVersion': skippedVersion,
      };

  Future<void> save() async {
    final file = File(AppPaths.configFile);
    await file.parent.create(recursive: true);
    final json = const JsonEncoder.withIndent('  ').convert(toJson());
    // Write to a temp file and rename, so a crash never leaves a half-written config.
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(json, flush: true);
    // Windows has no chmod; the AppData folder is already private to the user.
    if (!Platform.isWindows) await Process.run('chmod', ['600', tmp.path]);
    await tmp.rename(file.path);
  }
}
