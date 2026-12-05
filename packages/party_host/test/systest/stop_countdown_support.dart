/// Shared support for the three countdown systest files (`stop_countdown_wire_test.dart`,
/// `stop_countdown_drop_test.dart`, `stop_countdown_pause_test.dart`): the constants, the two-clock helper and the
/// rig helpers they all use. Split out so no one test file runs close to the 120 s limit alone.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stop_controller.dart' show StopController, stopDuration;
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:protocol/protocol.dart' show ChoicesMessage;

import '../support/all_looks.dart';
import 'city_rig.dart';
import 'systest_support.dart';

/// The countdown before a build stop closes, in ms, once every seat is locked in (owner decision, Dec 1: "Building in
/// 5..1", the 5 s hold replaces the old 2 s one; capped by the stop's time left). It is a literal on purpose: the
/// tests state the approved behavior and do not read it from the code under test.
const countdownMs = 5000;

/// The stop's own length, in ms.
final stopMs = stopDuration.inMilliseconds;

/// What a time the phones are told may be off by, in ms: the harness reads the real clock a moment after the event.
const slackMs = 300;

/// Phones are told the real time left when it is above this, in ms (the stop's real time left is about 25 s or more
/// at every point the cases below check; the countdown never passes [countdownMs]).
const realLeftOverMs = 10000;

/// A step of the clocks just before the hold ends: 4.2 s after the last seat locked.
const beforeEnd = Duration(milliseconds: 4200);

/// A step of the clocks just after the hold ends: 5.5 s after the last seat locked.
const afterEnd = Duration(milliseconds: 5500);

/// The two clocks a systest runs on, and why a case moves both.
///
/// The harness has TWO clocks. Every Timer (the hold, the round's end, the away timers, the heartbeats) runs on the
/// widget test's FAKE clock, which only moves with `pump` ([Systest.elapse]). But the time the host counts a stop's
/// time left on (`nowMs` of the server, which the stop and its round read) is a REAL stopwatch. A plain `elapse`
/// therefore moves the timers and leaves the real time left almost where it was. A case whose number depends on time
/// passing (a pause with 3 s left, a stop with 3 s left) moves both with [advanceTo], which tops the real clock up
/// by a real wait. A case that reads only timers uses [advanceTo] with `real: false`, and a case that reads a number
/// far from every edge (the real time left is above [realLeftOverMs]) needs neither.
final class Clocks {
  /// Marks "now" on both clocks: later offsets are counted from here.
  Clocks(this._rig) : _fake0 = _rig.t.tester.binding.clock.now(), _real0 = _rig.t.host.nowMs;

  final CityRig _rig;
  final DateTime _fake0;
  final int _real0;

  /// The fake time since the mark.
  Duration get fake => _rig.t.tester.binding.clock.now().difference(_fake0);

  /// The real time since the mark, in ms.
  int get realMs => _rig.t.host.nowMs - _real0;

  /// Moves the fake clock to [at] after the mark (or leaves it, when it is past) and, with [real], waits in real time
  /// until the real clock has reached it as well.
  Future<void> advanceTo(Duration at, {bool real = true}) async {
    final fakeLeft = at - fake;
    if (fakeLeft > Duration.zero) await _rig.t.elapse(fakeLeft, step: const Duration(seconds: 1));
    if (!real) return;
    final realLeft = at.inMilliseconds - realMs;
    if (realLeft > 0) await _rig.t.tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: realLeft)));
  }
}

/// Opens a night with [remotePhones] phones (and a local player on a host with one) and plays game 1, so the stop is
/// open and every seat can afford a Build.
Future<CityRig> openAtStop(
  WidgetTester tester, {
  int remotePhones = 2,
  bool localPlayer = true,
  HostLook look = HostLook.menu,
}) async {
  final rig = await CityRig.open(tester, remotePhones: remotePhones, localPlayer: localPlayer, look: look);
  final order = rig.seats.reversed.toList();
  await rig.play(rig.solo({for (var i = 0; i < order.length; i++) order[i]: order.length - i}));
  rig.pay({for (var i = 0; i < order.length; i++) order[i]: rig.placeBolts(i + 1, 1)});
  return rig;
}

/// The open stop's controller; the stop must be open.
StopController stopControllerOf(CityRig rig) => rig.container.read(cityStopProvider)!.controller;

/// Whether the stop is open and its controller is running.
bool isStopOpen(CityRig rig) => rig.container.read(cityStopProvider)?.controller.isRunning ?? false;

/// The test phone of the seat [id].
SystestPhone phoneById(CityRig rig, String id) => rig.t.phones.firstWhere((p) => p.id == id);

/// Waits until [done] or [limitMs] of the fake clock, and never fails: the expectation after it carries the reason.
Future<void> tryUntil(CityRig rig, bool Function() done, {int limitMs = 500}) async {
  try {
    await rig.t.until(done, limit: Duration(milliseconds: limitMs));
  } on TestFailure {
    // The caller's expect says what was missing.
  }
}

/// Every seat locks Save over the real paths: the local player on the panel, the phones by the wire. Returns when the
/// host holds every seat locked.
Future<void> lockAll(CityRig rig, {int round = 1}) async {
  for (final id in rig.seats) {
    await rig.pickCard(id, round, stopSaveId);
  }
  final stopRound = stopControllerOf(rig).round!;
  await rig.t.until(() => stopRound.lockedIds.length == rig.seats.length);
}

/// Locks every seat, then gives the host the time to resend what it resends (a short real and fake wait), so a case
/// can read each phone's latest offer.
Future<void> lockAllAndSettle(CityRig rig, {int round = 1}) async {
  await lockAll(rig, round: round);
  await tryUntil(rig, () => rig.t.phones.every((p) => p.offers.last.endsInMs <= countdownMs + slackMs));
}

/// The reveals the stop showed so far, one entry per distinct reveal (by identity): a second reveal would add one.
List<Object> watchReveals(CityRig rig) {
  final seen = <Object>[];
  rig.container.listen(cityStopProvider, (_, state) {
    final reveal = state?.reveal;
    if (reveal != null && !seen.any((r) => identical(r, reveal))) seen.add(reveal);
  });
  return seen;
}

/// Expects [offer] to carry the real time left of the stop (not the countdown).
void expectRealLeft(ChoicesMessage offer, {required String who}) {
  expect(offer.endsInMs, greaterThan(realLeftOverMs), reason: '$who is told the real time left of the stop');
  expect(offer.endsInMs, lessThanOrEqualTo(stopMs), reason: '$who is not told more than the stop lasts');
}

/// The gate flow: plays games 1 and 2 with everyone saving, then game 3 won by seat [winner] (a remote one), so the
/// stop opens on the gate pick round.
Future<CityRig> openAtGatePick(WidgetTester tester) async {
  final rig = await CityRig.open(tester, remotePhones: 3);
  final saves = {for (final id in rig.seats) id: stopSaveId};
  for (var game = 1; game <= 2; game++) {
    await rig.play(rig.solo({for (var i = 0; i < rig.seats.length; i++) rig.seats[i]: rig.seats.length - i}));
    rig.pay({for (var i = 0; i < rig.seats.length; i++) rig.seats[i]: rig.placeBolts(i + 1, game)});
    await rig.finishStop(game, picks: saves);
  }
  final [_, winner, rival, other] = rig.seats;
  await rig.play(rig.solo({winner: 3, rival: 2, other: 1, rig.seats.first: 0}));
  return rig;
}
