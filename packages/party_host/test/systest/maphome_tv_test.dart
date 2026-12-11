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
import 'package:party_host/src/night/night_settings.dart' show NightPicker;
import 'package:party_host/src/ui/city_face.dart' show CityStatusIcon, CityStatusIconKind;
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

/// Each line stands in its seat's room (pictures T1a and T1ba), whatever its rank: at four players or fewer seats 1-2 in
/// the left column and 3-4 in the right one; with more, seats 1-2 top left, 3-4 bottom left, 5-6 top right, 7-8 bottom right.
void _expectLinesBySeat(WidgetTester tester, List<String> seats) {
  final r = [for (final id in seats) tester.getRect(key('mapHomeLine-$id'))];
  void same(double a, double b, String what) => expect(a, closeTo(b, 0.01), reason: what);
  same(r[0].left, r[1].left, 'seats 1 and 2 share a column');
  expect(r[0].top, lessThan(r[1].top), reason: 'seat 1 above seat 2');
  if (seats.length <= 4) {
    if (seats.length > 2) {
      expect(r[2].left, greaterThan(r[0].right), reason: 'seat 3 in the right column');
      same(r[2].top, r[0].top, 'seat 3 level with seat 1');
    }
    if (seats.length > 3) same(r[3].top, r[1].top, 'seat 4 level with seat 2');
  } else {
    same(r[2].left, r[0].left, 'seat 3 in the left column');
    same(r[2].top, r[3].top - (r[1].top - r[0].top), 'seats 3 and 4 are a pair');
    expect(r[2].top, greaterThan(r[1].bottom + 100), reason: 'seats 3-4 are in the bottom corner');
    expect(r[4].left, greaterThan(r[0].right), reason: 'seat 5 in the right column');
    same(r[4].top, r[0].top, 'seat 5 level with seat 1');
    if (seats.length > 6) same(r[6].top, r[2].top, 'seat 7 level with seat 3');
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

/// The dots of the header's dot row, in seat order (keys mapHomeLockDot-0, -1, ...).
Finder _lockDots() => find.descendant(
  of: key(mapHomeHeaderLine),
  matching: find.byWidgetPredicate((w) {
    final k = w.key;
    return k is ValueKey<String> && k.value.startsWith('mapHomeLockDot-');
  }),
);

/// The check dots (a locked-in seat) in the header's dot row.
Finder _checkDots() => find.descendant(
  of: key(mapHomeHeaderLine),
  matching: find.byWidgetPredicate((w) => w is CityStatusIcon && w.kind == CityStatusIconKind.check),
);

void main() {
  // The dots meet the icon floor (2.5 percent of the screen's height on a TV) and none overlaps its neighbor.
  for (final device in [const Size(1280, 800), tvDevice]) {
    systestWidgets('M4c: the stop\'s lock dots at 8 players on ${device.width.toInt()}x${device.height.toInt()}', (
      tester,
    ) async {
      final rig = await openTv(tester, 8, device: device);
      await playUpToStop(tester, rig, 1);
      final round = rig.container.read(cityStopProvider)!.controller.round!;
      for (final id in rig.seats.take(3)) {
        await rig.pickCard(id, 1, stopSaveId);
      }
      await rig.t.until(() => round.lockedIds.length == 3);
      await tester.pump(const Duration(milliseconds: 300));

      final dots = _lockDots();
      expect(dots, findsNWidgets(8), reason: 'one dot per seat');
      expect(_checkDots(), findsNWidgets(3), reason: 'a check for each seat locked in');
      expect(find.textContaining('locked in'), findsNothing);
      final handle = tester.ensureSemantics();
      expect(find.bySemanticsLabel('3 of 8 locked in'), findsOneWidget);
      handle.dispose();
      final rects = [for (var i = 0; i < 8; i++) tester.getRect(dots.at(i))];
      for (final r in rects) {
        expect(r.shortestSide, greaterThanOrEqualTo(0.025 * device.height - 0.01), reason: 'icon floor: $r');
      }
      for (var i = 1; i < rects.length; i++) {
        expect(rects[i].left, greaterThanOrEqualTo(rects[i - 1].right), reason: 'dot $i overlaps its neighbor');
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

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
      if (players <= 4) {
        expect(_hasText(key(mapHomeHeaderLine), 'Shop: on your phone'), findsOneWidget);
      } else {
        // Dots, not words: one per seat, none checked yet; the count stays in the semantics label.
        expect(find.textContaining('locked in'), findsNothing, reason: 'the count is not drawn as words');
        expect(_lockDots(), findsNWidgets(players));
        expect(_checkDots(), findsNothing);
        final handle = tester.ensureSemantics();
        expect(find.bySemanticsLabel('0 of $players locked in'), findsOneWidget);
        handle.dispose();
      }
      // The legend card (built road, not built yet) is at the lower left at four players only (T1a).
      expect(
        key('cityHudLegend'),
        players <= 4 ? findsOneWidget : findsNothing,
        reason: 'the legend at 4 players only',
      );
      _expectLinesBySeat(tester, rig.seats);
      expectNoTileUnder(tester, {
        'a line': anyMapHomeLine,
        'the header line': key(mapHomeHeaderLine),
        'the chip': key('nightScoreChip'),
        'the legend': key('cityHudLegend'),
      });
      expect(tester.takeException(), isNull);

      await rig.finishStop(1, picks: everyoneSaves(rig));
      expect(key('cityHudLegend'), findsNothing, reason: 'the legend is for the picks only');
      expect(key(nightMapHome), findsOneWidget, reason: 'the map stays home between games');
      expect(_hasText(key(mapHomeHeaderLine), 'Closest to the Plaza leads'), findsOneWidget);
      expect(anyMapHomeLine, findsNWidgets(players), reason: 'the lines stay between games');
      expectNoTileUnder(tester, {'a line': anyMapHomeLine, 'the header line': key(mapHomeHeaderLine)});
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  // The lines carry each player's Bolts, so the map draws no Bolts strip of its own: at 8 players the lower corner lines stood
  // on it (picture T1ba has none).
  for (final players in [4, 8]) {
    systestWidgets(
      'MH5: the map under the lines has no Bolts strip, at the stop, the reveal and between games, $players players',
      (tester) async {
        final rig = await _openAtOvertakeReveal(tester, players);
        expect(tester.widget<CityMapView>(find.byType(CityMapView)).snapshot.bolts, isNull, reason: 'at the reveal');
        expect(tester.widget<CityMapView>(find.byType(CityMapView)).snapshot.tokens, hasLength(players));
        rig.scheduler.fires.last();
        await rig.t.until(() => rig.container.read(cityStopProvider) == null);
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.widget<CityMapView>(find.byType(CityMapView)).snapshot.bolts, isNull, reason: 'between games');
        await playGame(rig, 3);
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.widget<CityMapView>(find.byType(CityMapView)).snapshot.bolts, isNull, reason: 'at the next stop');
        for (final line in anyMapHomeLine.evaluate()) {
          final text = find.descendant(of: find.byElementPredicate((e) => e == line), matching: find.byType(Text));
          expect(text, findsWidgets, reason: 'a line still tells the Bolts');
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  systestWidgets('MH5: a line stays in its seat\'s room when its rank changes, and only the number changes', (
    tester,
  ) async {
    final rig = await openTv(tester, 4);
    await playUpToStop(tester, rig, 1);
    final seats = rig.seats;
    final rects = {for (final id in seats) id: tester.getRect(key('mapHomeLine-$id'))};
    final ranks = {for (final id in seats) id: tester.widget<Text>(key('mapHomeRank-$id')).data};
    // Seats 1 and 2 build (the winners can pay), so seats 3 and 4 fall from the tie at the front to third.
    await rig.finishStop(1, picks: {...everyoneSaves(rig), seats[0]: stopBuildId, seats[1]: stopBuildId});
    for (final id in seats) {
      expect(tester.getRect(key('mapHomeLine-$id')), rects[id], reason: '$id: the line did not move');
    }
    final after = {for (final id in seats) id: tester.widget<Text>(key('mapHomeRank-$id')).data};
    expect(after, isNot(ranks), reason: 'the rank numbers changed');
    final standing = {for (final s in cityStandings(citySnapshot(rig.night))) s.playerId: '${s.rank}'};
    expect(after, standing, reason: 'and they are the standing now');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  systestWidgets('MH5: the gate banner, while the gate is picked and once it is placed, is clear of road and lines', (
    tester,
  ) async {
    final rig = await openTv(tester, 4);
    final seats = rig.seats;
    for (var game = 1; game <= 2; game++) {
      await playGame(rig, game);
      await rig.finishStop(game, picks: everyoneSaves(rig));
    }
    await rig.play(rig.solo({for (final (i, id) in seats.indexed) id: seats.length - i}));
    await tester.pump();
    expect(key('gateBanner'), findsOneWidget, reason: 'who picks the gate');
    final screen = tester.getRect(find.byType(CityMapView));
    void expectClear(String when) {
      final banner = tester.getRect(key('gateBanner'));
      expect(screen.contains(banner.topLeft) && screen.contains(banner.bottomRight), isTrue, reason: '$when: inside');
      expectNoTileUnder(tester, {'the gate banner ($when)': key('gateBanner')});
      for (final line in anyMapHomeLine.evaluate()) {
        final lineRect = tester.getRect(find.byElementPredicate((e) => e == line));
        expect(banner.overlaps(lineRect), isFalse, reason: '$when: the banner meets a line');
      }
      expect(banner.overlaps(tester.getRect(key('nightScoreChip'))), isFalse, reason: '$when: the chip');
    }

    expectClear('pick');
    await rig.gatePick(seats.first, gateRivals(rig.night, seats.first).first);
    await tester.pump();
    expect(key('gateBanner'), findsOneWidget, reason: 'where the gate went');
    expectClear('placed');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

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

      // The lines re-rank at once: the rank number on each line is the standing now, and seat 1 leads. A line never moves
      // for it (it stands in its seat's room, pictures T1a and T2), so the numbers are read, not the order on screen.
      final standing = {for (final s in cityStandings(citySnapshot(rig.night))) s.playerId: s.rank};
      expect(standing[rig.seats.first], 1, reason: 'two tiles built: first in line');
      for (final id in rig.seats) {
        expect(tester.widget<Text>(key('mapHomeRank-$id')).data, '${standing[id]}', reason: '$id re-ranked at once');
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  // The callout is set in the stage's units like the lines: it was drawn at the frame's button size, twice the lines' text
  // on the TV, and with two long names it ran off the left edge of the screen over the lines.
  systestWidgets('MH9: the overtake callout is no bigger than the lines\' text and stands inside the screen', (
    tester,
  ) async {
    final rig = await _openAtOvertakeReveal(tester, 4);
    final callout = tester.getRect(key('stopOvertake'));
    final screen = tester.getRect(key(nightMapHome));
    expect(callout.left, greaterThanOrEqualTo(screen.left), reason: 'not off the left edge: $callout');
    expect(callout.right, lessThanOrEqualTo(screen.right), reason: 'not off the right edge: $callout');
    final text = tester.widget<Text>(find.descendant(of: key('stopOvertake'), matching: find.byType(Text)));
    // The line's words are its numbers now (the name is a face); the Bolts count has the line's own text size.
    final lineName = tester.widget<Text>(key('mapHomeBolts-${rig.seats.first}'));
    expect(
      text.style!.fontSize!,
      lessThanOrEqualTo(lineName.style!.fontSize!),
      reason: 'no bigger than a line\'s name',
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  systestWidgets('MH9: when the stop is over the map is the static map again, with the new tiles built', (
    tester,
  ) async {
    final rig = await _openAtOvertakeReveal(tester, 4);
    expect(key(mapHomeTileOutline), findsOneWidget, reason: 'the reveal is playing');
    rig.scheduler.fires.last();
    await rig.t.until(() => rig.container.read(cityStopProvider) == null);
    await tester.pump(const Duration(milliseconds: 300));

    expect(key(mapHomeTileOutline), findsNothing, reason: 'the reveal is gone');
    final snapshot = tester.widget<CityMapView>(find.byType(CityMapView)).snapshot;
    final road = rig.night.tokenOf(rig.seats.first)!.roadId;
    expect(snapshot.tilesBuilt[road], 2, reason: 'the static map shows the board after the stop');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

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
    expectNoTileUnder(tester, {'the gate line': key(mapHomeGateLine)});
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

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
    // Where the night picks the game the beat stays until the round starts; with the host as picker it lifts after the how-to
    // card's wait (maphome_beat_test plays that night through).
    final rig = await openTv(tester, 4, picker: NightPicker.shuffle);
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
    });
  }
}
