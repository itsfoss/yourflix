import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yourflix/core/library.dart';
import 'package:yourflix/core/models.dart';
import 'package:yourflix/ui/theme.dart';
import 'package:yourflix/ui/widgets.dart';

// Keep widget tests away from the user's saved progress.
class _RecordingLibrary extends Library {
  final changes = <(String, bool)>[];

  @override
  void setWatched(String path, bool watched) => changes.add((path, watched));
}

final _movie = LibraryItem(id: 'movie:a', kind: MediaKind.movie, parsedTitle: 'Sintel', moviePath: '/a.mkv');
final _show = LibraryItem(
  id: 'show:a',
  kind: MediaKind.show,
  parsedTitle: 'Pioneer One',
  episodes: const [EpisodeFile('/ep1.mkv', 1, 1), EpisodeFile('/ep2.mkv', 1, 2)],
);
final _remove = find.byTooltip('Remove from Continue Watching');
final _reset = find.byTooltip('Reset episode progress');

Future<_RecordingLibrary> _pumpCard(WidgetTester tester, LibraryItem item, {int? episodePosition}) async {
  final lib = _RecordingLibrary()..items = [item];
  final now = DateTime.now();
  if (item.isShow) {
    lib.progress[item.episodes.first.path] = WatchProgress(100000, 100000, now.subtract(const Duration(minutes: 5)));
    if (episodePosition != null) {
      lib.progress[item.episodes.last.path] = WatchProgress(episodePosition, 100000, now);
    }
  } else {
    lib.progress[item.moviePath!] = WatchProgress(50000, 100000, now);
  }
  await tester.pumpWidget(LibraryScope(
    library: lib,
    child: MaterialApp(theme: YF.theme(), home: Scaffold(body: Center(child: ContinueCard(lib.continueWatching.single)))),
  ));
  return lib;
}

Future<TestGesture> _hover(WidgetTester tester) async {
  final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await mouse.addPointer();
  addTearDown(mouse.removePointer);
  await mouse.moveTo(tester.getCenter(find.byType(ContinueCard)));
  await tester.pumpAndSettle();
  return mouse;
}

void main() {
  testWidgets('a movie offers removal on hover and only resets progress after confirmation', (tester) async {
    final lib = await _pumpCard(tester, _movie);
    expect(_remove, findsNothing);
    final mouse = await _hover(tester);
    expect(_remove, findsOneWidget);
    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(_remove, findsNothing);

    for (final action in ['Cancel', 'Remove']) {
      await mouse.moveTo(tester.getCenter(find.byType(ContinueCard)));
      await tester.pumpAndSettle();
      await tester.tap(_remove);
      await tester.pumpAndSettle();
      expect(find.descendant(of: find.byType(AlertDialog), matching: find.textContaining('Sintel')), findsOneWidget);
      expect(lib.changes, isEmpty);
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    }
    expect(lib.changes, [('/a.mkv', false)]);
  });

  testWidgets('Tab reveals the movie action and Escape dismisses the confirmation', (tester) async {
    final lib = await _pumpCard(tester, _movie);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(_remove, findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(lib.changes, isEmpty);
  });

  testWidgets('a few seconds of playback can be reset for just the current episode', (tester) async {
    final lib = await _pumpCard(tester, _show, episodePosition: 2500);
    expect(_reset, findsNothing);
    await _hover(tester);
    expect(_remove, findsNothing);
    for (final action in ['Cancel', 'Reset']) {
      await tester.tap(_reset);
      await tester.pumpAndSettle();
      expect(find.text('Reset episode progress?'), findsOneWidget);
      expect(find.textContaining('“Pioneer One” S01E02'), findsOneWidget);
      expect(lib.changes, isEmpty);
      await tester.tap(find.text(action));
      await tester.pumpAndSettle();
    }
    expect(lib.changes, [('/ep2.mkv', false)]);
  });

  for (final position in [null, 0]) {
    testWidgets('next episode has no reset action with position $position', (tester) async {
      await _pumpCard(tester, _show, episodePosition: position);
      await _hover(tester);
      expect(find.text('S01E02'), findsOneWidget);
      expect(find.byIcon(Icons.close, skipOffstage: false), findsNothing);
    });
  }
}
