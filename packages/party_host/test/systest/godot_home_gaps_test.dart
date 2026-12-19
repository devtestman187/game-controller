import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/art/city_life_painter.dart' show CityLifePainter;
import 'package:party_host/src/city/art/city_overlay_painter.dart' show CityOverlayPainter;
import 'package:party_host/src/city/gate_round.dart' show gateRivals;
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow.dart' show NightStage;
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/ui/city_face.dart' show CityStatusIcon, CityStatusIconKind;

import 'city_rig.dart';
import 'godot_home_support.dart';
import 'maphome_tv_support.dart';
import 'systest_support.dart';

// S-godot-home-gaps (docs/test/system-test-plan.md): what godot_home_matches_2d_test.dart does not compare with the 2D map
// home on a TV. A vote night is played to the how-to card of game 5: the header's second line with its bolt and "x2", the
// winners' structures and the bridge's tag are compared with what the 2D screen draws or gives its painters. A night where
// the director picks is played too: the top-right chip and the next-game line. A night the host picks sends no home message
// to the TV (it stays 2D), so it is not here. The final map is not here: the feed sends
// no home message for it (see the plan's row).

/// The 2D header's second line, and whether the bolt and "x2" stand after it (inside the header's own pill).
({String? line, bool bolt, bool times2}) _header(WidgetTester tester) {
  final header = key('mapHomeHeader');
  return (
    line: textOf(tester, key('mapHomeHeaderLine')),
    bolt: find
        .descendant(
          of: header,
          matching: find.byWidgetPredicate((w) => w is CityStatusIcon && w.kind == CityStatusIconKind.bolt),
        )
        .evaluate()
        .isNotEmpty,
    times2: find.descendant(of: header, matching: find.text('x2')).evaluate().isNotEmpty,
  );
}

/// The header's line and its bolt/"x2" against the message's `line` and `lastGame`; returns the message.
Map<String, Object?> _compareLastGame(
  WidgetTester tester,
  KeepHome home, {
  required bool lastGame,
  required String where,
}) {
  final msg = home.last!;
  final shown = _header(tester);
  expect(shown.line, msg['line'], reason: '$where: the header line');
  expect(msg.containsKey('lastGame'), lastGame, reason: '$where: lastGame is sent only when true');
  expect(shown.bolt, lastGame, reason: '$where: 2D draws the bolt only for the last-game line');
  expect(shown.times2, lastGame, reason: '$where: 2D writes "x2" only for the last-game line');
  return msg;
}

/// The chip's last-round banner on screen against the message's `lastRound`, and no last-game line beside it.
void _compareChip(WidgetTester tester, KeepHome home, {required bool lastRound, required String where}) {
  final msg = home.last!;
  expect(key('nightLastRoundBanner').evaluate().isNotEmpty, lastRound, reason: '$where: 2D chip banner');
  expect(msg.containsKey('lastRound'), lastRound, reason: '$where: lastRound is sent only when true');
  // The strip's box is always there to keep the chip in place; it holds a pill only while a vote's state is on screen.
  expect(
    find.descendant(of: key('mapHomeVoteStrip'), matching: find.byType(DecoratedBox)),
    findsNothing,
    reason: '$where: no vote is on screen',
  );
  if (lastRound) expect(msg['lastRound'], 'Last game!', reason: '$where: the banner words');
}

/// The structures the 2D map view hands its painter, as `owner:kind:gx,gy`, oldest first.
List<String> _drawnStructures(WidgetTester tester) {
  final painters = [
    for (final paint in tester.widgetList<CustomPaint>(find.byType(CustomPaint)))
      if (paint.painter is CityLifePainter) paint.painter! as CityLifePainter,
  ];
  expect(painters, hasLength(1), reason: 'one map view is on screen');
  return [
    for (final mark in painters.single.structures)
      '${mark.structure.ownerId}:${mark.structure.kind.name}:${mark.structure.cell.gx},${mark.structure.cell.gy}',
  ];
}

/// The gate the 2D map view hands its overlay painter: null for none, else whether it is open.
({bool open})? _drawnGate(WidgetTester tester) {
  final painters = [
    for (final paint in tester.widgetList<CustomPaint>(find.byType(CustomPaint)))
      if (paint.painter is CityOverlayPainter) paint.painter! as CityOverlayPainter,
  ];
  expect(painters, hasLength(1), reason: 'one map view is on screen');
  final gate = painters.single.scene.gate;
  return gate == null ? null : (open: gate.isOpen);
}

/// The message's structures as `owner:kind:gx,gy`, against what the 2D painter is given.
List<String> _compareStructures(WidgetTester tester, KeepHome home, {required String where}) {
  final sent = [
    for (final s in (home.last!['structures']! as List<Object?>).cast<Map<String, Object?>>())
      '${s['id']}:${s['kind']}:${s['gx']},${s['gy']}',
  ];
  expect(sent, _drawnStructures(tester), reason: '$where: the structures, oldest first');
  return sent;
}

/// Sets the home driver on a TV night's container.
KeepHome _attach(CityRig rig) {
  final home = KeepHome();
  rig.container.read(Provider<void>((ref) => attachGodotHome(ref, home)));
  return home;
}

NightStage _stage(CityRig rig) => rig.container.read(nightFlowControllerProvider)!.flow.stage;

