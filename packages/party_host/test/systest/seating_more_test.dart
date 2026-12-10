import 'dart:math';

import 'package:connection/connection.dart' show GamepadButton;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_pick_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/variant.dart';
import 'package:puzzle_game/puzzle_game.dart';

import '../support/host_harness.dart';
import 'opening_support.dart';
import 'seating_support.dart';

/// seating58 system cases SE9-SE14 (docs/test/system-test-plan.md); SE1-SE8 are in seating_test.dart. SE9 and SE11 were
/// controls that passed before and after the lib work; SE10 and SE12-SE14 failed on purpose until it landed.

/// A night with 6 phones' start card, game 1 opened by the Shape Race button ([picked] false) or by the night's own
/// picker ([picked], with [seed] for its random source), and the opening shown up to beat 4 (the Bolts card).
Future<OpeningRig> _atBeat4(
  WidgetTester tester, {
  required NightSettings settings,
  bool picked = false,
  int seed = 1,
}) async {
  final rig = await openOpeningNight(
    tester,
    players: 6,
    settings: settings,
    overrides: [nightRandomProvider.overrideWithValue(Random(seed))],
  );
  picked ? await tapStartPick(tester) : await tapShapeRace(tester);
  expect(await waitForOpening(tester, maxS: 10), isTrue, reason: 'Start the night shows the opening');
  await nextThroughCards(tester, cards: openingLongCards - 1);
  expect(find.byKey(const Key('openingBoltsPanel')), findsOneWidget, reason: 'beat 4, the Bolts card, is showing');
  return rig;
}

