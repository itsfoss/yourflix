import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yourflix/core/library.dart';
import 'package:yourflix/core/models.dart';
import 'package:yourflix/ui/genres_page.dart';
import 'package:yourflix/ui/theme.dart';
import 'package:yourflix/ui/widgets.dart';

LibraryItem _movie(String title, List<String> genres) => LibraryItem(
    id: 'movie:$title', kind: MediaKind.movie, parsedTitle: title, moviePath: '/$title.mkv',
    meta: Metadata(title: title, genres: genres));

final _show = LibraryItem(
    id: 'show:pioneer one', kind: MediaKind.show, parsedTitle: 'Pioneer One',
    episodes: const [EpisodeFile('/a.mkv', 1, 1), EpisodeFile('/b.mkv', 1, 2), EpisodeFile('/c.mkv', 2, 1)],
    meta: const Metadata(title: 'Pioneer One', genres: ['Drama']));

Future<void> _pump(WidgetTester tester, List<LibraryItem> items) => tester.pumpWidget(LibraryScope(
    library: Library()..items = items, child: MaterialApp(theme: YF.theme(), home: const GenresPage())));

void main() {
  test('a show is listed once per genre, whatever its episode count', () {
    final genres = groupByGenre([
      _movie('Sintel', ['Animation', 'Drama']),
      _show,
      LibraryItem(id: 'movie:x', kind: MediaKind.movie, parsedTitle: 'Screen recording'),
    ]);
    expect(genres.keys, unorderedEquals(['Animation', 'Drama']));
    expect(genres['Drama']!.map((i) => i.title), ['Sintel', 'Pioneer One']);
  });

  testWidgets('picking a genre shows its movies and shows in separate sections', (tester) async {
    await _pump(tester, [_movie('Sintel', ['Animation', 'Drama']), _movie('Caminandes', ['Animation']), _show]);
    expect(find.byType(PosterCard), findsNWidgets(2));
    expect(find.text('TV Shows'), findsNothing);

    await tester.tap(find.text('Drama (2)'));
    await tester.pumpAndSettle();
    expect(find.text('Movies'), findsOneWidget);
    expect(find.text('TV Shows'), findsOneWidget);
    expect(find.text('Pioneer One'), findsOneWidget);
    expect(find.text('Caminandes'), findsNothing);
  });

  testWidgets('explains itself when nothing has genres yet', (tester) async {
    await _pump(tester, []);
    expect(find.textContaining('Genres appear here'), findsOneWidget);
  });
}
