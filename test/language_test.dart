import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:yourflix/core/models.dart';
import 'package:yourflix/core/tmdb.dart';

/// Runs [body] with TMDB answering from [reply] instead of the network.
Future<T> _withTmdb<T>(Object Function(Uri) reply, Future<T> Function() body) => http.runWithClient(
      body,
      () => MockClient((r) async => http.Response.bytes(utf8.encode(jsonEncode(reply(r.url))), 200)),
    );

Map<String, dynamic> _movie(String title, String original, String lang,
        {String overview = '', List<Map> translations = const [], List<Map> videos = const []}) =>
    {
      'title': title,
      'original_title': original,
      'original_language': lang,
      'overview': overview,
      'genres': [
        {'name': 'Drame'},
        {'name': null},
      ],
      'translations': {'translations': translations},
      'videos': {'results': videos},
    };

Map _translation(String lang, String region, Map data) => {'iso_639_1': lang, 'iso_3166_1': region, 'data': data};

Map _trailer(String lang, String key) => {'site': 'YouTube', 'type': 'Trailer', 'iso_639_1': lang, 'key': key};

Future<Metadata> _load(Map<String, dynamic> json, {String language = 'fr-FR'}) =>
    _withTmdb((_) => json, () => Tmdb('key', language: language).movie(1));

void main() {
  final english = _translation('en', 'US', {'title': 'Athiradi', 'overview': 'In English.', 'tagline': 'Tag.'});

  group('Titles and summaries', () {
    test('come in the chosen language', () async {
      final m = await _load(_movie('Very Bad Trip', 'The Hangover', 'en', overview: 'En français.'));
      expect(m.title, 'Very Bad Trip');
      expect(m.overview, 'En français.');
      expect(m.language, 'fr-FR');
      expect(m.genres, ['Drame']);
    });

    test('fall back to English, not the original language', () async {
      final m = await _load(_movie('അതിരടി', 'അതിരടി', 'ml', translations: [english]));
      expect(m.title, 'Athiradi');
      expect(m.overview, 'In English.');
      expect(m.tagline, 'Tag.');
    });

    test("don't use another region's title", () async {
      final m = await _load(_movie('Inception', 'Inception', 'en', translations: [
        _translation('fr', 'CA', {'title': 'Origine'}),
        _translation('fr', 'FR', {'title': ''}),
      ]));
      expect(m.title, 'Inception');
    });

    test('keep an original title that is also the translated one', () async {
      final m = await _load(_movie('Roma', 'Roma', 'es', translations: [
        _translation('fr', 'FR', {'title': 'Roma'}),
        _translation('en', 'US', {'title': 'Rome'}),
      ]));
      expect(m.title, 'Roma');
    });

    test('keep the original title when it is in the chosen language', () async {
      final fr = await _load(_movie('Amélie', 'Amélie', 'fr', translations: [english]));
      expect(fr.title, 'Amélie');
      // TMDB marks Cantonese originals "cn".
      final zh = await _load(_movie('無間道', '無間道', 'cn', translations: [english]), language: 'zh-CN');
      expect(zh.title, '無間道');
    });

    test('keep the original title when there is no English one', () async {
      expect((await _load(_movie('No Hit Wonder', 'No Hit Wonder', 'de'))).title, 'No Hit Wonder');
    });
  });

  test('trailers prefer the chosen language, then English', () async {
    final both = [_trailer('en', 'english'), _trailer('fr', 'french')];
    expect((await _load(_movie('A', 'A', 'en', videos: both))).trailerKey, 'french');
    expect((await _load(_movie('A', 'A', 'en', videos: [both.first]))).trailerKey, 'english');
  });

  group('Episodes', () {
    Map<String, dynamic> season(List<(String, String)> episodes) => {
          'episodes': [
            for (final (i, (name, overview)) in episodes.indexed)
              {'episode_number': i + 1, 'name': name, 'overview': overview},
          ],
        };

    test('fall back to English for placeholder names and missing summaries', () async {
      final eps = await _withTmdb(
        (u) => u.queryParameters['language'] == 'en-US'
            ? season([('Pilot', 'One.'), ('Times Square', 'Two.'), ('Episode 3', '')])
            : season([('Chute libre', 'Un.'), ('Épisode 2', ''), ('Épisode 3', '')]),
        () => Tmdb('key', language: 'fr-FR').season(1, 1),
      );
      expect(eps['1:1']!.name, 'Chute libre');
      expect(eps['1:1']!.overview, 'Un.');
      expect(eps['1:2']!.name, 'Times Square');
      expect(eps['1:2']!.overview, 'Two.');
      expect(eps['1:3']!.name, 'Épisode 3');
    });

    test('placeholders are recognised in every offered language', () async {
      for (final name in ['第 1 集', '第1話', 'Épisode 1', 'Folge 1', 'Episodio 1', 'Episode 1']) {
        final eps = await _withTmdb(
          (u) => season([(u.queryParameters['language'] == 'en-US' ? 'Pilot' : name, 'x')]),
          () => Tmdb('key', language: 'fr-FR').season(1, 1),
        );
        expect(eps['1:1']!.name, 'Pilot', reason: name);
      }
    });

    test('a fully translated season takes one request', () async {
      var requests = 0;
      await _withTmdb((_) {
        requests++;
        return season([('Chute libre', 'Un.')]);
      }, () => Tmdb('key', language: 'fr-FR').season(1, 1));
      expect(requests, 1);
    });
  });

  test('Fix Match results fall back to English', () async {
    Map<String, dynamic> hit(String title, String overview) => {
          'id': 1, 'title': title, 'original_title': 'శుభం', 'original_language': 'te', 'overview': overview,
        };
    final results = await _withTmdb(
      (u) => {
        'results': [u.queryParameters['language'] == 'en-US' ? hit('Subham', 'In English.') : hit('శుభం', '')],
      },
      () => Tmdb('key', language: 'fr-FR').search('subham', MediaKind.movie),
    );
    expect(results.single.title, 'Subham');
    expect(results.single.overview, 'In English.');
  });

  test('English asks for no translations', () async {
    late Uri asked;
    await _withTmdb((u) {
      asked = u;
      return _movie('Sintel', 'Sintel', 'en');
    }, () => Tmdb('key').movie(1));
    expect(asked.queryParameters['append_to_response'], isNot(contains('translations')));
    expect(asked.queryParameters, isNot(contains('include_video_language')));
  });

  test('details remember their language; older libraries count as English', () {
    const m = Metadata(title: 'Sintel', language: 'fr-FR');
    expect(Metadata.fromJson(m.toJson()).language, 'fr-FR');
    expect(m.withEpisodes(const {}).language, 'fr-FR');
    expect(Metadata.fromJson({'title': 'Sintel'}).language, 'en-US');
  });
}
