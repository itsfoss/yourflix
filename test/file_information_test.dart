import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:yourflix/core/library.dart';
import 'package:yourflix/core/models.dart';
import 'package:yourflix/ui/details_page.dart';
import 'package:yourflix/ui/theme.dart';

const _name = 'L’isola #5 [1080p].mkv';
final _folder = p.join('Movies', 'Sci-Fi & Fantasy', 'Città 100%');
final _path = p.join(_folder, _name);

// Exercise the watched button without writing to the user's progress file.
class _TestLibrary extends Library {
  final changes = <(String, bool)>[];

  @override
  void setWatched(String path, bool watched) {
    changes.add((path, watched));
    notifyListeners();
  }
}

Future<_TestLibrary> _pump(WidgetTester tester, LibraryItem item) async {
  final library = _TestLibrary()..items = [item];
  await tester.pumpWidget(LibraryScope(
    library: library,
    child: MaterialApp(theme: YF.theme(), home: DetailsPage(item: item)),
  ));
  return library;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a matched movie keeps the original file name and location hidden until expanded', (tester) async {
    final movie = LibraryItem(
      id: 'movie:$_path',
      kind: MediaKind.movie,
      parsedTitle: 'L’isola',
      moviePath: _path,
      meta: const Metadata(title: 'The Island', overview: 'A trip to an island.'),
    );
    await _pump(tester, movie);
    final section = find.text('File information');
    expect(section, findsOneWidget);
    expect(tester.getTopLeft(section).dy, greaterThan(tester.getTopLeft(find.text('A trip to an island.')).dy));
    expect(find.text(_name), findsNothing);
    expect(find.text(_folder), findsNothing);
    await _tap(tester, section);
    expect(find.text(_name), findsOneWidget);
    expect(find.text(_folder), findsOneWidget);
    expect(find.text('Open folder'), findsOneWidget);
    await _tap(tester, section);
    expect(find.text(_name), findsNothing);
    expect(find.text(_folder), findsNothing);
  });

  testWidgets('copy actions preserve long paths and special characters without metadata', (tester) async {
    final folder = p.joinAll(List.filled(6, _folder));
    final path = p.join(folder, _name);
    final movie = LibraryItem(id: 'movie:$path', kind: MediaKind.movie, parsedTitle: 'L’isola', moviePath: path);
    final copied = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied.add(call.arguments['text'] as String);
      return null;
    });
    await _pump(tester, movie);
    await _tap(tester, find.text('File information'));
    await _tap(tester, find.byTooltip('Copy file name'));
    expect(copied, [_name]);
    expect(find.text('File name copied'), findsOneWidget);
    await _tap(tester, find.byTooltip('Copy folder path'));
    expect(copied, [_name, folder]);
    expect(find.text('Folder path copied'), findsOneWidget);
  });

  testWidgets('only the selected episode shows its file, independently of playback and watched status', (tester) async {
    final first = p.join('Archive', 'Pilot.mkv');
    final second = p.join('New', 'Second #2.mp4');
    final show = LibraryItem(
      id: 'show:a',
      kind: MediaKind.show,
      parsedTitle: 'Pioneer One',
      episodes: [EpisodeFile(first, 1, 1), EpisodeFile(second, 1, 2)],
    );
    final lib = await _pump(tester, show);
    expect(find.text('File information'), findsNothing);
    expect(find.text('Open folder'), findsNothing);
    await _tap(tester, find.byTooltip('Show file information for S01E01'));
    expect(find.text('Pilot.mkv'), findsOneWidget);
    expect(find.text('Archive'), findsOneWidget);
    await _tap(tester, find.byTooltip('Show file information for S01E02'));
    expect(find.text('Pilot.mkv'), findsNothing);
    expect(find.text('Second #2.mp4'), findsOneWidget);
    expect(find.text('New'), findsOneWidget);
    expect(find.byTooltip('Copy file name'), findsOneWidget);
    expect(find.byTooltip('Copy folder path'), findsOneWidget);
    expect(find.text('Open folder').hitTestable(), findsOneWidget);
    expect(lib.changes, isEmpty);
    expect(find.byType(DetailsPage), findsOneWidget);

    await _tap(tester, find.byTooltip('Mark as watched').last);
    expect(lib.changes, [(second, true)]);
    expect(find.text('Second #2.mp4'), findsOneWidget);
    await _tap(tester, find.byTooltip('Hide file information for S01E02'));
    expect(find.text('Open folder'), findsNothing);
  });

  testWidgets('switching seasons closes the file panel even when returning to the same episode', (tester) async {
    final show = LibraryItem(
      id: 'show:b',
      kind: MediaKind.show,
      parsedTitle: 'The Crossing',
      episodes: const [EpisodeFile('/first.mkv', 1, 1), EpisodeFile('/second.mkv', 2, 1)],
    );
    await _pump(tester, show);
    await _tap(tester, find.byTooltip('Show file information for S01E01'));
    expect(find.text('first.mkv'), findsOneWidget);
    for (final season in [2, 1]) {
      await _tap(tester, find.byType(DropdownButton<int>));
      await tester.tap(find.text('Season $season').last);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Show file information for S0${season}E01'), findsOneWidget);
      expect(find.text('Open folder'), findsNothing);
    }
  });

  testWidgets('no file section for a movie without a path', (tester) async {
    await _pump(tester, LibraryItem(id: 'movie:a', kind: MediaKind.movie, parsedTitle: 'Sintel'));
    expect(find.text('File information'), findsNothing);
  });
}
