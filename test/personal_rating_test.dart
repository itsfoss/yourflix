import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yourflix/core/library.dart';
import 'package:yourflix/core/models.dart';
import 'package:yourflix/ui/details_page.dart';
import 'package:yourflix/ui/personal_rating.dart';
import 'package:yourflix/ui/theme.dart';
import 'package:yourflix/ui/widgets.dart';

// Keep widget tests away from the user's saved ratings.
class _TestLibrary extends Library {
  @override
  Future<void> setRating(String key, double? rating) async {
    if (rating == null) {
      ratings.remove(key);
    } else {
      ratings[key] = rating;
    }
    notifyListeners();
  }
}

final _movie = LibraryItem(id: 'movie:a', kind: MediaKind.movie, parsedTitle: 'Sintel', moviePath: '/a.mkv');

Future<void> _pump(WidgetTester tester, Library library, Widget child) {
  return tester.pumpWidget(LibraryScope(
    library: library,
    child: MaterialApp(theme: YF.theme(), home: Scaffold(body: Center(child: child))),
  ));
}

void main() {
  testWidgets('a movie without metadata can be rated, changed and cleared', (tester) async {
    final lib = _TestLibrary();
    await _pump(tester, lib, DetailsPage(item: _movie));
    expect(find.text('Your rating'), findsOneWidget);
    expect(find.byTooltip('Clear rating'), findsNothing);
    final stars = tester.getRect(find.byType(RatingStars));
    for (var step = 1; step <= 10; step++) {
      await tester.tapAt(Offset(stars.left + stars.width * (step - 0.5) / 10, stars.center.dy));
      await tester.pumpAndSettle();
      expect(lib.ratings['/a.mkv'], step / 2);
      expect(find.byIcon(Icons.star_half_rounded), step.isOdd ? findsOneWidget : findsNothing);
    }
    await tester.tap(find.byTooltip('Clear rating'));
    await tester.pumpAndSettle();
    expect(lib.ratings, isEmpty);
    expect(lib.progress, isEmpty);
    expect(find.byIcon(Icons.star_outline_rounded), findsNWidgets(5));
  });

  testWidgets('hover previews a half star without changing the saved rating', (tester) async {
    final lib = _TestLibrary()..ratings['/a.mkv'] = 4;
    await _pump(tester, lib, DetailsPage(item: _movie));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer();
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getTopLeft(find.byType(RatingStars)) + const Offset(8, 16));
    await tester.pumpAndSettle();
    expect(find.text('0.5 / 5'), findsOneWidget);
    expect(lib.ratings['/a.mkv'], 4);
    await mouse.moveTo(Offset.zero);
    await tester.pumpAndSettle();
    expect(find.text('4.0 / 5'), findsOneWidget);
  });

  testWidgets('arrow keys adjust a focused rating in half-star steps', (tester) async {
    final lib = _TestLibrary();
    await _pump(tester, lib, DetailsPage(item: _movie));
    // The Back button comes first in the page's tab order.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(lib.ratings['/a.mkv'], 0.5);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(lib.ratings, isEmpty);
  });

  testWidgets('poster shows personal stars alongside watched status independently of TMDB', (tester) async {
    final movie = LibraryItem(
      id: 'movie:b', kind: MediaKind.movie, parsedTitle: 'Light', moviePath: '/b.mkv',
      meta: const Metadata(title: 'Light', rating: 8.2),
    );
    final lib = _TestLibrary();
    lib.progress['/b.mkv'] = WatchProgress(1, 1, DateTime.now());
    await _pump(tester, lib, PosterCard(movie));
    expect(find.byType(RatingStars), findsNothing);
    await lib.setRating('/b.mkv', 3.5);
    await tester.pumpAndSettle();
    expect(find.byTooltip('Your rating: 3.5 out of 5'), findsOneWidget);
    expect(find.byTooltip('Watched'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(3));
    expect(find.byIcon(Icons.star_half_rounded), findsOneWidget);
    expect(find.byIcon(Icons.star_outline_rounded), findsOneWidget);
    await _pump(tester, lib, DetailsPage(item: movie));
    expect(find.text('8.2'), findsOneWidget);
    expect(find.text('3.5 / 5'), findsOneWidget);
  });

  testWidgets('one rating covers the whole series and leaves episodes and movies untouched', (tester) async {
    final show = LibraryItem(
      id: 'show:pioneer one',
      kind: MediaKind.show,
      parsedTitle: 'Pioneer One',
      episodes: const [EpisodeFile('/ep1.mkv', 1, 1), EpisodeFile('/ep2.mkv', 1, 2)],
    );
    final lib = _TestLibrary()..ratings['/a.mkv'] = 3;
    final progress = WatchProgress(45000, 100000, DateTime.now());
    lib.progress['/ep2.mkv'] = progress;
    await _pump(tester, lib, DetailsPage(item: show));
    expect(find.byType(PersonalRating), findsOneWidget);
    final stars = tester.getRect(find.byType(RatingStars));
    await tester.tapAt(Offset(stars.left + stars.width * 0.85, stars.center.dy));
    await tester.pumpAndSettle();
    expect(lib.ratings, {'/a.mkv': 3, show.id: 4.5});
    expect(find.text('4.5 / 5'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear rating'));
    await tester.pumpAndSettle();
    expect(lib.ratings, {'/a.mkv': 3});
    expect(lib.progress, {'/ep2.mkv': progress});
  });

  testWidgets('the series rating stays on the poster and details when a new season arrives', (tester) async {
    final show = LibraryItem(
      id: 'show:pioneer one',
      kind: MediaKind.show,
      parsedTitle: 'Pioneer One',
      episodes: [const EpisodeFile('/ep1.mkv', 1, 1)],
    );
    final lib = _TestLibrary()..ratings[show.id] = 4;
    lib.progress['/ep1.mkv'] = WatchProgress(1, 1, DateTime.now());
    await _pump(tester, lib, PosterCard(show));
    expect(find.byTooltip('Watched'), findsOneWidget);
    expect(find.byTooltip('Your rating: 4.0 out of 5'), findsOneWidget);

    show.episodes.add(const EpisodeFile('/ep2.mkv', 2, 1));
    await _pump(tester, lib, PosterCard(show));
    expect(find.byTooltip('Watched'), findsNothing);
    expect(find.byTooltip('Your rating: 4.0 out of 5'), findsOneWidget);
    await _pump(tester, lib, DetailsPage(item: show));
    expect(find.text('4.0 / 5'), findsOneWidget);
  });
}
