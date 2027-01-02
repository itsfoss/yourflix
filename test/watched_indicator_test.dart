import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yourflix/core/library.dart';
import 'package:yourflix/core/models.dart';
import 'package:yourflix/ui/details_page.dart';
import 'package:yourflix/ui/theme.dart';
import 'package:yourflix/ui/widgets.dart';

// Record the button actions without writing to the user's progress file.
class _RecordingLibrary extends Library {
  final changes = <(String, bool)>[];

  @override
  void setWatched(String path, bool watched) => changes.add((path, watched));
}

Future<void> _pumpPoster(WidgetTester tester, Library library, LibraryItem item) {
  return tester.pumpWidget(LibraryScope(
    library: library,
    child: MaterialApp(theme: YF.theme(), home: Scaffold(body: Center(child: PosterCard(item)))),
  ));
}

void main() {
  testWidgets('a movie poster replaces its progress bar with a watched check at 92%', (tester) async {
    final movie = LibraryItem(id: 'movie:a', kind: MediaKind.movie, parsedTitle: 'Sintel', moviePath: '/a.mkv');
    final library = Library()..items = [movie];

    await _pumpPoster(tester, library, movie);
    expect(find.byTooltip('Watched'), findsNothing);
    expect(find.byType(ThinProgress), findsNothing);

    library.progress['/a.mkv'] = WatchProgress(91000, 100000, DateTime.now());
    await _pumpPoster(tester, library, movie);
    expect(find.byTooltip('Watched'), findsNothing);
    expect(find.byType(ThinProgress), findsOneWidget);
    expect(library.continueWatching, hasLength(1));

    library.progress['/a.mkv'] = WatchProgress(92000, 100000, DateTime.now());
    await _pumpPoster(tester, library, movie);
    expect(find.byTooltip('Watched'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    expect(find.byType(ThinProgress), findsNothing);
    expect(library.continueWatching, isEmpty);
  });

  testWidgets('a show needs at least one episode and all local episodes watched', (tester) async {
    final show = LibraryItem(id: 'show:a', kind: MediaKind.show, parsedTitle: 'Pioneer One');
    final library = Library()..items = [show];
    expect(library.isWatched(show), isFalse);

    show.episodes.addAll(const [EpisodeFile('/a.mkv', 1, 1), EpisodeFile('/b.mkv', 2, 1)]);
    library.progress['/a.mkv'] = WatchProgress(1, 1, DateTime.now());
    await _pumpPoster(tester, library, show);
    expect(find.byTooltip('Watched'), findsNothing);
    expect(library.continueWatching, hasLength(1));

    library.progress['/b.mkv'] = WatchProgress(1, 1, DateTime.now());
    await _pumpPoster(tester, library, show);
    expect(find.byTooltip('Watched'), findsOneWidget);
    expect(library.continueWatching, isEmpty);

    show.episodes.add(const EpisodeFile('/c.mkv', 2, 2));
    await _pumpPoster(tester, library, show);
    expect(find.byTooltip('Watched'), findsNothing);
  });

  testWidgets('episode buttons mark the selected episode without opening the player', (tester) async {
    final show = LibraryItem(
      id: 'show:a',
      kind: MediaKind.show,
      parsedTitle: 'Pioneer One',
      episodes: const [EpisodeFile('/a.mkv', 1, 1), EpisodeFile('/b.mkv', 1, 2)],
    );
    final library = _RecordingLibrary()..items = [show];
    library.progress['/a.mkv'] = WatchProgress(1, 1, DateTime.now());
    await tester.pumpWidget(LibraryScope(
      library: library,
      child: MaterialApp(theme: YF.theme(), home: DetailsPage(item: show)),
    ));

    for (final action in ['Mark as unwatched', 'Mark as watched']) {
      final button = find.byTooltip(action);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.byType(DetailsPage), findsOneWidget);
    }
    expect(library.changes, [('/a.mkv', false), ('/b.mkv', true)]);
  });
}
