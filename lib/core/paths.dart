import 'dart:io';

import 'package:path/path.dart' as p;

/// XDG base directories for YourFlix.
class AppPaths {
  static String get _home => Platform.environment['HOME'] ?? '.';

  static String _xdg(String variable, String fallback) {
    final value = Platform.environment[variable];
    return (value != null && value.isNotEmpty) ? value : p.join(_home, fallback);
  }

  static String get configDir => p.join(_xdg('XDG_CONFIG_HOME', '.config'), 'yourflix');
  static String get dataDir => p.join(_xdg('XDG_DATA_HOME', '.local/share'), 'yourflix');
  static String get cacheDir => p.join(_xdg('XDG_CACHE_HOME', '.cache'), 'yourflix');

  static String get configFile => p.join(configDir, 'config.json');
  static String get libraryFile => p.join(dataDir, 'library.json');
  static String get progressFile => p.join(dataDir, 'progress.json');
  static String get imageCacheDir => p.join(cacheDir, 'images');
}
