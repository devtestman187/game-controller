import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';

import 'support/host_harness.dart';
import 'support/readability_probe.dart';

/// The look's providers in the app [pumpHost] mounted.
ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(LookAndSoundScreen)));

/// A word in the palette row (the Look setting), which the Map row's Night shares a word with.
Finder _palette(String word) => find.descendant(of: find.byKey(const Key('lookChoice')), matching: find.text(word));

void main() {
  testWidgets('Night saves the Look setting, and the app turns Night', (tester) async {
    await pumpHost(tester, screen: const LookAndSoundScreen());
    final container = _container(tester);
    expect(container.read(lookSettingsProvider).choice, LookChoice.auto);
    // Midday, so Auto draws the Sunny palette to start with.
    expect(Theme.of(tester.element(find.byType(LookAndSoundScreen))).canvasColor, ToyColors.sunny.background);

    await tester.tap(_palette('Night'));
    await tester.pumpAndSettle();

    expect(container.read(lookSettingsProvider).choice, LookChoice.night);
    expect(container.read(lookPrefsProvider).getString('look.choice'), 'night');
    // The app's theme is made from the look, so every screen turns with it.
    expect(Theme.of(tester.element(find.byType(LookAndSoundScreen))).canvasColor, ToyColors.night.background);
    expect(find.byKey(const Key('lookChoice')), findsOneWidget);
  });

  testWidgets('Sunny saves too, and the line under the choices says what Auto does', (tester) async {
    await pumpHost(tester, screen: const LookAndSoundScreen(), clock: () => DateTime(2026, 11, 8, 20));
    final container = _container(tester);
    expect(
      Theme.of(tester.element(find.byType(LookAndSoundScreen))).canvasColor,
      ToyColors.night.background,
      reason: 'Auto at 20:00 is Night',
    );
    expect(find.text('Auto: Sunny from 7:00 to 19:00, Night otherwise'), findsOneWidget);

    await tester.tap(find.text('Sunny'));
    await tester.pumpAndSettle();
    expect(container.read(lookPrefsProvider).getString('look.choice'), 'sunny');
    expect(Theme.of(tester.element(find.byType(LookAndSoundScreen))).canvasColor, ToyColors.sunny.background);
  });

  testWidgets('the Effects switch saves, and the look drops its shaders', (tester) async {
    await pumpHost(tester, screen: const LookAndSoundScreen());
    final container = _container(tester);
    expect(container.read(toyLookProvider).effects, isTrue);
    expect(find.text(HostText.effectsLine), findsOneWidget);
    expect(find.text('Moving backgrounds, shading and bounces. Turn off on a slow device.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('lookEffects')));
    await tester.pumpAndSettle();

    expect(container.read(lookPrefsProvider).getBool('look.effects'), isFalse);
    expect(container.read(toyLookProvider).effects, isFalse);
    expect(container.read(toyLookProvider).shade, isNull);
    expect(container.read(toyLookProvider).backdrop, isNull);
  });

  testWidgets('the Mute, Sounds and Music rows draw in Sunny and Night', (tester) async {
    await pumpHost(tester, screen: const LookAndSoundScreen());
    for (final palette in ['Sunny', 'Night']) {
      expect(find.byKey(const Key('soundVolume')), findsOneWidget, reason: palette);
      expect(find.byKey(const Key('musicVolume')), findsOneWidget, reason: palette);
      expect(find.byKey(const Key('soundMute')), findsOneWidget, reason: palette);
      expect(find.text('Mute'), findsOneWidget);
      expect(find.text('Silences the music and every sound on this device.'), findsOneWidget);
      expect(find.text('Sounds'), findsOneWidget);
      expect(find.text('80%'), findsOneWidget);
      expect(find.text('Music'), findsOneWidget);
      expect(find.text('60%'), findsOneWidget);
      expect(find.text('Plays on the game picker and join screen.'), findsOneWidget);

      await tester.tap(_palette(palette));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('the Sounds slider steps by 10 and saves, and the Music slider saves', (tester) async {
    await pumpHost(tester, screen: const LookAndSoundScreen());
    final container = _container(tester);
    expect(container.read(soundSettingsProvider).soundVolume, 80);

    // The slider takes the focus like the rows beside it, and right steps it by
    // a tenth (the remote's and the phone's way to move it).
    final slider = find.byKey(const Key('soundVolume'));
    // The slider's own focus node: a tap or a Tab would take it the same way.
    final focus = tester
        .widgetList<Focus>(find.descendant(of: slider, matching: find.byType(Focus)))
        .firstWhere((f) => f.focusNode != null);
    focus.focusNode!.requestFocus();
    await tester.pump();

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(container.read(soundSettingsProvider).soundVolume, 90);
    expect(container.read(lookPrefsProvider).getInt('sound.volume'), 90);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(container.read(soundSettingsProvider).soundVolume, 80, reason: 'left steps back by ten');

    final music = tester
        .widgetList<Focus>(find.descendant(of: find.byKey(const Key('musicVolume')), matching: find.byType(Focus)))
        .firstWhere((f) => f.focusNode != null);
    music.focusNode!.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(container.read(soundSettingsProvider).musicVolume, 50);
    expect(container.read(lookPrefsProvider).getInt('sound.musicVolume'), 50);
  });

  testWidgets('the Map row starts at Mix and saves Day', (tester) async {
    await pumpHost(tester, screen: const LookAndSoundScreen());
    final container = _container(tester);
    expect(container.read(lookSettingsProvider).mapTime, MapTime.mix);
    expect(find.text('Map'), findsOneWidget);
    expect(find.text('Mix'), findsOneWidget);

    await tester.tap(find.text('Day'));
    await tester.pumpAndSettle();
    expect(container.read(lookSettingsProvider).mapTime, MapTime.day);
    expect(container.read(lookPrefsProvider).getString('look.mapTime'), 'day');
  });

  testWidgets('the New houses (test) switch is off, and saves on', (tester) async {
    await pumpHost(tester, screen: const LookAndSoundScreen());
    final container = _container(tester);
    expect(find.text('New houses (test)'), findsOneWidget);
    expect(container.read(lookSettingsProvider).newHouses, isFalse);

    await tester.tap(find.byKey(const Key('lookNewHouses')));
    await tester.pumpAndSettle();
    expect(container.read(lookSettingsProvider).newHouses, isTrue);
    expect(container.read(lookPrefsProvider).getBool('look.newHouses'), isTrue);
  });

  // The age-6 standard for the switch's words (as the Map row's test): floor after the scaler, at most 2 lines, nothing
  // clipped, on the phone and the TV.
  final devices = [
    (name: 'phone', size: const Size(390, 844), tv: false),
    (name: 'TV', size: const Size(1280, 720), tv: true),
  ];
  for (final device in devices) {
    testWidgets('the New houses (test) label reads for a child on the ${device.name}', (tester) async {
      await pumpHost(
        tester,
        screen: const LookAndSoundScreen(),
        size: device.size,
        overrides: [toyTvProvider.overrideWithValue(device.tv)],
      );
      await tester.pump(const Duration(seconds: 1));

      final size = '${device.size.width.toInt()}x${device.size.height.toInt()}';
      final rows = probeReadability(tester, screen: device.name, size: size);
      final copies = rows.where((r) => r.text == 'New houses (test)').toList();
      expect(copies, hasLength(1), reason: 'the label is drawn once');
      final row = copies.single;
      expect(row.passes, isTrue, reason: 'on the ${device.name}: ${row.failure} at ${row.px} px');
      expect(row.px, greaterThanOrEqualTo(row.floor), reason: 'label size');
      expect(row.lines, lessThanOrEqualTo(maxLines), reason: 'label lines');
    });
  }

  testWidgets('Mute saves', (tester) async {
    await pumpHost(tester, screen: const LookAndSoundScreen());
    final container = _container(tester);
    // The New houses row sits above Mute, so on the test's short screen Mute is below the fold: scroll it into view.
    await tester.ensureVisible(find.byKey(const Key('soundMute')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('soundMute')));
    await tester.pumpAndSettle();
    expect(container.read(soundSettingsProvider).muted, isTrue);
    expect(container.read(lookPrefsProvider).getBool('sound.muted'), isTrue);
  });
}
