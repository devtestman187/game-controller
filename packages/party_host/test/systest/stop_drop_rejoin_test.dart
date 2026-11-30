import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stop_controller.dart' show stopDuration;
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:protocol/protocol.dart' show ChoicesMessage;

import 'city_rig.dart';
import 'systest_support.dart';

/// How long a phone is away in the "back in time" tests: well inside the stop's own 30 s grace, in s.
const _shortAwayS = 3;

/// How long a phone is away and still inside the stop: short of the stop's grace, which is the stop's own length
/// (30 s), so the phone holds its seat and is not defaulted, in s.
final _heldAwayS = stopDuration.inSeconds - 10;

/// How long a phone is away when the whole stop ends meanwhile: the stop's length plus a margin, in s (it is also past
/// the host's 30 s away grace).
final _pastStopS = stopDuration.inSeconds + 2;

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

SystestPhone _phoneOf(CityRig rig, String id) => rig.t.phones.firstWhere((p) => p.id == id);

/// Drops [phone], waits until the host lists it away and lets [awayS] seconds of the clock pass.
Future<void> _dropFor(CityRig rig, SystestPhone phone, int awayS) async {
  phone.client.disconnect();
  await rig.t.until(() => rig.t.host.players.any((p) => p.id == phone.id && p.away));
  await rig.t.elapse(Duration(seconds: awayS));
}

/// Rejoins [phone] and returns the offer it is sent after coming back.
Future<ChoicesMessage> _rejoin(CityRig rig, SystestPhone phone) async {
  final before = phone.offers.length;
  await rig.t.rejoin(phone);
  await rig.t.until(() => phone.offers.length > before);
  return phone.offers.last;
}

/// Closes the stop round by hand (a phone that dropped cannot be driven by [CityRig.finishStop]) and keeps the rig's
/// hand-kept Bolts in step with the reveals.
Future<List<StopReveal>> _closeStop(CityRig rig) async {
  final round = rig.container.read(cityStopProvider)!.controller.round!;
  round.close();
  await rig.t.until(() => rig.container.read(cityStopProvider)?.reveal != null);
  final reveals = rig.container.read(cityStopProvider)!.reveal!;
  final cost = rig.night.rules.tileCost;
  for (final r in reveals) {
    rig.pay({r.playerId: r.saved ? rig.night.rules.saveBonus : -(r.openedGate ? cost : r.builds * cost)});
  }
  return reveals;
}