void main() {
  group('seating58: who is paid and who sits (controls)', () {
    testWidgets('SE9: a roster phone that never joined stays unseated and is paid as a loser', (tester) async {
      final rig = await openHandPick(tester, players: 4);
      await pickLevel(tester, Level.easy);
      for (final id in ['p1', 'p2', 'p3']) {
        await press(tester, rig.fake, id, GamepadButton.a);
      }

      final round = await playToNext(tester, rig);

      expect(round.match.teams.keys, unorderedEquals(['p1', 'p2', 'p3']), reason: 'p4 never pressed A: unseated');
      for (final id in ['p1', 'p2', 'p3']) {
        final won = round.match.teams[id] == PuzzleSide.left;
        expect(round.paid[id], won ? teamWinnerBolts : teamLoserBolts, reason: '$id ${won ? 'won' : 'lost'}');
      }
      expect(round.paid['p4'], teamLoserBolts, reason: 'the unseated p4 is paid as a loser, 1 Bolt');
    });

    testWidgets('SE9: on a drawn team round the unseated roster phone is paid the draw Bolts, 2', (tester) async {
      final rig = await openHandPick(tester, players: 4);
      await pickLevel(tester, Level.easy);
      for (final id in ['p1', 'p2', 'p3']) {
        await press(tester, rig.fake, id, GamepadButton.a);
      }

      final round = await playToNext(tester, rig, draw: true);

      expect(round.match.teams, isNot(contains('p4')), reason: 'p4 is unseated');
      expect(round.paid, {for (var n = 1; n <= 4; n++) 'p$n': 2}, reason: 'a draw pays every roster player 2');
    });

    testWidgets('SE11: a phone that joins during a round is not seated in it', (tester) async {
      final rig = await joinedNight(tester, players: 3, level: Level.easy);
      await press(tester, rig.fake, 'p1', GamepadButton.start);
      await navigated(tester);
      expect(find.byType(PuzzleScreen), findsOneWidget, reason: 'the round is on');
      final seated = Map.of(currentMatch(tester).teams);
      expect(seated.keys, unorderedEquals(['p1', 'p2', 'p3']));

      await phoneJoins(tester, rig, 4);
      await press(tester, rig.fake, 'p4', GamepadButton.a);
      await tester.pump(const Duration(seconds: 1));

      expect(currentMatch(tester).teams, seated, reason: 'p4 joined during the round: nobody changes seat, p4 is out');
    });
  });

  group('seating58: the opening and the first game of a 5-8 player night', () {
    testWidgets('SE10: opening beat 4 at 6 players with Shape Race as game 1 shows the team pay boxes', (tester) async {
      await _atBeat4(tester, settings: cityRushNight);

      expect(find.text('Game 1: Shape Race'), findsOneWidget);
      expect(find.byKey(const Key('openingPayWinning')), findsOneWidget, reason: 'the winning team box');
      expect(find.byKey(const Key('openingPayOther')), findsOneWidget, reason: 'the other team box');
      expect(find.text('2 Bolts a tile'), findsOneWidget, reason: '6 players pay 2 Bolts a tile');
    });

    testWidgets(
      'SE12: an Easy..Hard night with 5 phones, director picker: game 1 is not Easy Shape Race; it is a Medium or '
      'harder Shape Race or a Bumper Round (any level)',
      (tester) async {
        // The director's first pick takes the easiest tier the pool has, so only the pool decides it. One draw
        // (pickFor(1)) per seed, seeds 1-12, on the real NightPickNotifier with the repo's map data.
        for (final seed in pickSeeds) {
          final picks = (await tester.runAsync(
            () => shufflePicks(
              players: 5,
              settings: cityRushNight,
              seed: seed,
              rounds: 1,
              pickerKind: NightPicker.director,
            ),
          ))!;
          final pick = picks.single;
          expect(pick, isNotNull, reason: 'seed $seed: the night has a game 1');
          final easyShape = pick!.game == VariantGame.shapeRace && pick.tier == Level.easy;
          expect(easyShape, isFalse, reason: 'seed $seed: game 1 is $pick, not Easy Shape Race');
          expect(
            pick.game,
            anyOf(VariantGame.shapeRace, VariantGame.bumperRound),
            reason: 'seed $seed: game 1 is a Shape Race or a Bumper Round',
          );
        }
      },
    );

    testWidgets('SE13: an Easy-only night with 6 phones: game 1 is Bumper Round and beat 4 has no team pay boxes', (
      tester,
    ) async {
      final night = easyOnlyNight.copyWith(picker: NightPicker.director);
      // One draw (pickFor(1)) per seed, seeds 1-12, then the opening of the night drawn with seed 1.
      for (final seed in pickSeeds) {
        final picks = (await tester.runAsync(
          () => shufflePicks(players: 6, settings: night, seed: seed, rounds: 1, pickerKind: NightPicker.director),
        ))!;
        expect(picks.single?.game, VariantGame.bumperRound, reason: 'seed $seed: game 1 is ${picks.single}');
      }

      await _atBeat4(tester, settings: night, picked: true);

      expect(find.text('Game 1: Bumper Round'), findsOneWidget, reason: 'the opening names game 1');
      expect(find.byKey(const Key('openingPayWinning')), findsNothing, reason: 'a Bumper Round has no team pay');
      expect(find.byKey(const Key('openingPayOther')), findsNothing);
    });
  });

  group('seating58: a night whose only Shape Race is Easy', () {
    testWidgets('SE15: Shape Race only, Easy only, 6 phones: Bumper Round fills the rounds and the tile is hidden', (
      tester,
    ) async {
      final night = cityRushNight.copyWith(pool: {'shapeRace'}, difficultyMax: Level.easy);
      // The game setting names only Shape Race and the levels allow only Easy, so the 5+ rule empties the pool: every
      // round of every seeded night is a Bumper Round, never an empty hand pick.
      for (final seed in pickSeeds) {
        final picks = (await tester.runAsync(
          () => shufflePicks(players: 6, settings: night, seed: seed, pickerKind: NightPicker.director),
        ))!;
        expect(picks, everyElement(isNotNull), reason: 'seed $seed: every round has a game');
        expect(
          [for (final v in picks) v?.game],
          everyElement(VariantGame.bumperRound),
          reason: 'seed $seed: Bumper Round fills those rounds',
        );
      }

      // The games list with the night running (the roster frozen at 6): the night is started on it directly, because
      // leaving the start card drops an unstarted night.
      final rig = await openOpeningNight(tester, players: 6, settings: night);
      Navigator.of(tester.element(find.byType(NightStartScreen))).pop();
      await tester.pumpAndSettle();
      app(tester).read(cityNightProvider.notifier).start(night, [for (final p in rosterOf(rig)) p.id]);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('pickArena')), findsOneWidget, reason: 'the games list is showing');
      expect(find.byKey(const Key('pickShapeRace')), findsNothing, reason: 'the Shape Race tile is hidden, not greyed');
      expect(find.text('Shape Race'), findsNothing);
    });
  });

  group('seating58: a phone that joins between rounds', () {
    testWidgets('SE14: the 7th phone watches the next Shape Race, is not paid and cannot take a roster seat', (
      tester,
    ) async {
      final rig = await openHandPick(tester, players: 6);
      await phoneJoins(tester, rig, 7);
      await pickLevel(tester, Level.medium);
      final roster = rosterOf(rig).where((p) => p.id != 'p7').toList();
      await press(tester, rig.fake, 'p7', GamepadButton.a); // the late phone taps first
      for (final p in roster) {
        await press(tester, rig.fake, p.id, GamepadButton.a);
      }

      expect(seatedOn(tester, rig, 'left'), 3, reason: 'three of the six roster players on the left');
      expect(seatedOn(tester, rig, 'right'), 3, reason: 'three on the right');
      final round = await playToNext(tester, rig);

      expect(round.match.teams.keys, unorderedEquals([for (final p in roster) p.id]), reason: 'the 6 roster players');
      expect(round.match.teams, isNot(contains('p7')), reason: 'p7 watches');
      expect(round.paid, isNot(contains('p7')), reason: 'p7 is not in the city, so it is not paid');
    });
  });
}
