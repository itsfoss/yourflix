import 'package:flutter_test/flutter_test.dart';
import 'package:yourflix/core/filename_parser.dart';

void main() {
  test('movie with underscores and no year', () {
    final p = parseVideoPath('/m/Scarlet_Street.avi');
    expect(p.title, 'Scarlet Street');
    expect(p.year, null);
    expect(p.isEpisode, false);
  });

  test('scene release name', () {
    final p = parseVideoPath('/m/The.Matrix.1999.1080p.BluRay.x264-GROUP.mkv');
    expect(p.title, 'The Matrix');
    expect(p.year, 1999);
  });

  test('title with year in parentheses', () {
    final p = parseVideoPath('/m/Blade Runner 2049 (2017)/Blade Runner 2049 (2017).mkv');
    expect(p.title, 'Blade Runner 2049');
    expect(p.year, 2017);
  });

  test('title that is a year', () {
    expect(parseVideoPath('/m/1917.mkv').title, '1917');
  });

  test('episode in file name', () {
    final p = parseVideoPath('/tv/Breaking.Bad.S02E05.720p.WEB-DL.mkv');
    expect(p.title, 'Breaking Bad');
    expect(p.season, 2);
    expect(p.episode, 5);
  });

  test('episode with show name from folder', () {
    final p = parseVideoPath('/tv/The Office (US)/Season 3/S03E10 - A Benihana Christmas.mkv');
    expect(p.title, 'The Office (US)');
    expect(p.season, 3);
    expect(p.episode, 10);
  });

  test('1x02 style', () {
    final p = parseVideoPath('/tv/Firefly 1x02 The Train Job.avi');
    expect(p.title, 'Firefly');
    expect(p.episode, 2);
  });
}
