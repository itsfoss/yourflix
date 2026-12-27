import 'package:flutter_test/flutter_test.dart';
import 'package:yourflix/core/config.dart';
import 'package:yourflix/core/models.dart';
import 'package:yourflix/core/omdb.dart';
import 'package:yourflix/core/storage.dart';

void main() {
  group('OMDb', () {
    test('reads a movie reply', () {
      final m = Omdb.fromJson({
        'Title': 'Sintel',
        'Year': '2010',
        'Rated': 'N/A',
        'Released': '30 Sep 2010',
        'Runtime': '15 min',
        'Genre': 'Animation, Short, Fantasy',
        'Director': 'Colin Levy',
        'Actors': 'Halina Reijn, Thom Hoffman',
        'Plot': 'A lonely young woman helps a wounded dragon.',
        'Poster': 'https://m.media-amazon.com/images/M/example.jpg',
        'imdbRating': '7.4',
        'imdbVotes': '24,567',
        'imdbID': 'tt1727587',
        'Type': 'movie',
        'Response': 'True',
      });
      expect(m.source, MetaSource.imdb);
      expect(m.imdbId, 'tt1727587');
      expect(m.tmdbId, isNull);
      expect(m.releaseDate, '2010-09-30');
      expect(m.year, 2010);
      expect(m.runtime, 15);
      expect(m.genres, ['Animation', 'Short', 'Fantasy']);
      expect(m.certification, isNull);
      expect(m.cast.map((c) => c.name), ['Halina Reijn', 'Thom Hoffman']);
      expect(m.rating, 7.4);
      expect(m.voteCount, 24567);
      expect(m.posterPath, startsWith('https://'));
    });

    test('a series without a director uses the writer', () {
      final m = Omdb.fromJson({
        'Title': 'Pioneer One',
        'Year': '2010–2011',
        'Released': 'N/A',
        'Director': 'N/A',
        'Writer': 'Josh Bernhard',
        'Poster': 'N/A',
        'totalSeasons': '1',
        'imdbID': 'tt1748166',
        'Type': 'series',
      });
      expect(m.director, 'Josh Bernhard');
      expect(m.releaseDate, '2010');
      expect(m.posterPath, isNull);
      expect(m.seasonCount, 1);
    });
  });

  group('Saved library', () {
    test('details saved before IMDb support load as TMDB', () {
      final m = Metadata.fromJson({'tmdbId': 45745, 'title': 'Sintel'});
      expect(m.source, MetaSource.tmdb);
      expect(m.tmdbId, 45745);
    });

    test('IMDb details survive a save and load', () {
      const m = Metadata(source: MetaSource.imdb, imdbId: 'tt1727587', title: 'Sintel');
      final back = Metadata.fromJson(m.toJson());
      expect(back.source, MetaSource.imdb);
      expect(back.imdbId, 'tt1727587');
      expect(back.tmdbId, isNull);
    });
  });

  group('Source choice', () {
    test('IMDb only applies with a key', () {
      final c = AppConfig(preferredSource: MetaSource.imdb);
      expect(c.effectiveSource, MetaSource.tmdb);
      c.omdbKey = 'abc123';
      expect(c.effectiveSource, MetaSource.imdb);
    });
  });

  test('sizes are readable', () {
    expect(StorageUsage.format(512), '512 bytes');
    expect(StorageUsage.format(1536), '1.5 KB');
    expect(StorageUsage.format(5 * 1024 * 1024), '5.0 MB');
  });
}
