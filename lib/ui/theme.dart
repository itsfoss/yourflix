import 'package:flutter/material.dart';

import '../core/library.dart';

class YF {
  static const background = Color(0xFF101014);
  static const surface = Color(0xFF1C1C22);
  static const surfaceHigh = Color(0xFF2A2A32);
  static const accent = Color(0xFFE5383B);
  static const text = Color(0xFFF2F2F5);
  static const textDim = Color(0xFFA6A6B0);
  static const gutter = 48.0;

  static ThemeData theme() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.dark,
        primary: accent,
        surface: surface,
      ),
      scaffoldBackgroundColor: background,
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(bodyColor: text, displayColor: text),
      sliderTheme: const SliderThemeData(
        activeTrackColor: accent,
        thumbColor: accent,
        inactiveTrackColor: Color(0x55FFFFFF),
        trackHeight: 3,
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }
}

/// Gives every widget below it access to the [Library].
class LibraryScope extends InheritedNotifier<Library> {
  const LibraryScope({super.key, required Library library, required super.child}) : super(notifier: library);

  static Library of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LibraryScope>()!.notifier!;

  /// Access without rebuilding when the library changes.
  static Library read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<LibraryScope>()!.notifier!;
}
