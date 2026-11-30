import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:protocol/protocol.dart' show ChoicePickMessage;

import 'city_rig.dart';
import 'systest_support.dart';

/// How far past the open round a stale pick names its round.
const _staleRoundGap = 99;

/// Opens a night with a local player and two phones and plays game 1 (phone-1 first, phone-2 second, the local
/// player third), so the stop is open and both phones can afford a Build.
Future<CityRig> _openAtStop(WidgetTester tester) async {
  final rig = await CityRig.open(tester);
  final [local, p1, p2] = rig.seats;
  await rig.play(rig.solo({p1: 3, p2: 2, local: 1}));
  rig.pay({p1: rig.placeBolts(1, 1), p2: rig.placeBolts(2, 1), local: rig.placeBolts(3, 1)});
  return rig;
}

Set<String> _locked(CityRig rig) => rig.container.read(cityStopProvider)!.controller.lockedIds;

void main() {
  systestWidgets('a remote phone locks its stop pick over the wire and the reveal shows build and save', (
    tester,
  ) async {
    final rig = await _openAtStop(tester);
    final [local, p1, p2] = rig.seats;
    expect(_locked(rig), isEmpty, reason: 'nothing is locked when the stop opens');

    await rig.pickCard(p1, 1, stopBuildId);
    await rig.t.until(() => _locked(rig).contains(p1));
    expect(_locked(rig), {p1}, reason: 'phone-1 is locked by its vote, phone-2 and the local player are not');

    await rig.pickCard(p2, 1, stopSaveId);
    await rig.t.until(() => _locked(rig).contains(p2));
    expect(_locked(rig), {p1, p2}, reason: 'phone-2 is locked after its own vote, the panel was not used for it');

    await rig.pickCard(local, 1, stopSaveId);
    final reveals = await rig.finishStop(1, picks: {p1: stopBuildId, p2: stopSaveId, local: stopSaveId});
    final byId = {for (final r in reveals) r.playerId: r};
    expect(byId[p1]!.builds, 1, reason: 'phone-1 built one tile');
    expect(byId[p1]!.saved, isFalse);
    expect(byId[p2]!.builds, 0, reason: 'phone-2 saved');
    expect(byId[p2]!.saved, isTrue);
    expect(byId[local]!.saved, isTrue);
    for (final r in reveals) {
      expect(r.byDefault, isFalse, reason: 'every seat picked, the host picked for no one');
    }
    for (final id in rig.seats) {
      expect(rig.night.bolts(id), rig.expected[id], reason: 'the Bolts of $id equal the hand count');
    }
    expect(rig.night.tilesBuilt(p1), 1);
    expect(tester.takeException(), isNull);
  });

  systestWidgets('a pick naming a stale round is ignored by the host', (tester) async {
    final rig = await _openAtStop(tester);
    final [_, p1, _] = rig.seats;
    final phone = rig.t.phones.firstWhere((p) => p.id == p1);
    await rig.t.until(() => phone.offers.isNotEmpty);
    final offer = phone.offers.last;

    phone.client.sendChoicePick(ChoicePickMessage(round: offer.round + _staleRoundGap, pick: stopSaveId, locked: true));
    await rig.t.elapse(const Duration(seconds: 1));
    expect(_locked(rig), isEmpty, reason: 'a pick of another round locks no one');

    await rig.pickCard(p1, 1, stopBuildId);
    await rig.t.until(() => _locked(rig).contains(p1));
    expect(_locked(rig), {p1}, reason: 'the right round still counts');
    await rig.finishStop(1);
    expect(tester.takeException(), isNull);
  });

  systestWidgets('a stale pick leaves the offered round pick as it was, unlocked, and a silent phone unpicked', (
    tester,
  ) async {
    final rig = await _openAtStop(tester);
    final [_, p1, p2] = rig.seats;
    final phone = rig.t.phones.firstWhere((p) => p.id == p1);
    final other = rig.t.phones.firstWhere((p) => p.id == p2);
    await rig.t.until(() => phone.offers.isNotEmpty && other.offers.isNotEmpty);
    final round = phone.offers.last.round;
    phone.vote(phone.offers.last.cards.indexWhere((c) => c.id == stopBuildId), locked: false);
    await rig.t.elapse(const Duration(seconds: 1));
    expect(_locked(rig), isEmpty, reason: 'an unlocked pick locks no one');

    phone.client.sendChoicePick(ChoicePickMessage(round: round + _staleRoundGap, pick: stopSaveId, locked: true));
    other.client.sendChoicePick(ChoicePickMessage(round: round + _staleRoundGap, pick: stopBuildId, locked: true));
    await rig.t.elapse(const Duration(seconds: 1));
    expect(_locked(rig), isEmpty, reason: 'a stale pick locks no one, the phone with a pick or without one');

    final outcomes = rig.container.read(cityStopProvider)!.controller.round!.close();
    await rig.t.until(() => rig.container.read(cityStopProvider)?.reveal != null);
    expect(outcomes[p1]!.cardId, stopBuildId, reason: 'the unlocked pick made before the stale one stays');
    expect(outcomes[p1]!.byDefault, isFalse, reason: 'phone-1 picked, the host did not pick for it');
    expect(outcomes[p2]!.byDefault, isTrue, reason: 'phone-2 made no pick for the round, the host picked for it');
    expect(tester.takeException(), isNull);
  });

  systestWidgets('an unlocked pick then a locked one counts once', (tester) async {
    final rig = await _openAtStop(tester);
    final [_, p1, _] = rig.seats;
    final phone = rig.t.phones.firstWhere((p) => p.id == p1);
    await rig.t.until(() => phone.offers.isNotEmpty);
    final index = phone.offers.last.cards.indexWhere((c) => c.id == stopBuildId);

    phone.vote(index, locked: false);
    await rig.t.elapse(const Duration(seconds: 1));
    expect(_locked(rig), isEmpty, reason: 'an unlocked pick is a lean, not a lock');

    phone.vote(index);
    await rig.t.until(() => _locked(rig).contains(p1));
    expect(_locked(rig), {p1}, reason: 'the locked pick locks the phone once');

    final reveals = await rig.finishStop(1, picks: {p1: stopBuildId});
    expect(reveals.where((r) => r.playerId == p1), hasLength(1), reason: 'one reveal for the phone');
    expect(rig.night.tilesBuilt(p1), 1, reason: 'one Build, paid once');
    for (final id in rig.seats) {
      expect(rig.night.bolts(id), rig.expected[id], reason: 'the Bolts of $id equal the hand count');
    }
    expect(tester.takeException(), isNull);
  });
}
