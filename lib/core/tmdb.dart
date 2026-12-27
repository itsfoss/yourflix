import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'models.dart';

class TmdbException implements Exception {
  final String message;

  /// TMDB couldn't be reached at all (offline, or blocked by the internet provider).
  final bool offline;

  /// TMDB refused the API key.
  final bool rejected;

  TmdbException(this.message, {this.offline = false, this.rejected = false});
  @override
  String toString() => message;
}

class SearchResult {
  final int id;
  final MediaKind kind;
  final String title;
  final String? date;
  final String? posterPath;
  final String overview;

  SearchResult(this.id, this.kind, this.title, this.date, this.posterPath, this.overview);

  String get year => (date != null && date!.length >= 4) ? date!.substring(0, 4) : '';
}

/// Small TMDB v3 client. Accepts either a v3 API key or a v4 read access token.
class Tmdb {
  // Both hosts are official. Some ISPs (several in India, for example) block or reset
  // api.themoviedb.org, so we fall back to the other and stick with whichever works.
  static const _hosts = ['api.themoviedb.org', 'api.tmdb.org'];
  static int _hostIndex = 0;
  static const imageBase = 'https://image.tmdb.org/t/p';

  // Image sizes the UI shows. Pre-downloading uses the same ones, so the cached
  // files are the ones the screens ask for.
  static const posterSize = 'w342';
  static const posterLargeSize = 'w500';
  static const backdropSize = 'w1280';
  static const stillSize = 'w300';

  final String key;
  final String language;
  final http.Client _client = http.Client();

  Tmdb(String key, {this.language = 'en-US'}) : key = key.trim();

  /// v4 tokens are JWTs; v3 keys are 32 hex characters.
  bool get _isToken => key.startsWith('eyJ');

  static String image(String path, String size) => '$imageBase/$size$path';

  Future<Map<String, dynamic>> _get(String path, [Map<String, String> params = const {}]) async {
    final query = {'language': language, ...params, if (!_isToken) 'api_key': key};
    http.Response? res;
    for (var attempt = 0; attempt < _hosts.length && res == null; attempt++) {
      final host = _hosts[_hostIndex];
      final uri = Uri.https(host, '/3$path', query);
      try {
        res = await _client.get(uri, headers: {
          'Accept': 'application/json',
          if (_isToken) 'Authorization': 'Bearer $key',
        }).timeout(const Duration(seconds: 15));
      } catch (e) {
        // Network errors include the request URL, and with a v3 key that contains the key.
        // Log only the host and the error type, never the URL.
        debugPrint('TMDB request to $host failed: ${e.runtimeType}');
        _hostIndex = (_hostIndex + 1) % _hosts.length;
      }
    }
    if (res == null) {
      throw TmdbException(
          "Couldn't connect to TMDB. Check your internet connection. Some internet providers block TMDB; "
          'switching DNS (to 1.1.1.1, for example) or using a VPN usually fixes it.',
          offline: true);
    }
    if (res.statusCode == 401) throw TmdbException('TMDB rejected the API key.', rejected: true);
    if (res.statusCode == 429) {
      await Future.delayed(const Duration(seconds: 2));
      return _get(path, params);
    }
    if (res.statusCode != 200) throw TmdbException('TMDB error ${res.statusCode}');
    return jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  }

  /// Throws [TmdbException] if the key doesn't work.
  Future<void> validate() async {
    final json = await _get('/authentication');
    if (json['success'] != true) throw TmdbException('TMDB rejected the API key.', rejected: true);
  }

  Future<List<SearchResult>> search(String query, MediaKind kind, {int? year}) async {
    final isMovie = kind == MediaKind.movie;
    final json = await _get(isMovie ? '/search/movie' : '/search/tv', {
      'query': query,
      'include_adult': 'false',
      if (year != null) (isMovie ? 'year' : 'first_air_date_year'): '$year',
    });
    return (json['results'] as List).map((r) {
      return SearchResult(
        r['id'],
        kind,
        (isMovie ? r['title'] : r['name']) ?? '',
        isMovie ? r['release_date'] : r['first_air_date'],
        r['poster_path'],
        r['overview'] ?? '',
      );
    }).toList();
  }

