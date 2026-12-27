import 'dart:io';
import 'dart:isolate';

import 'paths.dart';

/// How much disk space YourFlix's own files take. Video files aren't counted.
class StorageUsage {
  final int imageBytes;
  final int imageCount;
  final int libraryBytes;
  final int settingsBytes;

  const StorageUsage(this.imageBytes, this.imageCount, this.libraryBytes, this.settingsBytes);

  int get totalBytes => imageBytes + libraryBytes + settingsBytes;

  /// Adds up the files in a background isolate, so a big image cache never
  /// makes the interface stutter.
  static Future<StorageUsage> measure() {
    final images = AppPaths.imageCacheDir;
    final data = AppPaths.dataDir;
    final config = AppPaths.configDir;
    return Isolate.run(() {
      final (imageBytes, imageCount) = _sum(images);
      final (libraryBytes, _) = _sum(data);
      final (settingsBytes, _) = _sum(config);
      return StorageUsage(imageBytes, imageCount, libraryBytes, settingsBytes);
    });
  }

  static (int, int) _sum(String path) {
    final dir = Directory(path);
    if (!dir.existsSync()) return (0, 0);
    var bytes = 0;
    var count = 0;
    for (final entity in dir.listSync(recursive: true, followLinks: false)) {
      if (entity is File) {
        try {
          bytes += entity.lengthSync();
          count++;
        } catch (_) {
          // Removed while we were counting.
        }
      }
    }
    return (bytes, count);
  }

  /// 1536 -> "1.5 KB", 5242880 -> "5.0 MB".
  static String format(int bytes) {
    const units = ['bytes', 'KB', 'MB', 'GB'];
    var value = bytes.toDouble();
    var unit = 0;
    while (value >= 1024 && unit < units.length - 1) {
      value /= 1024;
      unit++;
    }
    return unit == 0 ? '$bytes bytes' : '${value.toStringAsFixed(1)} ${units[unit]}';
  }
}
