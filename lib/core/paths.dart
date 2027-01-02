import 'dart:io';

import 'package:path/path.dart' as p;

/// Where YourFlix keeps its files: the XDG base directories on Linux, and the
/// AppData folders on Windows.
class AppPaths {
  static String? _env(String variable) {
    final value = Platform.environment[variable];
    return (value != null && value.isNotEmpty) ? value : null;
  }

  static String _xdg(String variable, String fallback) =>
      _env(variable) ?? p.join(_env('HOME') ?? '.', fallback);

  /// %APPDATA% follows a roaming Windows profile, so only settings go there.
  static String get _roaming =>
      _env('APPDATA') ?? p.join(_env('USERPROFILE') ?? '.', 'AppData', 'Roaming');
  static String get _local =>
      _env('LOCALAPPDATA') ?? p.join(_env('USERPROFILE') ?? '.', 'AppData', 'Local');

  static String get configDir => Platform.isWindows
      ? p.join(_roaming, 'YourFlix')
      : p.join(_xdg('XDG_CONFIG_HOME', '.config'), 'yourflix');
  static String get dataDir => Platform.isWindows
      ? p.join(_local, 'YourFlix', 'data')
      : p.join(_xdg('XDG_DATA_HOME', '.local/share'), 'yourflix');
  static String get cacheDir => Platform.isWindows
      ? p.join(_local, 'YourFlix', 'cache')
      : p.join(_xdg('XDG_CACHE_HOME', '.cache'), 'yourflix');

  static String get configFile => p.join(configDir, 'config.json');
  static String get libraryFile => p.join(dataDir, 'library.json');
  static String get progressFile => p.join(dataDir, 'progress.json');
  static String get ratingsFile => p.join(dataDir, 'ratings.json');
  static String get imageCacheDir => p.join(cacheDir, 'images');
}
