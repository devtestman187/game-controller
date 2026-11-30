import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_final.dart';
import 'package:party_host/src/night/night_flow_provider.dart';

import '../support/night_harness.dart';
import 'city_rig.dart';
import 'systest_support.dart';

/// The games of a City Rush night of five, and the game that is the last one (pays double).
const _nightGames = 5;

/// The game of the night that is the gate game (CityRules.gateGame).
const _gateGame = 3;

/// Plays games 1 to 4 of a night with all-solo rounds and their stops, the gate game's winner [gateWinner] gating
/// [gateRival] by wire when it is a phone.
Future<void> _playFirstFour(CityRig rig, String gateWinner, String gateRival) async {
  final [l, a, b] = rig.seats;
  await rig.play(rig.solo({l: 3, a: 2, b: 1}));
  rig.pay({l: rig.placeBolts(1, 1), a: rig.placeBolts(2, 1), b: rig.placeBolts(3, 1)});
  await rig.finishStop(1);
  await rig.play(rig.solo({a: 3, b: 2, l: 1}));
  rig.pay({a: rig.placeBolts(1, 2), b: rig.placeBolts(2, 2), l: rig.placeBolts(3, 2)});
  await rig.finishStop(2);
  await rig.play(rig.solo({gateWinner: 3, gateRival: 2, l: 1}));
  rig.pay({gateWinner: rig.placeBolts(1, _gateGame), gateRival: rig.placeBolts(2, _gateGame), l: rig.placeBolts(3, 3)});
  await rig.gatePick(gateWinner, gateRival);
  await rig.finishStop(_gateGame);
  await rig.play(rig.solo({b: 3, l: 2, a: 1}));
  rig.pay({b: rig.placeBolts(1, 4), l: rig.placeBolts(2, 4), a: rig.placeBolts(3, 4)});
  await rig.finishStop(4);
}

/// Plays game 5, the last, without its stop: the first phone wins, the second is next, the local player is third.
Future<void> _playLast(CityRig rig) async {
  final [l, a, b] = rig.seats;
  await rig.play(rig.solo({a: 3, b: 2, l: 1}));
  rig.pay({a: rig.placeBolts(1, _nightGames), b: rig.placeBolts(2, _nightGames), l: rig.placeBolts(3, _nightGames)});
}

