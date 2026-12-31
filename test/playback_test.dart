import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yourflix/core/config.dart';
import 'package:yourflix/core/library.dart';
import 'package:yourflix/ui/theme.dart';
import 'package:yourflix/ui/settings_page.dart';

void main() {
  test('hardware video rendering is on unless switched off', () {
    expect(AppConfig().hardwareVideo, isTrue);
    // A config saved before the setting existed.
    expect(AppConfig.fromJson({'language': 'fr-FR'}).hardwareVideo, isTrue);
  });

  test('settings survive a save and load', () {
    final saved = AppConfig(
      tmdbKey: 'a',
      omdbKey: 'b',
      libraries: ['/videos'],
      language: 'fr-FR',
      checkUpdates: false,
      hardwareVideo: false,
      lastUpdateCheck: DateTime(2026, 12, 31),
      latestVersion: '0.3.0',
      skippedVersion: '0.2.0',
    ).toJson();
    expect(saved['hardwareVideo'], isFalse);
    expect(AppConfig.fromJson(saved).toJson(), saved);
  });

  testWidgets('the switch shows the setting', (tester) async {
    for (final on in [true, false]) {
      final library = Library()..config = AppConfig(hardwareVideo: on);
      await tester.pumpWidget(LibraryScope(
        key: ValueKey(on),
        library: library,
        child: const MaterialApp(home: Scaffold(body: PlaybackSection())),
      ));
      expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value, on);
    }
  });
}
