import 'models.dart';

/// A failed request to TMDB or OMDb.
class MetadataException implements Exception {
  final String message;

  /// The service couldn't be reached at all (offline, or blocked by the internet provider).
  final bool offline;

  /// The service refused the API key.
  final bool rejected;

  /// The key's daily request limit is used up (OMDb's free keys).
  final bool limitReached;

  MetadataException(this.message, {this.offline = false, this.rejected = false, this.limitReached = false});

  @override
  String toString() => message;
}

/// One hit from a title search, as shown in Fix Match.
class SearchResult {
  final MetaSource source;

  /// TMDB id (as a string) or IMDb id, depending on [source].
  final String id;
  final MediaKind kind;
  final String title;
  final String? date;
  final String? posterPath;
  final String overview;

  SearchResult(this.source, this.id, this.kind, this.title, this.date, this.posterPath, this.overview);

  String get year => (date != null && date!.length >= 4) ? date!.substring(0, 4) : '';
}

/// What the library needs from a metadata service. TMDB and IMDb (through OMDb)
/// both implement it, so matching, refreshing and Fix Match work the same way.
abstract class MetadataSource {
  MetaSource get source;

  /// Throws [MetadataException] if the key doesn't work.
  Future<void> validate();

  /// Search by title, for Fix Match.
  Future<List<SearchResult>> search(String query, MediaKind kind);

  /// Best guess for a title parsed from a file name, with details. Null if nothing matches.
  Future<Metadata?> matchByName(String title, MediaKind kind, {int? year, Iterable<int> seasons = const []});

  /// Full details for an id from this source. For shows, [keepEpisodes] is the starting
  /// episode list, so a season that fails to load keeps what it had.
  Future<Metadata> details(String id, MediaKind kind,
      {Iterable<int> seasons = const [], Map<String, EpisodeMeta> keepEpisodes = const {}});

  /// Episode details for these seasons of a show from this source.
  Future<Map<String, EpisodeMeta>> seasons(Metadata show, Iterable<int> seasons);

  /// This source's id for details it produced, or null.
  String? idOf(Metadata m);

  /// This source's id for an IMDb id, used when switching sources. Null if unknown.
  Future<String?> idForImdb(String imdbId, MediaKind kind);
}
