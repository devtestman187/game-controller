import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/night/variant.dart';
import 'package:puzzle_game/puzzle_game.dart';
import 'package:test_game/test_game.dart' show ArenaMode;

import '../support/host_harness.dart';
import 'opening_support.dart';
import 'seating_support.dart';

/// seating58 system cases SE1-SE8 (docs/test/system-test-plan.md): who sits where on a City Rush night's Shape Race at
/// 5 to 8 players, and which Shape Race levels such a night offers. They are written before the lib work and use only
/// what the host showed then. SE1-SE6 failed on purpose until the seating slices landed; SE7 and SE8 were controls that
/// passed before and after. SE9-SE14 are in seating_more_test.dart.
///
/// SE1 and SE4 play the real round to its end (JoinScreen, PuzzleScreen, Next), and SE5 the real Bumper Round.
void main() {
  group('seating58: seats at 5 to 8 players', () {
    testWidgets('SE1: 5 phones, Shape Race Medium: 3+2 seated, nobody watching, winners get 3 and losers 1', (
      tester,
    ) async {
      final rig = await joinedNight(tester, players: 5, level: Level.medium);

      expectEverySeated(tester, rig, left: 3, right: 2);
      await playRealRound(tester, rig, left: 3, right: 2);
    });

    testWidgets('SE2: 6 phones, Shape Race Medium: 3+3 seated, nobody watching', (tester) async {
      final rig = await joinedNight(tester, players: 6, level: Level.medium);

      expectEverySeated(tester, rig, left: 3, right: 3);
    });

    testWidgets('SE3: 7 phones, Shape Race Hard: 4+3 seated, nobody watching', (tester) async {
      final rig = await joinedNight(tester, players: 7, level: Level.hard);

      expectEverySeated(tester, rig, left: 4, right: 3);
    });

    testWidgets('SE4: 8 phones, Medium, "players per side" set to 2: 4+4 seated, the round plays to its end', (
      tester,
    ) async {
      final rig = await joinedNight(tester, players: 8, level: Level.medium, maxPerSide: 2);

      expectEverySeated(tester, rig, left: 4, right: 4);
      await playRealRound(tester, rig, left: 4, right: 4);
    });
  });

  group('seating58: the levels a 5-8 player night offers', () {
    testWidgets('SE5: an Easy-only night with 6 phones plays a Bumper Round and never picks Shape Race', (
      tester,
    ) async {
      // The Bumper Round plays through for all six phones (it works today)...
      final rig = await openOpeningNight(tester, players: 6, settings: easyOnlyNight);
      await startAndSeeOpening(tester);
      await tapSkip(tester);
      expectGameOneOpen(tester);
      await readyUp(tester, rig.fake);
      await roundStarted(tester);
      final snapshot = arenaSnapshot(tester);
      expect(snapshot.mode, ArenaMode.bumper);
      expect(snapshot.players, hasLength(6), reason: 'all six phones are on the field');
      while (arenaSnapshot(tester).timeLeftMs! > 0) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(find.byKey(const Key('next')), findsOneWidget, reason: 'the round ends normally');

      // ...and the night's own picker (the shuffle, seeded, five rounds) names no Shape Race and fills every round.
      for (final seed in pickSeeds) {
        final picks = (await tester.runAsync(() => shufflePicks(players: 6, settings: easyOnlyNight, seed: seed)))!;
        expect(picks, everyElement(isNotNull), reason: 'seed $seed: every round has a game');
        expect(
          [for (final v in picks) v?.game],
          everyElement(VariantGame.bumperRound),
          reason: 'seed $seed: an Easy-only night never offers Shape Race at 6 players',
        );
      }
    });

    testWidgets('SE6: an Easy..Hard night with 5 phones never picks Easy Shape Race and the hand pick hides it', (
      tester,
    ) async {
      const night = cityRushNight;
      // Twelve seeded nights of five rounds: the shuffle draws each of the seven variants before repeating, so today
      // Easy Shape Race comes up in most of them.
      const easyShape = Variant(game: VariantGame.shapeRace, tier: Level.easy);
      for (final seed in pickSeeds) {
        final picks = (await tester.runAsync(() => shufflePicks(players: 5, settings: night, seed: seed)))!;
        expect(picks, isNot(contains(easyShape)), reason: 'seed $seed: no Easy Shape Race at 5 players');
      }

      await openHandPick(tester, players: 5);
      expect(levelButton(Level.easy), findsNothing, reason: 'the hand pick does not offer Easy at 5 players');
      expect(levelButton(Level.medium), findsOneWidget);
      expect(levelButton(Level.hard), findsOneWidget);
    });
  });

  group('seating58: controls (pass before and after)', () {
    testWidgets('SE7: City Rush with 4 phones still offers Easy Shape Race, two a side', (tester) async {
      const night = cityRushNight;
      const easyShape = Variant(game: VariantGame.shapeRace, tier: Level.easy);
      final seen = <Variant?>{};
      for (final seed in pickSeeds) {
        seen.addAll((await tester.runAsync(() => shufflePicks(players: 4, settings: night, seed: seed)))!);
      }
      expect(seen, contains(easyShape), reason: 'the night\'s picker still yields Easy Shape Race at 4 players');

      final rig = await joinedNight(tester, players: 4, level: Level.easy);
      expectEverySeated(tester, rig, left: 2, right: 2);
    });

    testWidgets('SE8: a Quick night with 6 phones seats 2+2 and two watch', (tester) async {
      final rig = await joinedNight(tester, players: 6, level: Level.medium, settings: quickNight);

      expect(seatedOn(tester, rig, 'left'), 2);
      expect(seatedOn(tester, rig, 'right'), 2);
      final roster = rosterOf(rig);
      expect(
        find.text('Game full, watching: ${roster[4].label}, ${roster[5].label}'),
        findsOneWidget,
        reason: 'the fifth and sixth phone watch, as today',
      );
    });
  });
}