void main() {
  systestWidgets('the last game pays double and its stop ends the night with the crown on the City Rush champions', (
    tester,
  ) async {
    final rig = await CityRig.open(tester, mount: true);
    final [_, a, b] = rig.seats;
    expect(
      rig.placeBolts(1, _nightGames),
      CityRules.standard.placementBolts.first * CityRules.standard.lastGameMultiplier,
      reason: 'the last game pays the place Bolts times the multiplier',
    );
    expect(rig.placeBolts(1, _nightGames), greaterThan(rig.placeBolts(1, 1)), reason: 'double pay beats a first game');

    await _playFirstFour(rig, a, b);
    final night = rig.night;
    expect(night.gamesPlayed, _nightGames - 1);
    final beforeLast = {for (final id in rig.seats) id: night.bolts(id)};

    await _playLast(rig);
    expect(night.gamesPlayed, _nightGames);
    for (final id in rig.seats) {
      expect(night.bolts(id) - beforeLast[id]!, rig.expected[id]! - beforeLast[id]!, reason: 'game 5 pays $id once');
    }
    expect(rig.container.read(nightFinalProvider), isFalse, reason: 'the last stop has not run: no final yet');
    await tester.pump();
    for (final id in rig.seats) {
      expect(find.byKey(Key('nightCrown-$id')), findsNothing, reason: 'no crown of $id before the last stop');
    }

    await rig.finishStop(_nightGames);
    await tester.pump();
    expect(rig.container.read(partyNightProvider)!.isOver, isTrue);
    expect(night.stopCommitted(_nightGames), isTrue);
    expect(rig.container.read(nightFinalProvider), isTrue, reason: 'the committed last stop makes the scores final');
    final champions = night.champions();
    expect(champions, isNotEmpty);
    expect(finalChampions(rig.container.read(partyNightProvider)!, night, const []), champions);
    for (final id in rig.seats) {
      expect(
        find.byKey(Key('nightCrown-$id')),
        champions.contains(id) ? findsOneWidget : findsNothing,
        reason: 'the crown of $id follows the City Rush champions $champions',
      );
      expect(night.bolts(id), rig.expected[id], reason: 'the Bolts of $id after the night, by hand');
    }
    expect(rig.container.read(cityStopProvider), isNull, reason: 'no stop runs after the night');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  systestWidgets('a host restart after the last stop keeps the crown, runs no stop and pays nothing twice', (
    tester,
  ) async {
    final dir = await tester.runAsync(() => Directory.systemTemp.createTemp('thumb_night_end_'));
    if (dir == null) fail('no temp directory');
    addTearDown(() => dir.deleteSync(recursive: true));
    final first = await CityRig.open(tester, prefs: DiskPrefs(dir));
    final [_, a, b] = first.seats;
    await _playFirstFour(first, a, b);
    await _playLast(first);
    await first.finishStop(_nightGames);
    final bolts = {for (final id in first.seats) id: first.night.bolts(id)};
    final champions = first.night.champions();
    final built = {for (final id in first.seats) id: first.night.tilesBuilt(id)};
    expect(bolts, first.expected, reason: 'the pre-restart Bolts match the hand count');

    await first.t.close();
    final second = await CityRig.open(tester, prefs: DiskPrefs(dir), isNewNight: false, mount: true);
    final night = second.night;
    expect(night.gamesPlayed, _nightGames, reason: 'the finished night loads from the save');
    expect(night.stopCommitted(_nightGames), isTrue, reason: 'the last stop stays committed');
    expect({for (final id in second.seats) id: night.bolts(id)}, bolts, reason: 'no lost or double pay');
    expect({for (final id in second.seats) id: night.tilesBuilt(id)}, built);
    expect(night.champions(), champions, reason: 'the crown stays with the same champions');
    expect(second.container.read(partyNightProvider)!.isOver, isTrue);
    expect(second.container.read(nightFinalProvider), isTrue);
    await tester.pump();
    for (final id in second.seats) {
      expect(
        find.byKey(Key('nightCrown-$id')),
        champions.contains(id) ? findsOneWidget : findsNothing,
        reason: 'the crown of $id shows again after the restart',
      );
    }

    final asked = second.scheduler.asked.length;
    final flow = second.container.read(nightFlowControllerProvider)!;
    await second.container.read(cityStopProvider.notifier).run(_nightGames, flow);
    expect(second.container.read(cityStopProvider), isNull, reason: 'the committed last stop does not run again');
    expect(second.scheduler.asked.length, asked, reason: 'no reveal was scheduled');
    expect({for (final id in second.seats) id: night.bolts(id)}, bolts, reason: 'the skipped stop pays nothing');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  systestWidgets('after the night is over a new night starts with fresh Bolts and no crown', (tester) async {
    final rig = await CityRig.open(tester, mount: true);
    final [_, a, b] = rig.seats;
    await _playFirstFour(rig, a, b);
    await _playLast(rig);
    await rig.finishStop(_nightGames);
    await tester.pump();
    final old = rig.night;
    expect(old.champions(), isNotEmpty);

    rig.container.read(partyNightProvider.notifier).end();
    expect(rig.container.read(cityNightProvider), isNull, reason: 'ending the night clears the City night');
    await tester.pump();
    rig.container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
    await tester.pump();

    final fresh = rig.night;
    expect(fresh, isNot(same(old)), reason: 'a new City night, not the old one');
    expect(fresh.gamesPlayed, 0);
    expect(rig.container.read(partyNightProvider)!.isOver, isFalse);
    expect(rig.container.read(nightFinalProvider), isFalse, reason: 'the new night is not final');
    for (final id in rig.seats) {
      expect(fresh.bolts(id), 0, reason: 'fresh Bolts for $id');
      expect(find.byKey(Key('nightCrown-$id')), findsNothing, reason: 'no crown of $id in the new night');
    }
    await rig.play(rig.solo({for (final id in rig.seats) id: 1}));
    expect(fresh.gamesPlayed, 1, reason: 'the new night takes rounds');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