void main() {
  systestWidgets('S-godot-home-gaps: a vote night, the last-game line, the winners structures and the bridge', (
    tester,
  ) async {
    final rig = await openTv(tester, 3, picker: NightPicker.vote);
    final home = _attach(rig);
    final seats = rig.seats;
    final winner = seats.first;
    String? rival;
    final scoreboards = <int, Map<String, Object?>>{};

    for (var game = 1; game <= 4; game++) {
      await rig.play(
        rig.solo({for (final (i, id) in seats.indexed) id: seats.length - i}),
        atMapHome: () async {
          await tester.pump();
          if (_stage(rig) != NightStage.scoreboard) return;
          // The vote is open: the header's second line is the last-game line only before the night's last game.
          scoreboards[game] = _compareLastGame(tester, home, lastGame: game == 4, where: 'game $game scoreboard');
          compareVoteStrip(tester, home, where: 'game $game scoreboard');
        },
      );
      final controller = rig.container.read(cityStopProvider)!.controller;
      if (controller.isGatePick) {
        rival = gateRivals(rig.night, winner).first;
        await rig.gatePick(winner, rival);
      }
      // The rival holds the gate shut in game 3 (it saves) and opens it in game 4 (it builds).
      await rig.finishStop(game, picks: {...everyoneSaves(rig), if (game == 4) rival!: stopBuildId});
      await tester.pump();
      final where = 'game $game how-to card';
      _compareLastGame(tester, home, lastGame: game == 4, where: where);

      // Winners' structures: the sole winner (the first seat) won every game, a trophy kiosk each (the rules: any game but
      // Shape Race), and the message lists what the map view is given.
      final sent = _compareStructures(tester, home, where: where);
      expect(sent, hasLength(game), reason: '$where: one structure per game played');
      expect(sent.every((s) => s.startsWith('$winner:trophyKiosk:')), isTrue, reason: '$where: owner and kind');
      expect(sent.toSet(), hasLength(game), reason: '$where: each stands on its own tile');

      // The bridge: 2D draws the gate's tag only for an open gate, with the words "Bridge open".
      final gate = _drawnGate(tester);
      if (game < 3) {
        expect(gate, isNull, reason: '$where: no gate yet');
        expect(home.last!.containsKey('bridge'), isFalse, reason: '$where: no gate, no bridge');
      } else if (game == 3) {
        expect(gate, isNotNull, reason: '$where: the gate stands');
        expect(gate!.open, isFalse, reason: '$where: it is shut');
        expect(home.last!.containsKey('bridge'), isFalse, reason: '$where: a shut gate has no tag, so no bridge');
      } else {
        expect(gate, isNotNull, reason: '$where: the gate stands');
        expect(gate!.open, isTrue, reason: '$where: the rival opened it');
        expect(home.last!['bridge'], {'open': true, 'words': 'Bridge open'}, reason: '$where: the tag');
      }
    }

    // Literals: by hand from the rules, "Last game!" and the flag only at the scoreboard before game 5.
    expect(scoreboards.keys, [1, 2, 3, 4], reason: 'every scoreboard was compared');
    for (final game in [1, 2, 3]) {
      expect(scoreboards[game]!['line'], 'Closest to the Plaza leads');
      expect(scoreboards[game]!.containsKey('lastGame'), isFalse);
    }
    expect(scoreboards[4]!['line'], 'Last game!');
    expect(scoreboards[4]!['lastGame'], true);
    expect(scoreboards[4]!.containsKey('lastRound'), isFalse, reason: 'the vote strip stands in the chip\'s slot');
    for (final game in [1, 2, 3, 4]) {
      expect(
        scoreboards[game]!['voteStrip'],
        containsPair('words', 'Vote on your phones!'),
        reason: 'game $game: vote open',
      );
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  systestWidgets(
    'S-godot-home-gaps: a night the director picks, the chip before the last game and the next-game line',
    (tester) async {
      final rig = await openTv(tester, 3, picker: NightPicker.director);
      final home = _attach(rig);
      final seats = rig.seats;
      final scoreboards = <int, Map<String, Object?>>{};
      final howTos = <int, Map<String, Object?>>{};

      for (var game = 1; game <= 4; game++) {
        await rig.play(
          rig.solo({for (final (i, id) in seats.indexed) id: seats.length - i}),
          atMapHome: () async {
            await tester.pump();
            if (_stage(rig) != NightStage.scoreboard) return;
            _compareChip(tester, home, lastRound: game == 4, where: 'game $game scoreboard');
            _compareLastGame(tester, home, lastGame: false, where: 'game $game scoreboard');
            scoreboards[game] = home.last!;
          },
        );
        final controller = rig.container.read(cityStopProvider)!.controller;
        if (controller.isGatePick) await rig.gatePick(seats.first, gateRivals(rig.night, seats.first).first);
        await rig.finishStop(game, picks: everyoneSaves(rig));
        await tester.pump();
        final where = 'game $game how-to card';
        _compareChip(tester, home, lastRound: game == 4, where: where);
        _compareLastGame(tester, home, lastGame: false, where: where);
        howTos[game] = home.last!;
        // The director picks the next game: the card has the next-game line, in the message and on screen.
        expect(home.last!.containsKey('next'), isTrue, reason: '$where: next in a night the director picks');
        expect(key('mapHomeNext'), findsOneWidget, reason: '$where: next-game line on 2D');
        expect(textOf(tester, key('mapHomeTitle')), home.last!['title'], reason: '$where: the map home is on screen');
      }

      // Literals: the chip's banner is for the gaps before game 5 only, and "x2" is the banner's, never the header's.
      for (final game in [1, 2, 3]) {
        expect(scoreboards[game]!.containsKey('lastRound'), isFalse, reason: 'game $game scoreboard');
        expect(howTos[game]!.containsKey('lastRound'), isFalse, reason: 'game $game how-to card');
      }
      expect(scoreboards[4]!['lastRound'], 'Last game!');
      expect(howTos[4]!['lastRound'], 'Last game!');
      expect(howTos[4]!['title'], 'After game 4 of 5');
      expect(howTos[4]!['line'], 'Closest to the Plaza leads', reason: 'no vote, so no last-game line');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
