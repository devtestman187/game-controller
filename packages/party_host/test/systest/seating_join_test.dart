import 'package:connection/connection.dart' show GamepadButton;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:puzzle_game/puzzle_game.dart';

import '../support/host_harness.dart';
import 'opening_support.dart';
import 'seating_support.dart';

/// seating58 slice 3: the join screen and the round settings of a City Rush night seat the frozen roster, half a
/// side each (5 = 3+2, 6 = 3+3, 7 = 4+3, 8 = 4+4), whatever the host's "players per side" says, and the round plays
/// with the same per-side number. SE1-SE4 and SE14 (seating_test.dart, seating_more_test.dart) play the whole rounds.
void main() {
  group('seating58 slice 3: the join screen at 5 to 8 phones', () {
    for (final c in const [(5, 3, 2), (6, 3, 3), (7, 4, 3), (8, 4, 4)]) {
      final (players, left, right) = c;
      testWidgets('$players phones, Medium, "players per side" 2: $left+$right, no watching line', (tester) async {
        final rig = await joinedNight(tester, players: players, level: Level.medium, maxPerSide: 2);

        expectEverySeated(tester, rig, left: left, right: right);
      });
    }

    for (final players in const [7, 8]) {
      testWidgets('Hard at $players phones is 4 a side, never 5', (tester) async {
        final rig = await joinedNight(tester, players: players, level: Level.hard, maxPerSide: 2);

        expectEverySeated(tester, rig, left: 4, right: players - 4);
      });
    }

    testWidgets('a phone that joined after the night started never takes a roster seat, even tapping first', (
      tester,
    ) async {
      final rig = await openHandPick(tester, players: 6);
      await phoneJoins(tester, rig, 7);
      await pickLevel(tester, Level.medium);
      await press(tester, rig.fake, 'p7', GamepadButton.a);
      await press(tester, rig.fake, 'p7', GamepadButton.dpadLeft);
      expect(seatedOn(tester, rig, 'left') + seatedOn(tester, rig, 'right'), 0, reason: 'p7 watches');
      for (final p in rosterOf(rig).where((p) => p.id != 'p7')) {
        await press(tester, rig.fake, p.id, GamepadButton.a);
      }

      expect(seatedOn(tester, rig, 'left'), 3);
      expect(seatedOn(tester, rig, 'right'), 3);
      final p7 = rosterOf(rig).singleWhere((p) => p.id == 'p7');
      expect(find.text('Game full, watching: ${p7.label}'), findsOneWidget, reason: 'only the late phone waits');
    });
  });

  group('seating58 slice 3: the round plays with the same per-side number', () {
    testWidgets('8 phones: the round\'s settings say 4 a side, so 9 score pop-ups fit', (tester) async {
      final rig = await joinedNight(tester, players: 8, level: Level.medium, maxPerSide: 2);
      await press(tester, rig.fake, rosterOf(rig).first.id, GamepadButton.start);
      await navigated(tester);

      final settings = tester.widget<PuzzlePlayView>(find.byType(PuzzlePlayView)).settings();
      expect(settings.maxPerSide, 4, reason: 'the host setting (2) does not limit a seated night');
      expect(settings.night, isTrue);
      expect(PuzzlePoints.maxPopupsFor(settings.maxPerSide), 9, reason: '2 * 4 + 1');
    });

    testWidgets('a 4-phone City Rush night keeps the host setting', (tester) async {
      final rig = await joinedNight(tester, players: 4, level: Level.medium, maxPerSide: 3);
      await press(tester, rig.fake, rosterOf(rig).first.id, GamepadButton.start);
      await navigated(tester);

      expect(tester.widget<PuzzlePlayView>(find.byType(PuzzlePlayView)).settings().maxPerSide, 3);
      expect(app(tester).read(cityNightProvider)!.playerIds, hasLength(4));
    });
  });

  group('seating58 slice 3: render checks, 4 a side', () {
    for (final size in const [Size(960, 540), Size(852, 393)]) {
      testWidgets('4+4 join screen and round at ${size.width.toInt()}x${size.height.toInt()}', (tester) async {
        final rig = await joinedNight(tester, players: 8, level: Level.medium);
        tester.view.physicalSize = size;
        await tester.pumpAndSettle();
        expectEverySeated(tester, rig, left: 4, right: 4);
        expect(tester.takeException(), isNull, reason: 'the join screen draws without an overflow');

        await press(tester, rig.fake, rosterOf(rig).first.id, GamepadButton.start);
        await navigated(tester);
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(PuzzleScreen), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'the board and pad draw without an overflow');
      });
    }
  });
}
