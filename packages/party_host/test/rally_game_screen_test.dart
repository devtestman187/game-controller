import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/variant.dart';
import 'package:party_host/src/ui/game_screen.dart';
import 'package:party_host/src/ui/rally_game_screen.dart';
import 'package:party_host/src/ui/variant_round.dart';
import 'package:rally_game/rally_game.dart';

import 'support/host_harness.dart';

void main() {
  test('the helper opens the rally screen for Wind-Up Rally and the Arena for the Bumper Round', () {
    expect(openVariantRound(VariantGame.windUpRally), isA<RallyGameScreen>());
    expect(openVariantRound(VariantGame.bumperRound), isA<GameScreen>());
  });

  test('the helper hands the night settings to the rally screen', () {
    const settings = NightSettings(rallyLaps: 4, steeringHelp: RallySteeringHelp.strong, timerScale: 2.0);
    final screen = openVariantRound(VariantGame.windUpRally, settings: settings) as RallyGameScreen;
    expect(screen.laps, 4);
    expect(screen.help, SteeringHelp.strong);
    expect(screen.timerScale, 2.0);
    expect(screen.drift, DriftTiming.normal, reason: 'the night default is Normal');
  });

  test('the helper hands the Drift choice to the rally screen', () {
    final expected = {
      RallyDrift.quick: DriftTiming.quick,
      RallyDrift.normal: DriftTiming.normal,
      RallyDrift.slow: DriftTiming.slow,
    };
    for (final entry in expected.entries) {
      final screen =
          openVariantRound(VariantGame.windUpRally, settings: NightSettings(drift: entry.key)) as RallyGameScreen;
      expect(screen.drift, entry.value, reason: entry.key.name);
    }
  });

  testWidgets('a race runs from the waiting card to its results card', (tester) async {
    // A short hard stop, so the scripted race ends on its own.
    await pumpHost(tester, screen: const RallyGameScreen(laps: 3, timerScale: 0.02));
    expect(find.text('Wind-Up Rally'), findsOneWidget);
    expect(find.byKey(const Key('rallyField')), findsNothing);
    await tester.tap(find.byKey(const Key('rallyStart')));
    await tester.pump();
    expect(find.byKey(const Key('rallyField')), findsOneWidget);
    for (var i = 0; i < 200; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byKey(const Key('rallyResults')), findsOneWidget);
    expect(find.byKey(const Key('winnerBanner')), findsOneWidget);
    expect(find.textContaining('wins!'), findsOneWidget);
    expect(find.byKey(const Key('rallyAgain')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