void main() {
  systestWidgets('a phone that locked Build and drops for 3 s keeps its pick, is offered the round again and builds', (
    tester,
  ) async {
    final rig = await _openAtStop(tester);
    final [_, p1, _] = rig.seats;
    final phone = _phoneOf(rig, p1);
    await rig.pickCard(p1, 1, stopBuildId);
    await rig.t.until(() => _locked(rig).contains(p1));

    await _dropFor(rig, phone, _shortAwayS);
    expect(_locked(rig), contains(p1), reason: 'the lock survives the drop');
    final offer = await _rejoin(rig, phone);
    expect(offer.round, 1, reason: 'the same stop is offered again');
    expect(offer.picked, stopBuildId, reason: 'the phone is shown its own pick');
    expect(offer.locked, isTrue, reason: 'and that it is locked');
    expect(_locked(rig), contains(p1), reason: 'the lock is still there after the rejoin');

    final reveals = await rig.finishStop(1, picks: {p1: stopBuildId});
    final mine = reveals.singleWhere((r) => r.playerId == p1);
    expect(mine.builds, 1, reason: 'the locked Build was applied');
    expect(mine.byDefault, isFalse, reason: 'the phone chose it, the host did not');
    for (final id in rig.seats) {
      expect(rig.night.bolts(id), rig.expected[id], reason: 'the Bolts of $id equal the hand count');
    }
    expect(tester.takeException(), isNull);
  });

  systestWidgets('a phone that drops before it locks for 3 s is offered the round again and can still pick', (
    tester,
  ) async {
    final rig = await _openAtStop(tester);
    final [_, p1, _] = rig.seats;
    final phone = _phoneOf(rig, p1);
    await rig.t.until(() => phone.offers.isNotEmpty);

    await _dropFor(rig, phone, _shortAwayS);
    expect(_locked(rig), isNot(contains(p1)), reason: 'inside the grace nothing is locked for it');
    final offer = await _rejoin(rig, phone);
    expect(offer.round, 1, reason: 'the same stop is offered again');
    expect(offer.picked, isNull, reason: 'it had not picked');
    expect(offer.locked, isFalse);

    final reveals = await rig.finishStop(1, picks: {p1: stopBuildId});
    final mine = reveals.singleWhere((r) => r.playerId == p1);
    expect(mine.builds, 1, reason: 'its pick after the rejoin counts');
    expect(mine.byDefault, isFalse);
    for (final id in rig.seats) {
      expect(rig.night.bolts(id), rig.expected[id], reason: 'the Bolts of $id equal the hand count');
    }
    expect(tester.takeException(), isNull);
  });

  systestWidgets('a phone away inside the stop is not locked, is offered the round again and gets Save at the close', (
    tester,
  ) async {
    final rig = await _openAtStop(tester);
    final [local, p1, p2] = rig.seats;
    final phone = _phoneOf(rig, p1);
    await rig.t.until(() => phone.offers.isNotEmpty);
    await rig.pickCard(local, 1, stopSaveId);
    await rig.pickCard(p2, 1, stopBuildId);

    await _dropFor(rig, phone, _heldAwayS);
    expect(_locked(rig), isNot(contains(p1)), reason: 'inside the grace the away phone holds its seat, not locked');
    final offer = await _rejoin(rig, phone);
    expect(offer.picked, isNull, reason: 'it had not picked');
    expect(offer.locked, isFalse);

    final reveals = await _closeStop(rig);
    final byId = {for (final r in reveals) r.playerId: r};
    expect(byId[p1]!.saved, isTrue, reason: 'it never picked, so the close gave it Save');
    expect(byId[p1]!.byDefault, isTrue);
    expect(byId[p1]!.builds, 0);
    expect(byId[p2]!.builds, 1, reason: 'the others picked and the drop did not touch them');
    expect(byId[p2]!.byDefault, isFalse);
    expect(byId[local]!.saved, isTrue);
    expect(byId[local]!.byDefault, isFalse);
    for (final id in rig.seats) {
      expect(rig.night.bolts(id), rig.expected[id], reason: 'the Bolts of $id equal the hand count');
    }
    expect(tester.takeException(), isNull);
  });

  systestWidgets('a phone away past 30 s misses the stop: Save by default and no second offer when it is back', (
    tester,
  ) async {
    final rig = await _openAtStop(tester);
    final [local, p1, p2] = rig.seats;
    final phone = _phoneOf(rig, p1);
    await rig.t.until(() => phone.offers.isNotEmpty);
    await rig.pickCard(local, 1, stopSaveId);
    await rig.pickCard(p2, 1, stopSaveId);
    final offersBefore = phone.offers.length;

    await _dropFor(rig, phone, _pastStopS);
    await rig.t.until(() => rig.container.read(cityStopProvider)?.reveal != null);
    final reveals = rig.container.read(cityStopProvider)!.reveal!;
    final mine = reveals.singleWhere((r) => r.playerId == p1);
    expect(mine.saved, isTrue, reason: 'it never came back in time, so it saved');
    expect(mine.byDefault, isTrue);
    for (final r in reveals) {
      rig.pay({r.playerId: rig.night.rules.saveBonus});
    }

    await rig.t.rejoin(phone);
    await rig.t.elapse(const Duration(seconds: 1));
    expect(phone.offers.length, offersBefore, reason: 'the stop is over, nothing is offered again');
    expect(rig.t.host.players.singleWhere((p) => p.id == p1).away, isFalse, reason: 'it is a player again');
    for (final id in rig.seats) {
      expect(rig.night.bolts(id), rig.expected[id], reason: 'the Bolts of $id equal the hand count');
    }
    expect(tester.takeException(), isNull);
  });
}
