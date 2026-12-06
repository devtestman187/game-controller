import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show NightLength;
import 'package:party_host/src/arena_settings_provider.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow.dart' show NightStage;
import 'package:party_host/src/night/night_pick_provider.dart';
import 'package:party_host/src/night/night_seats.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/variant.dart';
import 'package:puzzle_game/puzzle_game.dart' show Level;

import 'late_join_support.dart';
import 'systest_support.dart';

/// latejoin system cases LJ1-LJ5 (docs/test/system-test-plan.md); LJ6-LJ13 are in late_join_more_test.dart. A phone that
/// connects after the night has started enters at the next break (the next game's how-to card, or the next stop,
/// whichever comes first): it gets the first free road, the slowest tile, the fewest tiles built and the fewest Bolts
/// any present player holds. Written before the entry hook exists, so the entry cases fail on purpose until it does.
void main() {
  systestWidgets('LJ1: a phone that joins during game 2 is not seated in it, enters at its stop and plays game 3', (
    tester,
  ) async {
    final rig = await openLateNight(tester);
    final seats = List.of(rig.seats);
    await rig.play(rig.solo(placed(seats)));
    await rig.finishStop(1);
    await expectHowTo(rig, 2);
    flowOf(rig).startNow();
    final phone = await joinLate(rig, lateId);
    final night = rig.night;
    expect(night.playerIds, isNot(contains(lateId)), reason: 'game 2 is on: the late phone is not seated in it');
    expect(
      phoneMaySeat(cityRush: true, roster: night.playerIds, playerId: lateId),
      isFalse,
      reason: 'it takes no seat in the running game',
    );
    final road = firstFreeRoad(night);
    final tile = slowestTile(night);
    final built = fewestBuilt(night);

    await rig.play(rig.solo(placed(seats.reversed.toList())));
    expect(night.gamesPlayed, 2);
    expect(night.playerIds, contains(lateId), reason: 'the stop after game 2 let the late phone in');
    expect(night.tokenOf(lateId)?.roadId, road, reason: 'it took the first free road');
    expect(night.tokenOf(lateId)?.tilePosition, tile, reason: 'it stands on the slowest tile');
    expect(night.tilesBuilt(lateId), built, reason: 'it has the fewest tiles built');
    expect(rig.container.read(cityStopProvider)!.controller.seatIds, contains(lateId), reason: 'it is in the stop');

    seatInRig(rig, lateId);
    await rig.finishStop(2);
    expect(phone.offers.any((o) => o.round == 2), isTrue, reason: 'it was offered the stop choices');
    await expectHowTo(rig, 3);
    final before = night.bolts(lateId);
    await rig.play(rig.solo(placed([lateId, ...seats])));
    expect(night.bolts(lateId) - before, rig.placeBolts(1, 3), reason: 'it is paid for game 3 as the winner');
    expect(tester.takeException(), isNull);
  });

  systestWidgets('LJ2: a phone that joins during the opening has a token before game 1 is seated and plays it', (
    tester,
  ) async {
    final rig = await openLateNight(tester);
    final seats = List.of(rig.seats);
    final flow = flowOf(rig)..begin();
    expect(flow.flow.stage, NightStage.setup, reason: 'the opening runs before game 1 and its card');
    await joinLate(rig, lateId);
    final night = rig.night;
    expect(night.playerIds, isNot(contains(lateId)), reason: 'nothing admits it during the opening');

    flow.next();
    await expectHowTo(rig, 1);
    expect(night.playerIds, contains(lateId), reason: 'game 1\'s how-to card let it in before seats open');
    expect(night.bolts(lateId), 0, reason: 'everyone holds 0, so it holds 0');
    expect(night.tokenOf(lateId)?.tilePosition, 0);
    await rig.play(rig.solo(placed([lateId, ...seats])));
    expect(night.bolts(lateId), rig.placeBolts(1, 1), reason: 'it played and won game 1');
    expect(tester.takeException(), isNull);
  });

  systestWidgets('LJ3: a phone that joins during a stop is not in it, enters at the next how-to card and plays', (
    tester,
  ) async {
    final rig = await openLateNight(tester);
    final seats = List.of(rig.seats);
    await rig.play(rig.solo(placed(seats)));
    final phone = await joinLate(rig, lateId);
    final night = rig.night;
    expect(night.playerIds, isNot(contains(lateId)), reason: 'the stop that runs is not joined');
    expect(rig.container.read(cityStopProvider)!.controller.seatIds, isNot(contains(lateId)));

    await rig.finishStop(1);
    expect(phone.offers, isEmpty, reason: 'it was offered nothing of that stop');
    await expectHowTo(rig, 2);
    expect(night.playerIds, contains(lateId), reason: 'game 2\'s how-to card let it in');
    final before = night.bolts(lateId);
    await rig.play(rig.solo(placed([lateId, ...seats])));
    expect(night.bolts(lateId) - before, rig.placeBolts(1, 2), reason: 'it played game 2');
    expect(tester.takeException(), isNull);
  });

  systestWidgets('LJ4: the joiner holds the fewest Bolts any present player has (9, 4, 7 gives 4)', (tester) async {
    final rig = await openLateNight(tester);
    final [a, b, c] = rig.seats;
    await rig.play(rig.solo(placed(rig.seats)));
    await rig.finishStop(1);
    final night = rig.night;
    setBolts(night, a, 9);
    setBolts(night, b, 4);
    setBolts(night, c, 7);

    await joinLate(rig, lateId);
    await expectHowTo(rig, 2);
    expect(night.playerIds, contains(lateId), reason: 'game 2\'s how-to card let it in');
    expect(night.bolts(lateId), 4, reason: 'the fewest of 9, 4 and 7');
    expect([night.bolts(a), night.bolts(b), night.bolts(c)], [9, 4, 7], reason: 'the others keep their own');
  });

  systestWidgets('LJ5: the tile price stays the start-night price at 5 players and the next Shape Race follows 5+', (
    tester,
  ) async {
    final rig = await openLateNight(tester, phones: 4);
    rig.container
        .read(nightSettingsProvider.notifier)
        .update(
          const NightSettings(
            length: NightLength.five,
            cityRush: true,
            picker: NightPicker.shuffle,
            difficultyMax: Level.easy,
          ),
        );
    await tester.runAsync(() => rig.container.read(arenaMapLibraryProvider.future));
    await rig.play(rig.solo(placed(rig.seats)));
    await rig.finishStop(1);
    final night = rig.night;
    expect(night.rules.tileCost, CityRules.standard.tileCostSmallNight, reason: '4 players start at the small price');

    await joinLate(rig, lateId);
    await expectHowTo(rig, 2);
    expect(night.playerIds, hasLength(5), reason: 'the night is at 5 players now');
    expect(night.rules.tileCost, CityRules.standard.tileCostSmallNight, reason: 'the start price holds, not 5+\'s');
    final picks = rig.container.read(nightPickProvider.notifier);
    final games = [for (var round = 2; round <= 5; round++) picks.pickFor(round)?.variant.game];
    expect(games, everyElement(VariantGame.bumperRound), reason: 'an Easy-only 5-player night plays Bumper Round');
  });
}
