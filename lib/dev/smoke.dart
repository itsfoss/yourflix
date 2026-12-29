import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../core/library.dart';
import '../ui/genres_page.dart';
import '../ui/widgets.dart';

/// Debug-only smoke test: with YOURFLIX_SMOKE_DIR set, walks home → genres → details →
/// player and saves a PNG of each screen there, then exits. Lets UI changes be checked without a person
/// clicking through the app.
class SmokeRunner {
  static final boundaryKey = GlobalKey();
  static final navigatorKey = GlobalKey<NavigatorState>();

  static String? get dir => kDebugMode ? Platform.environment['YOURFLIX_SMOKE_DIR'] : null;

  static Future<void> run(Library lib) async {
    final out = dir;
    if (out == null) return;
    await Directory(out).create(recursive: true);
    final log = File(p.join(out, 'smoke.log'));
    void note(String s) => log.writeAsStringSync('$s\n', mode: FileMode.append);

    await _waitFor(() => !lib.scanning && lib.status.isEmpty, const Duration(seconds: 60));
    await Future.delayed(const Duration(seconds: 3));
    await _shot(out, '1-home');
    note('items: ${lib.items.map((i) => '${i.title} (${i.meta?.tmdbId})').join(', ')}');

    navigatorKey.currentState!.push(MaterialPageRoute(builder: (_) => const GenresPage()));
    await Future.delayed(const Duration(seconds: 2));
    await _shot(out, '2-genres');
    navigatorKey.currentState!.pop();

    final item = lib.items.firstOrNull;
    if (item != null) {
      openDetails(navigatorKey.currentContext!, item);
      await Future.delayed(const Duration(seconds: 3));
      await _shot(out, '3-details');

      final target = lib.playTarget(item);
      if (target != null) {
        openPlayer(navigatorKey.currentContext!, target);
        await Future.delayed(const Duration(seconds: 8));
        await _shot(out, '4-player');
        navigatorKey.currentState!.pop();
        await Future.delayed(const Duration(seconds: 1));
        note('progress: ${lib.progress[target.path]?.toJson()}');
      }
    }
    note('done');
    exit(0);
  }

  static Future<void> _waitFor(bool Function() test, Duration timeout) async {
    final end = DateTime.now().add(timeout);
    while (!test() && DateTime.now().isBefore(end)) {
      await Future.delayed(const Duration(milliseconds: 300));
    }
  }

  static Future<void> _shot(String out, String name) async {
    final boundary = boundaryKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    await File(p.join(out, '$name.png')).writeAsBytes(bytes!.buffer.asUint8List());
  }
}