  /// Best guess for a parsed title. Retries without the year if nothing matches.
  Future<SearchResult?> bestMatch(String title, MediaKind kind, {int? year}) async {
    var results = await search(title, kind, year: year);
    if (results.isEmpty && year != null) results = await search(title, kind);
    return results.isEmpty ? null : results.first;
  }

  Future<Metadata> movie(int id) async {
    final j = await _get('/movie/$id', {'append_to_response': 'credits,release_dates,videos'});
    final crew = (j['credits']?['crew'] as List?) ?? [];
    final director = crew.cast<Map>().where((c) => c['job'] == 'Director').map((c) => c['name'] as String).firstOrNull;
    String? cert;
    for (final r in (j['release_dates']?['results'] as List? ?? [])) {
      if (r['iso_3166_1'] == 'US') {
        cert = (r['release_dates'] as List).map((d) => d['certification'] as String? ?? '').firstWhere((c) => c.isNotEmpty, orElse: () => '');
      }
    }
    return Metadata(
      tmdbId: id,
      title: j['title'] ?? '',
      overview: j['overview'] ?? '',
      tagline: j['tagline'] ?? '',
      posterPath: j['poster_path'],
      backdropPath: j['backdrop_path'],
      rating: (j['vote_average'] as num?)?.toDouble() ?? 0,
      voteCount: j['vote_count'] ?? 0,
      releaseDate: j['release_date'],
      runtime: j['runtime'],
      genres: ((j['genres'] as List?) ?? []).map((g) => g['name'] as String).toList(),
      certification: (cert?.isEmpty ?? true) ? null : cert,
      cast: _cast(j['credits']?['cast']),
      director: director,
      imdbId: j['imdb_id'],
      trailerKey: _trailer(j['videos']),
    );
  }

  Future<Metadata> show(int id) async {
    final j = await _get('/tv/$id', {'append_to_response': 'aggregate_credits,content_ratings,videos,external_ids'});
    String? cert;
    for (final r in (j['content_ratings']?['results'] as List? ?? [])) {
      if (r['iso_3166_1'] == 'US') cert = r['rating'];
    }
    final castJson = (j['aggregate_credits']?['cast'] as List?)?.map((c) {
      final roles = (c['roles'] as List?) ?? [];
      return {...c, 'character': roles.isNotEmpty ? roles.first['character'] : ''};
    }).toList();
    final runtimes = (j['episode_run_time'] as List?)?.cast<int>() ?? [];
    return Metadata(
      tmdbId: id,
      title: j['name'] ?? '',
      overview: j['overview'] ?? '',
      tagline: j['tagline'] ?? '',
      posterPath: j['poster_path'],
      backdropPath: j['backdrop_path'],
      rating: (j['vote_average'] as num?)?.toDouble() ?? 0,
      voteCount: j['vote_count'] ?? 0,
      releaseDate: j['first_air_date'],
      runtime: runtimes.isEmpty ? null : runtimes.first,
      genres: ((j['genres'] as List?) ?? []).map((g) => g['name'] as String).toList(),
      certification: (cert?.isEmpty ?? true) ? null : cert,
      cast: _cast(castJson),
      director: ((j['created_by'] as List?) ?? []).map((c) => c['name'] as String).join(', '),
      imdbId: j['external_ids']?['imdb_id'],
      trailerKey: _trailer(j['videos']),
      seasonCount: j['number_of_seasons'],
    );
  }

  Future<Map<String, EpisodeMeta>> season(int showId, int season) async {
    final j = await _get('/tv/$showId/season/$season');
    final out = <String, EpisodeMeta>{};
    for (final e in (j['episodes'] as List? ?? [])) {
      out['$season:${e['episode_number']}'] = EpisodeMeta(
        name: e['name'] ?? '',
        overview: e['overview'] ?? '',
        stillPath: e['still_path'],
        runtime: e['runtime'],
      );
    }
    return out;
  }

  List<CastMember> _cast(dynamic list) => ((list as List?) ?? [])
      .take(15)
      .map((c) => CastMember(c['name'] ?? '', c['character'] ?? '', c['profile_path']))
      .toList();

  String? _trailer(dynamic videos) {
    final list = ((videos?['results'] as List?) ?? []).cast<Map>();
    final yt = list.where((v) => v['site'] == 'YouTube');
    final t = yt.where((v) => v['type'] == 'Trailer').firstOrNull ?? yt.firstOrNull;
    return t?['key'] as String?;
  }
}
