import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/art/city_standing.dart';
import 'package:party_host/src/city/city_snapshot.dart';
import 'package:party_host/src/city/gate_round.dart' show gateRivals;
import 'package:party_host/src/city/stop_reveal_steps.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_final.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/testing.dart' show FakeSoundPlayer;

import 'city_rig.dart';
import 'maphome_tv_support.dart';
import 'systest_support.dart';

// The widget keys of the map home screen (Part B). Slices B3 to B8 must use these names; the reused ones already exist.
// New:
//   nightMapHome          the map home screen (root of its body); on a City Rush night only
//   mapHomeLine-<id>      one rank line (4 players) or corner line (5-8 players) per player
//   mapHomeHeaderLine     the header's second line, "Closest to the Plaza leads", a Text, between games
//   mapHomeCrownLine      the final crown line: the champions and why (NightText.crownPlaza...), on the final map
//   mapHomeTileOutline    one outline per tile the reveal builds
//   mapHomeTilePlus       one "+1 tile" pill per new tile, at 4 players only
//   mapHomeGateLine       the reveal's gate result line ("<name> opened ...")
//   mapHomeStartGame      the "Start game N" button; mapHomeWaitBar the wait bar; mapHomeVoteStrip the vote strip
//   mapHomeNextCard       the host phone's next-game card (maphome_flow_test.dart)
// Reused: nightScoreChip, nightLastRoundBanner, stopTimer, stopOvertake, lastRoundBeat, nightBackToGames, nightScoreboard.
const nightMapHome = 'nightMapHome';
const mapHomeHeaderLine = 'mapHomeHeaderLine';
const mapHomeCrownLine = 'mapHomeCrownLine';
const mapHomeTileOutline = 'mapHomeTileOutline';
const mapHomeTilePlus = 'mapHomeTilePlus';
const mapHomeGateLine = 'mapHomeGateLine';
const mapHomeStartGame = 'mapHomeStartGame';

/// The skips the red run (recorded in the B1 commit message) lifts as the slices land.
const _b6 = 'map-home Part B: built in B6';
const _b7 = 'map-home Part B: built in B7';

/// Whether [finder] holds [text] (on the widget itself or inside it).
Finder _hasText(Finder finder, String text) => find.descendant(of: finder, matching: find.text(text), matchRoot: true);

/// The header chip (and the banner, when shown) ends left of the stop's timer.
void _expectChipLeftOfTimer(WidgetTester tester, String reason) {
  expect(key('stopTimer'), findsOneWidget, reason: '$reason: the stop timer');
  final chip = tester.getRect(key('nightScoreChip'));
  expect(chip.right, lessThanOrEqualTo(tester.getRect(key('stopTimer')).left), reason: '$reason: chip $chip');
  if (key('nightLastRoundBanner').evaluate().isNotEmpty) {
    final banner = tester.getRect(key('nightLastRoundBanner'));
    expect(banner.right, lessThanOrEqualTo(tester.getRect(key('stopTimer')).left), reason: '$reason: banner $banner');
  }
}

/// Seat 1 and 2 build in game 1; seat 1 builds again in game 2 (and passes seat 2); the rest save. Returns the rig at
/// game 2's reveal, [revealStartMs] in.
Future<CityRig> _openAtOvertakeReveal(WidgetTester tester, int players) async {
  final rig = await openTv(tester, players);
  final seats = rig.seats;
  await playGame(rig, 1);
  await rig.finishStop(1, picks: {...everyoneSaves(rig), seats[0]: stopBuildId, seats[1]: stopBuildId});
  await playGame(rig, 2);
  final stopRound = rig.container.read(cityStopProvider)!.controller.round!;
  final picks = {...everyoneSaves(rig), seats[0]: stopBuildId};
  for (final id in seats) {
    await rig.pickCard(id, 2, picks[id]!);
  }
  await rig.t.until(() => stopRound.lockedIds.length == seats.length);
  stopRound.close();
  await rig.t.until(() => rig.container.read(cityStopProvider)?.reveal != null);
  await tester.pump(const Duration(milliseconds: revealStartMs + 100));
  return rig;
}

