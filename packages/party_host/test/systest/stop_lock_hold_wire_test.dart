import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stop_controller.dart' show lockInHold;
import 'package:party_host/src/night/city_stop_provider.dart';

import 'city_rig.dart';
import 'systest_support.dart';

/// Slack past the hold, in s, for the settle steps of the harness to run its timers.
const _slackS = 1;

/// Opens a night with a local player and two phones and plays game 1, so the stop is open.
Future<CityRig> _openAtStop(WidgetTester tester) async {
  final rig = await CityRig.open(tester);
  final [local, p1, p2] = rig.seats;
  await rig.play(rig.solo({p1: 3, p2: 2, local: 1}));
  rig.pay({p1: rig.placeBolts(1, 1), p2: rig.placeBolts(2, 1), local: rig.placeBolts(3, 1)});
  return rig;
}

bool _isOpen(CityRig rig) => rig.container.read(cityStopProvider)?.controller.isRunning ?? false;

/// Every seat locks Save over the real paths: the local player on the panel, the phones by the wire.
Future<void> _lockAll(CityRig rig) async {
  for (final id in rig.seats) {
    await rig.pickCard(id, 1, stopSaveId);
  }
  final round = rig.container.read(cityStopProvider)!.controller.round!;
  await rig.t.until(() => round.lockedIds.length == rig.seats.length);
}

void main() {
  systestWidgets('every seat locked over the wire: the stop closes by itself after the hold, not at 30 s', (
    tester,
  ) async {
    final rig = await _openAtStop(tester);
    await _lockAll(rig);
    expect(_isOpen(rig), isTrue, reason: 'the hold has just begun');

    await rig.t.until(() => rig.container.read(cityStopProvider)?.reveal != null);
    expect(rig.container.read(cityStopProvider)!.reveal, hasLength(rig.seats.length));
    expect(tester.takeException(), isNull);
  });

  systestWidgets('a locked phone that drops inside the hold stays locked and the hold still closes the stop', (
    tester,
  ) async {
    final rig = await _openAtStop(tester);
    final [_, p1, _] = rig.seats;
    await _lockAll(rig);
    final phone = rig.t.phones.firstWhere((p) => p.id == p1);

    phone.client.disconnect();
    await rig.t.until(() => rig.t.host.players.any((p) => p.id == p1 && p.away));
    final round = rig.container.read(cityStopProvider)!.controller.round!;
    expect(round.lockedIds, contains(p1), reason: 'the drop does not unlock the seat');

    await rig.t.until(() => rig.container.read(cityStopProvider)?.reveal != null);
    expect(tester.takeException(), isNull);
  });

  systestWidgets('control: the same locked seats with no unlock close by themselves after lockInHold', (tester) async {
    final rig = await _openAtStop(tester);
    await _lockAll(rig);

    await rig.t.elapse(lockInHold + const Duration(seconds: _slackS));
    expect(_isOpen(rig), isFalse, reason: 'the hold closes the stop; without the hold it runs on to 30 s');
  });

  systestWidgets('a returning player who taps unlock inside the hold cancels it', (tester) async {
    final rig = await _openAtStop(tester);
    final [_, p1, _] = rig.seats;
    await _lockAll(rig);
    final phone = rig.t.phones.firstWhere((p) => p.id == p1);
    final before = phone.offers.length;

    phone.client.disconnect();
    await rig.t.until(() => rig.t.host.players.any((p) => p.id == p1 && p.away));
    await rig.t.rejoin(phone);
    await rig.t.until(() => phone.offers.length > before);
    phone.vote(phone.offers.last.cards.indexWhere((c) => c.id == stopSaveId), locked: false);
    await rig.t.until(() => !rig.container.read(cityStopProvider)!.controller.lockedIds.contains(p1));

    await rig.t.elapse(lockInHold + const Duration(seconds: _slackS));
    expect(_isOpen(rig), isTrue, reason: 'the unlock cancelled the hold, the stop runs on to its deadline');
    final round = rig.container.read(cityStopProvider)!.controller.round!;
    round.close();
    await rig.t.until(() => rig.container.read(cityStopProvider)?.reveal != null);
    expect(tester.takeException(), isNull);
  });
}
