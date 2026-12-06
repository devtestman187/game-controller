import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart' show RoundResult;
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/city_night_save.dart';
import 'package:party_host/src/city/night_adapter.dart';
import 'package:party_host/src/city/rules.dart' as rules;
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_settings.dart';

import '../support/night_harness.dart';
import 'late_join_support.dart';
import 'systest_support.dart';

/// latejoin system cases LJ6-LJ13 (docs/test/system-test-plan.md); LJ1-LJ5 are in late_join_test.dart. LJ6, LJ7 and
/// LJ11 are guards that hold today and must keep holding once the entry hook exists.
void main() {
  systestWidgets('LJ6: a ninth phone watches, with no error and no token', (tester) async {
    final rig = await openLateNight(tester, phones: 8);
    await rig.play(rig.solo(placed(rig.seats)));
    await rig.finishStop(1);
    await expectHowTo(rig, 2);

    await joinLate(rig, lateId);
    await rig.t.elapse(const Duration(seconds: 2));
    expect(rig.night.playerIds, hasLength(8), reason: 'all 8 roads are owned');
    expect(rig.night.tokenOf(lateId), isNull, reason: 'the ninth phone has no token');
    expect(tester.takeException(), isNull);
    await rig.play(rig.solo(placed(rig.seats)));
    expect(rig.night.gamesPlayed, 2, reason: 'the night goes on without it');
  });

  systestWidgets('LJ7: a roster phone that drops past the grace and comes back keeps its own token', (tester) async {
    final rig = await openLateNight(tester);
    await rig.play(rig.solo(placed(rig.seats)));
    await rig.finishStop(1);
    await expectHowTo(rig, 2);
    final [_, p2, _] = rig.seats;
    final phone = rig.t.phones.firstWhere((p) => p.id == p2);
    final ids = List.of(rig.night.playerIds);
    final token = rig.night.tokenOf(p2)!;

    phone.client.disconnect();
    await rig.t.elapse(const Duration(seconds: 35), step: const Duration(seconds: 5));
    expect(rig.t.host.players.any((p) => p.id == p2), isFalse, reason: 'past the 30 s grace the host dropped it');
    await rig.t.rejoin(phone);
    await rig.t.elapse(const Duration(seconds: 1));

    expect(rig.night.playerIds, ids, reason: 'no second token for the same phone');
    expect(rig.night.tokenOf(p2)?.roadId, token.roadId, reason: 'it keeps its own road');
    final before = rig.night.bolts(p2);
    await rig.play(rig.solo(placed([p2, ...ids.where((id) => id != p2)])));
    expect(rig.night.bolts(p2) - before, rig.placeBolts(1, 2), reason: 'it is paid on its own token');
  });

  systestWidgets('LJ8: a phone that joins after the last game\'s how-to card watches and is not ranked', (
    tester,
  ) async {
    final rig = await openAtLastCard(tester);
    final seats = List.of(rig.seats);
    flowOf(rig).startNow();
    await joinLate(rig, lateId);
    expect(rig.night.playerIds, isNot(contains(lateId)), reason: 'game 5 is on');

    await rig.play(rig.solo(placed(seats)));
    expect(rig.night.gamesPlayed, 5);
    expect(rig.night.playerIds, isNot(contains(lateId)), reason: 'the last stop admits nobody');
    await rig.finishStop(5);
    expect(rig.night.tokenOf(lateId), isNull, reason: 'it never got a token');
    expect([for (final place in rig.night.finalRanking()) place.playerId], isNot(contains(lateId)));
    expect(tester.takeException(), isNull);
  });

  systestWidgets('LJ9: a save and a restore after a join keep the joiner, its tile, Bolts and road', (tester) async {
    final rig = await openLateNight(tester);
    await rig.play(rig.solo(placed(rig.seats)));
    await rig.finishStop(1);
    await joinLate(rig, lateId);
    await expectHowTo(rig, 2);
    final night = rig.night;
    expect(night.playerIds, contains(lateId), reason: 'game 2\'s how-to card let it in');

    final restored = CityNightSave(rig.container.read(prefsProvider)).load(decider: NightChampionDecider());

    expect(restored, isNotNull, reason: 'the night was saved');
    expect(restored!.playerIds, night.playerIds, reason: 'the joiner is still in');
    final (was, now) = (night.tokenOf(lateId)!, restored.tokenOf(lateId)!);
    expect((now.roadId, now.tilePosition), (was.roadId, was.tilePosition), reason: 'same road and tile');
    expect(restored.bolts(lateId), night.bolts(lateId), reason: 'same Bolts');
    expect(restored.tilesBuilt(lateId), night.tilesBuilt(lateId), reason: 'same tiles built');
    expect(restored.rules.tileCost, night.rules.tileCost, reason: 'same tile price');
  });

  systestWidgets('LJ10: the TV map draws the joiner\'s road lit and its token after entry', (tester) async {
    final rig = await openLateNight(tester, phones: 4, mount: true);
    try {
      final seats = List.of(rig.seats);
      flowOf(rig).startNow();
      await joinLate(rig, lateId);
      await rig.play(rig.solo(placed(seats)));
      await tester.pump();

      final night = rig.night;
      final scene = tester
          .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
          .map((paint) => paint.painter)
          .whereType<CityOverlayPainter>()
          .first
          .scene;
      // The 5th player's road is the first lane: the corners are taken, and a lane is drawn only with a token on it.
      final road = '${night.rules.corners.first}${night.rules.laneSuffix}';
      expect(scene.roads.where((r) => r.roadId == road && r.isSeated), hasLength(1), reason: 'its road is drawn lit');
      expect(scene.tokens.where((t) => t.playerId == lateId && t.roadId == road), hasLength(1), reason: 'its token');
      expect(night.playerIds, contains(lateId), reason: 'the stop after game 1 let it in');
      expect(night.tokenOf(lateId)?.roadId, road, reason: 'a 5th player gets the first lane');
      // The map home has no Bolts strip; the joiner's Bolts are on its own line (map-home B10).
      expect(find.byKey(const Key('mapHomeBolts-$lateId')), findsOneWidget, reason: 'and its Bolts on its line');
      seatInRig(rig, lateId);
      await rig.finishStop(1);
    } finally {
      // The mounted screen goes before the system test lets go of the providers it reads.
      await tester.pumpWidget(const SizedBox());
    }
  });

  systestWidgets('LJ11: on a Quick night a late phone is handled as today (a row on the night, no City night)', (
    tester,
  ) async {
    final t = await openSystest(tester, picker: NightPicker.host, webSocket: true);
    t.container
        .read(nightSettingsProvider.notifier)
        .update(const NightSettings(picker: NightPicker.host, length: NightLength.five));
    await t.addPhone('phone-1');
    await t.addPhone('phone-2');
    t.container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
    expect(t.container.read(cityNightProvider), isNull, reason: 'a Quick night has no City night');

    await t.addPhone(lateId);
    await t.elapse(const Duration(seconds: 2));
    t.recordRound({lateId: 3, 'phone-1': 2, 'phone-2': 1});

    expect(t.container.read(cityNightProvider), isNull, reason: 'still no City night');
    final night = t.container.read(partyNightProvider)!;
    expect(night.round, 1, reason: 'the round is in the night');
    expect(night.totals.keys, contains(lateId), reason: 'the late phone is a row of the night, as today');
    expect(tester.takeException(), isNull);
  });

  systestWidgets('LJ12: a joiner with no seat in its first game is paid like a roster player with no seat', (
    tester,
  ) async {
    final rig = await openLateNight(tester);
    final [p1, p2, p3] = rig.seats;
    await rig.play(rig.solo(placed(rig.seats)));
    await rig.finishStop(1);
    await joinLate(rig, lateId);
    await expectHowTo(rig, 2);
    final night = rig.night;
    expect(night.playerIds, contains(lateId), reason: 'game 2\'s how-to card let it in');
    final before = {
      for (final id in [p1, p2, p3, lateId]) id: night.bolts(id),
    };

    // A team round: p1 and p2 are seated and win; p3 and the joiner take no seat.
    await rig.play(RoundResult(game: 'puzzle', winners: {p1, p2}, points: {p1: 1, p2: 1}, isTeam: true));

    expect(night.bolts(lateId) - before[lateId]!, rules.teamLoserBolts, reason: 'the joiner is paid as a loser');
    expect(night.bolts(p3) - before[p3]!, rules.teamLoserBolts, reason: 'the unseated roster player is');
    expect(night.bolts(p1) - before[p1]!, rules.teamWinnerBolts, reason: 'the winners are paid as winners');
    expect(night.bolts(p2) - before[p2]!, rules.teamWinnerBolts);
  });

  systestWidgets('LJ13: a phone that joins while the last game\'s how-to card shows enters before seats open', (
    tester,
  ) async {
    final rig = await openAtLastCard(tester);
    final seats = List.of(rig.seats);

    await joinLate(rig, lateId);

    final night = rig.night;
    expect(night.playerIds, contains(lateId), reason: 'in before game 5\'s seats open');
    final before = night.bolts(lateId);
    await rig.play(rig.solo(placed([lateId, ...seats])));
    expect(night.bolts(lateId) - before, rig.placeBolts(1, 5), reason: 'it plays and is paid double for game 5');
    expect([for (final place in night.finalRanking()) place.playerId], contains(lateId), reason: 'and is ranked');
  });
}