void main() {
  for (final players in [4, 8]) {
    systestWidgets('MH5: the TV stop at $players players shows no points and no line or chip over a road tile', (
      tester,
    ) async {
      final rig = await openTv(tester, players);
      await playUpToStop(tester, rig, 1);

      expect(key(nightMapHome), findsOneWidget, reason: 'a City Rush night\'s stop is on the map home');
      expect(key('nightScoreboard'), findsNothing, reason: 'the points card is gone');
      expect(find.textContaining(RegExp(r'\bpoints?\b|\bpts\b', caseSensitive: false)), findsNothing);
      for (final id in rig.seats) {
        expect(key('mapHomeLine-$id'), findsOneWidget, reason: 'a line for $id');
        expect(key('nightRoundPoints-$id'), findsNothing, reason: 'no points beside $id');
      }
      expect(anyMapHomeLine, findsNWidgets(players), reason: 'rank lines at 4, corner lines at 5-8: one per player');
      // At the stop the header's second line says where the shop is (4 players) or how many locked in (5-8), as pictures
      // T1a and T1ba draw; "Closest to the Plaza leads" is between games (T1b), checked below.
      expect(
        _hasText(key(mapHomeHeaderLine), players <= 4 ? 'Shop: on your phone' : '0 of $players locked in'),
        findsOneWidget,
      );
      expectNoTileUnder(tester, {
        'a line': anyMapHomeLine,
        'the header line': key(mapHomeHeaderLine),
        'the chip': key('nightScoreChip'),
      });
      expect(tester.takeException(), isNull);

      await rig.finishStop(1, picks: everyoneSaves(rig));
      expect(key(nightMapHome), findsOneWidget, reason: 'the map stays home between games');
      expect(_hasText(key(mapHomeHeaderLine), 'Closest to the Plaza leads'), findsOneWidget);
      expect(anyMapHomeLine, findsNWidgets(players), reason: 'the lines stay between games');
      expectNoTileUnder(tester, {'a line': anyMapHomeLine, 'the header line': key(mapHomeHeaderLine)});
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  systestWidgets('MH6: at 4 players the banner and chip end left of the timer, the banner on the last round only', (
    tester,
  ) async {
    final rig = await openTv(tester, 4);
    await playUpToStop(tester, rig, 1);
    expect(key(nightMapHome), findsOneWidget);
    _expectChipLeftOfTimer(tester, 'game 1');
    expect(key('nightLastRoundBanner'), findsNothing, reason: 'game 1 is not before the last round');

    await rig.finishStop(1, picks: everyoneSaves(rig));
    await playGame(rig, 2);
    await rig.finishStop(2, picks: everyoneSaves(rig));
    await playGame(rig, 3);
    await tester.pump();
    expect(key('nightLastRoundBanner'), findsNothing, reason: 'game 3 is not before the last round');
    await rig.finishStop(3, picks: everyoneSaves(rig));
    await playGame(rig, 4);
    await tester.pump();
    expect(key('nightLastRoundBanner'), findsOneWidget, reason: 'the stop before the last round says it is double');
    _expectChipLeftOfTimer(tester, 'game 4');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  systestWidgets('MH6: at 8 players the chip ends left of the timer', (tester) async {
    final rig = await openTv(tester, 8);
    await playUpToStop(tester, rig, 1);
    expect(key(nightMapHome), findsOneWidget);
    _expectChipLeftOfTimer(tester, '8 players');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final players in [4, 8]) {
    systestWidgets('MH9: the reveal outlines the new tile, passes a rival and pays the saver, at $players players', (
      tester,
    ) async {
      final rig = await _openAtOvertakeReveal(tester, players);
      expect(key(nightMapHome), findsOneWidget);
      expect(key(mapHomeTileOutline), findsNWidgets(1), reason: 'one new tile, one outline');
      if (players == 4) {
        expect(find.text('+1 tile'), findsOneWidget, reason: 'the pill names the tile at 4 players');
        expect(key(mapHomeTilePlus), findsNWidgets(1));
      } else {
        expect(find.text('+1 tile'), findsNothing, reason: 'five or more pills tangle: outlines only at 8');
        expect(key(mapHomeTilePlus), findsNothing);
      }
      expect(key('stopOvertake'), findsOneWidget, reason: 'seat 1 builds its second tile and passes seat 2');

      await tester.pump(const Duration(milliseconds: revealStepMs + revealOvertakeExtraMs + 100));
      expect(find.textContaining('+2 Bolts'), findsWidgets, reason: 'a player who saved earns the save bonus');

      if (players == 4) {
        final standing = {for (final s in cityStandings(citySnapshot(rig.night))) s.playerId: s.rank};
        final order = lineOrder(tester);
        expect(order.first, rig.seats.first, reason: 'two tiles built: first in line, re-ranked at once');
        expect([for (final id in order) standing[id]], [for (final id in order) standing[id]]..sort());
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }, skip: _b6);
  }

  systestWidgets('MH9: a rival that opens the gate gets a line naming it', (tester) async {
    final rig = await openTv(tester, 4);
    final seats = rig.seats;
    for (var game = 1; game <= 2; game++) {
      await playGame(rig, game);
      await rig.finishStop(game, picks: everyoneSaves(rig));
    }
    final rival = gateRivals(rig.night, seats.first).first;
    await playGame(rig, 3);
    expect(rig.night.board.gate, isNotNull, reason: 'the gate stands on a rival road');
    final stopRound = rig.container.read(cityStopProvider)!.controller.round!;
    for (final id in seats) {
      await rig.pickCard(id, 3, id == rival ? stopBuildId : stopSaveId);
    }
    await rig.t.until(() => stopRound.lockedIds.length == seats.length);
    stopRound.close();
    await rig.t.until(() => rig.container.read(cityStopProvider)?.reveal != null);
    await tester.pump(const Duration(milliseconds: revealStartMs + 100));

    expect(key(nightMapHome), findsOneWidget);
    expect(key(mapHomeGateLine), findsOneWidget, reason: 'the gate result is one line');
    expect(find.descendant(of: key(mapHomeGateLine), matching: find.textContaining('opened')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: _b6);

  systestWidgets('MH10: the final map crowns the champions with the reason, once, and Back and Escape ask to end', (
    tester,
  ) async {
    final sounds = FakeSoundPlayer();
    final rig = await openTv(tester, 4, overrides: [soundPlayerProvider.overrideWithValue(sounds)]);
    for (var game = 1; game <= 5; game++) {
      await playGame(rig, game);
      await rig.finishStop(game, picks: everyoneSaves(rig));
    }
    await tester.pump(const Duration(milliseconds: 100));
    final night = rig.container.read(partyNightProvider)!;
    final outcome = finalOutcome(night, rig.night, rig.container.read(gamePlayersProvider));

    expect(key(nightMapHome), findsOneWidget, reason: 'the final scores are on the map');
    expect(key(mapHomeCrownLine), findsOneWidget);
    expect(_hasText(key(mapHomeCrownLine), outcome.reason!), findsOneWidget, reason: 'the crown says why');
    expect(key('nightBackToGames'), findsOneWidget, reason: 'the night\'s one button');
    expect(key(mapHomeStartGame), findsNothing);
    expect(sounds.played.where((s) => s == 'celebration').length, 1, reason: 'the celebration plays once');
    await tester.pump(const Duration(seconds: 1));
    expect(sounds.played.where((s) => s == 'celebration').length, 1, reason: 'not again on a rebuild');

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(NightLeaveDialog), findsOneWidget, reason: 'Back asks to end the night');
    await tester.tapAt(const Offset(5, 5));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(NightLeaveDialog), findsNothing, reason: 'a tap outside leaves it running');
    expect(rig.container.read(partyNightProvider), isNotNull);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(NightLeaveDialog), findsOneWidget, reason: 'Escape asks to end the night too');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  systestWidgets('MH10: under the last round beat Escape asks nothing, and again once the round starts', (
    tester,
  ) async {
    final rig = await openTv(tester, 4);
    for (var game = 1; game <= 4; game++) {
      await playGame(rig, game);
      await rig.finishStop(game, picks: everyoneSaves(rig));
    }
    await tester.pump(const Duration(milliseconds: 100));
    expect(key('lastRoundBeat'), findsOneWidget, reason: 'the stop before the last round ends in the beat');

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(NightLeaveDialog), findsNothing, reason: 'no dialog under the beat');
    expect(key('lastRoundBeat'), findsOneWidget);

    rig.container.read(nightFlowControllerProvider)!.startNow();
    await tester.pump(const Duration(milliseconds: 300));
    expect(key('lastRoundBeat'), findsNothing, reason: 'the beat clears when the round starts');
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(NightLeaveDialog), findsOneWidget, reason: 'Escape asks again');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  // The frames of stop_view_thumby_test: a landscape phone (side), a tablet and the TV (corner), and a taller screen
  // (strip). The device is the frame times the scale.
  const devices = <(String, Size, ThumbySpot)>[
    ('landscape phone', Size(800, 360), ThumbySpot.side),
    ('tablet', Size(1280, 800), ThumbySpot.corner),
    ('TV', Size(1920, 1080), ThumbySpot.corner),
    ('tall screen', Size(640, 480), ThumbySpot.strip),
  ];
  for (final (name, device, spot) in devices) {
    systestWidgets('MH12: on the $name the map home keeps out of Thumby\'s $spot and the empty slot draws nothing', (
      tester,
    ) async {
      final rig = await openTv(tester, 4, device: device);
      await playUpToStop(tester, rig, 1);
      expect(key(nightMapHome), findsOneWidget);
      final info = HostFrameInfo.of(tester.element(key(nightMapHome)));
      expect(info.thumbySpot, spot, reason: '$name: frame ${info.frame}');

      Rect inFrame(Finder finder) {
        final r = tester.getRect(finder);
        return Rect.fromLTRB(r.left / info.scale, r.top / info.scale, r.right / info.scale, r.bottom / info.scale);
      }

      final shown = <String, Rect>{
        'map': inFrame(find.byType(CityMapView)),
        'chip': inFrame(key('nightScoreChip')),
        'timer': inFrame(key('stopTimer')),
        'header line': inFrame(key(mapHomeHeaderLine)),
        for (final id in rig.seats) 'line $id': inFrame(key('mapHomeLine-$id')),
      };
      for (final e in shown.entries) {
        switch (info.thumbySpot) {
          case ThumbySpot.side:
            expect(e.value.right, lessThanOrEqualTo(info.frame.width - info.extraW + 0.5), reason: '$name ${e.key}');
          case ThumbySpot.strip:
            expect(e.value.bottom, lessThanOrEqualTo(info.frame.height - info.extraH + 0.5), reason: '$name ${e.key}');
          case ThumbySpot.corner:
            break;
        }
      }
      expect(find.byType(ThumbySlot), findsOneWidget, reason: 'the empty slot stays in the screen');
      expect(tester.getSize(find.byType(ThumbySlot)), Size.zero, reason: 'and draws nothing');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }, skip: _b7);
  }
}
