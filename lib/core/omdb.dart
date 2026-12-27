import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'metadata_source.dart';
import 'models.dart';

/// IMDb data through OMDb (omdbapi.com). IMDb doesn't give API keys to individuals;
/// OMDb does, free for up to 1,000 requests a day. Matching a movie by name costs one
/// request, a show one more per season, so a typical library fits in a day.
///
/// OMDb has posters, plots, IMDb ratings, genres, directors and actor names, but no
/// backdrops, cast photos or episode thumbnails.
class Omdb implements MetadataSource {
  static const _host = 'www.omdbapi.com';

  final String key;
  final http.Client _client = http.Client();

  Omdb(String key) : key = key.trim();

  @override
  MetaSource get source => MetaSource.imdb;

  /// Returns the JSON reply, or null for OMDb's "not found" answers.
  Future<Map<String, dynamic>?> _get(Map<String, String> params) async {
    final uri = Uri.https(_host, '/', {...params, 'apikey': key});
    final http.Response res;
    try {
      res = await _client.get(uri, headers: {'Accept': 'application/json'}).timeout(const Duration(seconds: 15));
    } catch (e) {
      // The URL holds the key: log only the error type.
      debugPrint('OMDb request failed: ${e.runtimeType}');
      throw MetadataException("Couldn't connect to OMDb. Check your internet connection.", offline: true);
    }
    Map<String, dynamic> j;
    try {
      j = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw MetadataException('OMDb error ${res.statusCode}');
    }
    if (j['Response'] == 'False') {
      final error = '${j['Error'] ?? ''}';
      final lower = error.toLowerCase();
      if (lower.contains('api key')) throw MetadataException('OMDb rejected the API key.', rejected: true);
      if (lower.contains('limit')) {
        throw MetadataException("Your OMDb key's daily limit is used up. Try again tomorrow.", limitReached: true);
      }
      if (lower.contains('not found') || lower.contains('too many results')) return null;
      throw MetadataException('OMDb: $error');
    }
    return j;
  }

  /// Throws [MetadataException] if the key doesn't work.
  @override
  Future<void> validate() async {
    // A well-known title, so a working key always gets an answer.
    final j = await _get({'i': 'tt0111161'});
    if (j == null) throw MetadataException('OMDb gave no answer for a test title.');
  }

  static String _type(MediaKind kind) => kind == MediaKind.movie ? 'movie' : 'series';

  @override
  Future<List<SearchResult>> search(String query, MediaKind kind) async {
    final j = await _get({'s': query, 'type': _type(kind)});
    final hits = (j?['Search'] as List?) ?? const [];
    return [
      for (final h in hits)
        SearchResult(MetaSource.imdb, h['imdbID'], kind, h['Title'] ?? '', _yearOnly(h['Year']), _value(h['Poster']), ''),
    ];
  }

  @override
  Future<Metadata?> matchByName(String title, MediaKind kind, {int? year, Iterable<int> seasons = const []}) async {
    final params = {'t': title, 'type': _type(kind), 'plot': 'full'};
    var j = await _get({...params, if (year != null) 'y': '$year'});
    if (j == null && year != null) j = await _get(params);
    if (j == null) return null;
    final meta = fromJson(j);
    if (kind == MediaKind.movie) return meta;
    return meta.withEpisodes(await this.seasons(meta, seasons));
  }

  @override
  Future<Metadata> details(String id, MediaKind kind,
      {Iterable<int> seasons = const [], Map<String, EpisodeMeta> keepEpisodes = const {}}) async {
    final j = await _get({'i': id, 'plot': 'full'});
    if (j == null) throw MetadataException('OMDb has no title with id $id.');
    final meta = fromJson(j);
    if (kind == MediaKind.movie) return meta;
    return meta.withEpisodes({...keepEpisodes, ...await this.seasons(meta, seasons)});
  }

  @override
  Future<Map<String, EpisodeMeta>> seasons(Metadata show, Iterable<int> seasons) async {
    final out = <String, EpisodeMeta>{};
    if (show.imdbId == null) return out;
    for (final s in seasons) {
      try {
        final j = await _get({'i': show.imdbId!, 'Season': '$s'});
        for (final e in (j?['Episodes'] as List?) ?? const []) {
          final n = int.tryParse('${e['Episode']}');
          if (n != null) out['$s:$n'] = EpisodeMeta(name: e['Title'] ?? '');
        }
      } on MetadataException catch (e) {
        if (e.offline || e.rejected || e.limitReached) rethrow;
      }
    }
    return out;
  }

  @override
  String? idOf(Metadata m) => m.imdbId;

  @override
  Future<String?> idForImdb(String imdbId, MediaKind kind) async => imdbId;

  /// OMDb uses "N/A" for missing values.
  static String? _value(dynamic v) => (v == null || v == 'N/A' || '$v'.isEmpty) ? null : '$v';

  static String? _yearOnly(dynamic v) {
    final m = RegExp(r'\d{4}').firstMatch('${v ?? ''}');
    return m?.group(0);
  }

  static const _months = {
    'Jan': 1, 'Feb': 2, 'Mar': 3, 'Apr': 4, 'May': 5, 'Jun': 6,
    'Jul': 7, 'Aug': 8, 'Sep': 9, 'Oct': 10, 'Nov': 11, 'Dec': 12,
  };

  /// "16 Jul 2010" -> "2010-07-16". Falls back to the year alone.
  static String? releaseDate(dynamic released, dynamic year) {
    final m = RegExp(r'^(\d{1,2}) (\w{3}) (\d{4})$').firstMatch('${released ?? ''}');
    if (m != null && _months.containsKey(m.group(2))) {
      final month = _months[m.group(2)]!.toString().padLeft(2, '0');
      return '${m.group(3)}-$month-${m.group(1)!.padLeft(2, '0')}';
    }
    return _yearOnly(year);
  }

  /// Turns an OMDb title reply into [Metadata].
  static Metadata fromJson(Map<String, dynamic> j) {
    List<String> list(dynamic v) =>
        (_value(v) ?? '').split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    final isShow = j['Type'] == 'series';
    final director = _value(j['Director']) ?? (isShow ? _value(j['Writer']) : null);
    return Metadata(
      source: MetaSource.imdb,
      imdbId: _value(j['imdbID']),
      title: j['Title'] ?? '',
      overview: _value(j['Plot']) ?? '',
      posterPath: _value(j['Poster']),
      rating: double.tryParse(_value(j['imdbRating']) ?? '') ?? 0,
      voteCount: int.tryParse((_value(j['imdbVotes']) ?? '').replaceAll(',', '')) ?? 0,
      releaseDate: releaseDate(j['Released'], j['Year']),
      runtime: int.tryParse(RegExp(r'\d+').firstMatch(_value(j['Runtime']) ?? '')?.group(0) ?? ''),
      genres: list(j['Genre']),
      certification: _value(j['Rated']),
      cast: [for (final name in list(j['Actors'])) CastMember(name, '', null)],
      director: director,
      seasonCount: int.tryParse(_value(j['totalSeasons']) ?? ''),
    );
  }
}
