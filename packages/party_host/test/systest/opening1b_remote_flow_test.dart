import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:protocol/protocol.dart';

import '../support/all_looks.dart';
import '../support/night_harness.dart';
import 'city_rig.dart' show CityScheduler;
import 'late_join_support.dart' show placed;
import 'ob_start_card.dart';
import 'opening_support.dart';
import 'systest_support.dart';

/// The Builds the phone buys at the stop.
const _builds = 2;

/// I1 (docs/test/system-test-plan.md, OB section): one remote phone of the new build, a real controller client, goes
/// through a whole first game of a City Rush night on a host, from the start card to the pay of the first stop. The
/// host is the TV (no player of its own) or the host phone (its own player too).
void main() {
  group('opening1b remote flow', () {
    for (final look in HostLook.values) {
      _flowTest(look);
    }
  });
}

void _flowTest(HostLook look) {
  systestWidgets('I1: a real remote phone plays the opening, game 1 and a stop, Build 2 pays, $look', (tester) async {
    final scheduler = CityScheduler();
    final card = await ObStartCard.open(
      tester,
      newPhones: 0,
      realPhones: 2,
      localPlayer: look == HostLook.menu,
      overrides: [
        nightScheduleProvider.overrideWithValue(scheduler.schedule),
        if (look == HostLook.tv) toyTvProvider.overrideWithValue(true),
      ],
    );
    final phone = card.real.first;
    final other = card.real.last;
    final t = card.t;

    await startAndSeeOpening(tester);
    await elapseS(tester, 3);
    await card.settle();
    expect(phone.openings, isNotEmpty, reason: 'the phone was sent the opening');
    expect(phone.openings.first.active, isTrue, reason: 'it is on');
    expect(phone.openings.first.seat, inInclusiveRange(0, OpeningMessage.maxSeat), reason: 'with the phone\'s seat');
    await tapSkip(tester);
    await card.settle();
    expectGameOneOpen(tester);
    expect(phone.openings.last.active, isFalse, reason: 'Skip ended the opening, so game 1 is on');

    final container = card.container;
    final night = container.read(cityNightProvider)!;
    final seats = night.playerIds;
    expect(seats, containsAll([phone.id, other.id]));
    while (night.bolts(phone.id) < _builds * night.rules.tileCost) {
      night.saveBolts(phone.id);
    }
    final flow = container.read(nightFlowControllerProvider)!;
    flow.startNow();
    container.read(partyNightProvider.notifier).recordRound(roundResult(points: placed(seats), winners: {seats.first}));
    flow
      ..roundEnded()
      ..next()
      ..next();
    await t.until(() => container.read(cityStopProvider) != null);
    await t.until(() => phone.offers.isNotEmpty);

    final offer = phone.offers.last;
    expect(offer.shop, isNotNull, reason: 'the choices carry a shop block');
    expect(phone.cities, isNotEmpty, reason: 'the phone was sent the city');
    final cityAt = phone.arrivals.indexOf(phone.cities.last);
    expect(cityAt, lessThan(phone.arrivals.indexOf(offer)), reason: 'the city arrives before the choices');
    final price = night.rules.tileCost;
    final bolts = night.bolts(phone.id);
    final built = night.tilesBuilt(phone.id);
    expect(offer.cards.firstWhere((c) => c.id == stopBuildId).maxCount, greaterThanOrEqualTo(_builds));

    final stopRound = container.read(cityStopProvider)!.controller.round!;
    phone.client.sendChoicePick(ChoicePickMessage(round: offer.round, pick: stopBuildId, count: _builds, locked: true));
    await t.until(() => stopRound.lockedIds.contains(phone.id));
    other.vote(other.offers.last.cards.indexWhere((c) => c.id == stopSaveId));
    for (final id in seats.where((id) => id != phone.id && id != other.id)) {
      stopRound.pick(id, pickId: stopSaveId, locked: true);
    }
    await t.until(() => stopRound.lockedIds.length == seats.length);
    stopRound.close();
    await t.until(() => container.read(cityStopProvider)?.reveal != null);

    expect(night.tilesBuilt(phone.id), built + _builds, reason: 'two tiles were built');
    expect(night.bolts(phone.id), bolts - _builds * price, reason: 'and paid as today');
    expect(tester.takeException(), isNull);
  });
}
