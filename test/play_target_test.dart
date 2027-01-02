import 'package:flutter_test/flutter_test.dart';
import 'package:yourflix/core/library.dart';
import 'package:yourflix/core/models.dart';

/// A six-episode show with the episodes in [order] finished, the last one most recently.
(Library, LibraryItem) _watched(List<int> order) {
  final show = LibraryItem(
    id: 'show:a',
    kind: MediaKind.show,
    parsedTitle: 'Pioneer One',
    episodes: [for (var i = 1; i <= 6; i++) EpisodeFile('/$i.mkv', 1, i)],
  );
  final library = Library()..items = [show];
  final start = DateTime.now().subtract(const Duration(days: 1));
  for (final (n, ep) in order.indexed) {
    library.progress['/$ep.mkv'] = WatchProgress(100000, 100000, start.add(Duration(minutes: n)));
  }
  return (library, show);
}

void main() {
  group('playTarget for a show', () {
    test('plays the episode after the last one watched', () {
      final (library, show) = _watched([1, 2]);
      expect(library.playTarget(show)!.path, '/3.mkv');
    });

    test('goes back to the only unwatched episode', () {
      final (library, show) = _watched([1, 2, 3, 5, 6]);
      expect(library.playTarget(show)!.path, '/4.mkv');
      expect(library.continueWatching.single.path, '/4.mkv');
    });

    test('skips watched episodes when they were marked out of order', () {
      final (library, show) = _watched([3, 2, 1]);
      expect(library.playTarget(show)!.path, '/4.mkv');
    });

    test('resumes the next unwatched episode when it is half-watched', () {
      final (library, show) = _watched([1]);
      library.progress['/2.mkv'] = WatchProgress(50000, 100000, DateTime.now().subtract(const Duration(days: 2)));
      final target = library.playTarget(show)!;
      expect(target.path, '/2.mkv');
      expect(target.isResume, isTrue);
    });

    test('moves on through a fully watched show, then starts over', () {
      final (library, show) = _watched([2, 3, 4, 5, 6, 1]);
      expect(library.playTarget(show)!.path, '/2.mkv');
      final (finished, sameShow) = _watched([1, 2, 3, 4, 5, 6]);
      expect(finished.playTarget(sameShow)!.path, '/1.mkv');
    });
  });
}
