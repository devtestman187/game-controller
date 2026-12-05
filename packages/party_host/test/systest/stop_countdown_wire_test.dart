import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/gate_round.dart' show gateCardPrefix;
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stop_controller.dart' show StopController, stopDuration;
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:protocol/protocol.dart' show ChoicePickMessage, ChoicesEndMessage, ChoicesMessage;

import '../support/all_looks.dart';
import 'city_rig.dart';
import 'systest_support.dart';

/// The countdown before a build stop closes, in ms, once every seat is locked in (owner decision, Dec 1: "Building in
/// 5..1", the 5 s hold replaces the old 2 s one; capped by the stop's time left). It is a literal on purpose: the
/// tests state the approved behavior and do not read it from the code under test.
const _countdownMs = 5000;

/// The stop's own length, in ms.
final _stopMs = stopDuration.inMilliseconds;

/// What a time the phones are told may be off by, in ms: the harness reads the real clock a moment after the event.
const _slackMs = 300;

/// Phones are told the real time left when it is above this, in ms (the stop's real time left is about 25 s or more
/// at every point the cases below check; the countdown never passes [_countdownMs]).
const _realLeftOverMs = 10000;

/// The steps of the clocks the cases move in, as fake seconds after the last seat locked.
const _beforeEnd = Duration(milliseconds: 4200);
const _afterEnd = Duration(milliseconds: 5500);

/// The two clocks a systest runs on, and why a case moves both.
///
/// The harness has TWO clocks. Every Timer (the hold, the round's end, the away timers, the heartbeats) runs on the
/// widget test's FAKE clock, which only moves with `pump` ([Systest.elapse]). But the time the host counts a stop's
/// time left on (`nowMs` of the server, which the stop and its round read) is a REAL stopwatch. A plain `elapse`
/// therefore moves the timers and leaves the real time left almost where it was. A case whose number depends on time
/// passing (a pause with 3 s left, a stop with 3 s left) moves both with [advanceTo], which tops the real clock up
/// by a real wait. A case that reads only timers uses [advanceTo] with `real: false`, and a case that reads a number
/// far from every edge (the real time left is above [_realLeftOverMs]) needs neither.
final class _Clocks {
  /// Marks "now" on both clocks: later offsets are counted from here.
  _Clocks(this._rig) : _fake0 = _rig.t.tester.binding.clock.now(), _real0 = _rig.t.host.nowMs;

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
Future<CityRig> _openAtStop(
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

StopController _controller(CityRig rig) => rig.container.read(cityStopProvider)!.controller;

bool _isOpen(CityRig rig) => rig.container.read(cityStopProvider)?.controller.isRunning ?? false;

SystestPhone _phone(CityRig rig, String id) => rig.t.phones.firstWhere((p) => p.id == id);

/// Waits until [done] or [limitMs] of the fake clock, and never fails: the expectation after it carries the reason.
Future<void> _tryUntil(CityRig rig, bool Function() done, {int limitMs = 500}) async {
  try {
    await rig.t.until(done, limit: Duration(milliseconds: limitMs));
  } on TestFailure {
    // The caller's expect says what was missing.
  }
}

/// Every seat locks Save over the real paths: the local player on the panel, the phones by the wire. Returns when the
/// host holds every seat locked.
Future<void> _lockAll(CityRig rig, {int round = 1}) async {
  for (final id in rig.seats) {
    await rig.pickCard(id, round, stopSaveId);
  }
  final stopRound = _controller(rig).round!;
  await rig.t.until(() => stopRound.lockedIds.length == rig.seats.length);
}

/// Locks every seat, then gives the host the time to resend what it resends (a short real and fake wait), so a case
/// can read each phone's latest offer.
Future<void> _lockAllAndSettle(CityRig rig, {int round = 1}) async {
  await _lockAll(rig, round: round);
  await _tryUntil(rig, () => rig.t.phones.every((p) => p.offers.last.endsInMs <= _countdownMs + _slackMs));
}

/// The reveals the stop showed so far, one entry per distinct reveal (by identity): a second reveal would add one.
List<Object> _watchReveals(CityRig rig) {
  final seen = <Object>[];
  rig.container.listen(cityStopProvider, (_, state) {
    final reveal = state?.reveal;
    if (reveal != null && !seen.any((r) => identical(r, reveal))) seen.add(reveal);
  });
  return seen;
}

/// Expects [offer] to carry the real time left of the stop (not the countdown).
void _expectRealLeft(ChoicesMessage offer, {required String who}) {
  expect(offer.endsInMs, greaterThan(_realLeftOverMs), reason: '$who is told the real time left of the stop');
  expect(offer.endsInMs, lessThanOrEqualTo(_stopMs), reason: '$who is not told more than the stop lasts');
}

/// The gate flow: plays games 1 and 2 with everyone saving, then game 3 won by seat [winner] (a remote one), so the
/// stop opens on the gate pick round.
Future<CityRig> _openAtGatePick(WidgetTester tester) async {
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

void main() {
  systestWidgets(
    'CD1 all remote phones locked: each phone is told about 5 s and locked, the stop closes at 5 s not 2 s',
    (tester) async {
      final rig = await _openAtStop(tester);
      await _lockAllAndSettle(rig);
      final clocks = _Clocks(rig);

      for (final phone in rig.t.phones) {
        final offer = phone.offers.last;
        expect(
          offer.endsInMs,
          closeTo(_countdownMs, _slackMs),
          reason: '${phone.id}: the last offer carries the countdown, not the real time left (${offer.endsInMs} ms)',
        );
        expect(offer.locked, isTrue, reason: '${phone.id} is shown as locked');
      }
      await clocks.advanceTo(_beforeEnd, real: false);
      expect(_isOpen(rig), isTrue, reason: 'the stop is still open at 4.2 s of the hold');
      await clocks.advanceTo(_afterEnd, real: false);
      expect(_isOpen(rig), isFalse, reason: 'the hold has closed the stop by about 5 s');
      expect(rig.container.read(cityStopProvider)?.reveal, hasLength(rig.seats.length));
      expect(tester.takeException(), isNull);
    },
  );

  systestWidgets('CD2 undo from phone 1 about 2 s into the hold: every phone gets the real time left, no close at the '
      'old end', (tester) async {
    final rig = await _openAtStop(tester);
    final [_, p1, p2] = rig.seats;
    await _lockAllAndSettle(rig);
    final clocks = _Clocks(rig);
    await clocks.advanceTo(const Duration(seconds: 2), real: false);
    expect(_isOpen(rig), isTrue, reason: 'the hold is 5 s: the stop is open 2 s into it');
    final before = {for (final p in rig.t.phones) p.id: p.offers.length};

    final phone1 = _phone(rig, p1);
    phone1.vote(phone1.offers.last.cards.indexWhere((c) => c.id == stopSaveId), locked: false);
    await _tryUntil(rig, () => rig.t.phones.every((p) => p.offers.length > before[p.id]!));

    for (final phone in rig.t.phones) {
      expect(
        phone.offers.length,
        greaterThan(before[phone.id]!),
        reason: '${phone.id} was sent an offer after the undo',
      );
      _expectRealLeft(phone.offers.last, who: phone.id);
    }
    expect(_phone(rig, p2).offers.last.locked, isTrue, reason: 'phone 2 stays locked: only phone 1 undid');
    expect(phone1.offers.last.locked, isFalse, reason: 'phone 1 is unlocked');
    await clocks.advanceTo(_afterEnd, real: false);
    expect(_isOpen(rig), isTrue, reason: 'the undo dropped the hold: nothing closes the stop at the old hold end');
    expect(tester.takeException(), isNull);
  });

  systestWidgets('CD3 an undo that arrives after the hold closed the round: no crash, one reveal, one end per phone', (
    tester,
  ) async {
    final rig = await _openAtStop(tester);
    final [_, p1, _] = rig.seats;
    final ends = <String, List<ChoicesEndMessage>>{};
    final subs = <StreamSubscription<ChoicesEndMessage>>[];
    for (final phone in rig.t.phones) {
      ends[phone.id] = [];
      subs.add(phone.client.choicesEnds.listen(ends[phone.id]!.add));
    }
    final reveals = _watchReveals(rig);
    await _lockAllAndSettle(rig);

    final phone1 = _phone(rig, p1);
    final unlockAt = phone1.offers.last.cards.indexWhere((c) => c.id == stopSaveId);
    _controller(rig).round!.close();
    phone1.vote(unlockAt, locked: false);
    await rig.t.until(() => rig.container.read(cityStopProvider)?.reveal != null);
    await rig.t.elapse(const Duration(seconds: 6), step: const Duration(seconds: 3));

    expect(reveals, hasLength(1), reason: 'the late undo did not make a second reveal');
    for (final entry in ends.entries) {
      expect(entry.value, hasLength(1), reason: '${entry.key} got the end message once');
    }
    expect(tester.takeException(), isNull);
    // A socket stream's cancel needs the real event loop, so it runs outside the fake zone.
    await tester.runAsync(() => Future.wait([for (final sub in subs) sub.cancel()]));
  });

  systestWidgets('CD4 a locked phone drops and returns inside the hold: offered the round again with the hold left, '
      'no restart', (tester) async {
    final rig = await _openAtStop(tester);
    final [_, p1, _] = rig.seats;
    await _lockAllAndSettle(rig);
    final clocks = _Clocks(rig);
    final phone = _phone(rig, p1);

    await clocks.advanceTo(const Duration(seconds: 1));
    phone.client.disconnect();
    await rig.t.until(() => rig.t.host.players.any((p) => p.id == p1 && p.away));
    await clocks.advanceTo(const Duration(seconds: 2));
    expect(_isOpen(rig), isTrue, reason: 'the hold is 5 s: the stop is open 2 s into it');
    expect(_controller(rig).round!.lockedIds, contains(p1), reason: 'the drop does not unlock the seat');
    final before = phone.offers.length;
    final realBefore = clocks.realMs;
    await rig.t.rejoin(phone);
    await _tryUntil(rig, () => phone.offers.length > before);
    final realAfter = clocks.realMs;

    expect(phone.offers.length, greaterThan(before), reason: 'the returning phone is offered the round again');
    final offer = phone.offers.last;
    expect(offer.locked, isTrue, reason: 'it is shown as locked');
    // The hold left, as the host counts it: the countdown less the real time since the hold began.
    expect(
      offer.endsInMs,
      inInclusiveRange(_countdownMs - realAfter - _slackMs, _countdownMs - realBefore + _slackMs),
      reason: 'the returning phone is told the hold left (${offer.endsInMs} ms), not the real time left of the stop',
    );
    await clocks.advanceTo(_beforeEnd, real: false);
    expect(_isOpen(rig), isTrue, reason: 'the stop is still open at 4.2 s: the return did not end the hold early');
    await clocks.advanceTo(_afterEnd, real: false);
    expect(_isOpen(rig), isFalse, reason: 'the stop closed at the original hold end: the return did not restart it');
    expect(tester.takeException(), isNull);
  });

  systestWidgets(
    'CD5 control: a phone away and unlocked means no hold; the others see the real time; its default lands at '
    'the deadline',
    (tester) async {
      final rig = await _openAtStop(tester);
      final [local, p1, p2] = rig.seats;
      final away = _phone(rig, p1);
      await rig.t.until(() => away.offers.isNotEmpty);
      away.client.disconnect();
      await rig.t.until(() => rig.t.host.players.any((p) => p.id == p1 && p.away));
      await rig.pickCard(local, 1, stopSaveId);
      await rig.pickCard(p2, 1, stopSaveId);
      final stopRound = _controller(rig).round!;
      await rig.t.until(() => stopRound.lockedIds.containsAll([local, p2]));
      await rig.t.elapse(const Duration(seconds: 8), step: const Duration(seconds: 1));

      expect(_isOpen(rig), isTrue, reason: 'one seat is away and unlocked: no hold has closed the stop 8 s in');
      final watcher = _phone(rig, p2);
      _expectRealLeft(watcher.offers.last, who: p2);
      expect(stopRound.lockedIds, isNot(contains(p1)), reason: 'the away seat has no default yet');

      await rig.t.elapse(Duration(milliseconds: _stopMs), step: const Duration(seconds: 3));
      expect(_isOpen(rig), isFalse, reason: 'the stop closes at its own deadline');
      final reveal = rig.container.read(cityStopProvider)?.reveal;
      expect(reveal, isNotNull);
      expect(reveal!.singleWhere((r) => r.playerId == p1).byDefault, isTrue, reason: 'the away seat got the default');
      expect(tester.takeException(), isNull);
    },
  );

  systestWidgets(
    'CD6 control: the gate pick round has no hold and no resend: the winner locks and the round stays open',
    (tester) async {
      final rig = await _openAtGatePick(tester);
      final [_, winnerId, rivalId, _] = rig.seats;
      final controller = _controller(rig);
      expect(controller.isGatePick, isTrue, reason: 'game 3 is the gate game and has a sole winner');
      final winner = _phone(rig, winnerId);
      bool isGateOffer(ChoicesMessage o) => o.cards.any((c) => c.id.startsWith(gateCardPrefix));
      await rig.t.until(() => winner.offers.any(isGateOffer));
      final offersBefore = {for (final p in rig.t.phones) p.id: p.offers.length};
      final pick = controller.round!;

      final gateOffer = winner.offers.lastWhere(isGateOffer);
      winner.client.sendChoicePick(
        ChoicePickMessage(round: gateOffer.round, pick: '$gateCardPrefix$rivalId', locked: true),
      );
      await rig.t.until(() => pick.lockedIds.contains(winnerId));
      await rig.t.elapse(const Duration(seconds: 6));

      expect(controller.round, same(pick), reason: 'the pick round is still the open round: no hold closed it');
      expect(controller.isGatePick, isTrue);
      for (final phone in rig.t.phones) {
        expect(phone.offers.length, offersBefore[phone.id], reason: '${phone.id} was sent nothing more');
      }
      expect(tester.takeException(), isNull);
    },
  );

  systestWidgets('CD6b the build round after the gate pick behaves as CD1: every phone is told about 5 s', (
    tester,
  ) async {
    final rig = await _openAtGatePick(tester);
    final [_, winnerId, rivalId, _] = rig.seats;
    await rig.gatePick(winnerId, rivalId);
    expect(_controller(rig).isGatePick, isFalse, reason: 'the build round has begun');
    await rig.t.until(() => rig.t.phones.every((p) => p.offers.last.cards.any((c) => c.id == stopSaveId)));
    await _lockAllAndSettle(rig, round: 3);

    for (final phone in rig.t.phones) {
      expect(phone.offers.last.endsInMs, closeTo(_countdownMs, _slackMs), reason: '${phone.id} is told the countdown');
      expect(phone.offers.last.locked, isTrue);
    }
    expect(tester.takeException(), isNull);
  });

  for (final look in HostLook.values) {
    final kind = look == HostLook.tv ? 'TV host with a keyboard seat' : 'phone host';
    systestWidgets(
      'CD8 $kind: the host seat locks last and the hold starts; its undo gives every phone the real time',
      (tester) async {
        final rig = await _openAtStop(tester, look: look);
        final [local, ...phoneIds] = rig.seats;
        final stopRound = _controller(rig).round!;
        for (final id in phoneIds) {
          await rig.pickCard(id, 1, stopSaveId);
        }
        await rig.t.until(() => stopRound.lockedIds.containsAll(phoneIds));
        for (final phone in rig.t.phones) {
          _expectRealLeft(phone.offers.last, who: '${phone.id} before the host seat locked');
        }

        await rig.pickCard(local, 1, stopSaveId);
        await rig.t.until(() => stopRound.lockedIds.length == rig.seats.length);
        await _tryUntil(rig, () => rig.t.phones.every((p) => p.offers.last.endsInMs <= _countdownMs + _slackMs));
        for (final phone in rig.t.phones) {
          expect(
            phone.offers.last.endsInMs,
            closeTo(_countdownMs, _slackMs),
            reason: '${phone.id} is told the countdown',
          );
        }
        expect(_isOpen(rig), isTrue, reason: 'the hold has just begun');

        final before = {for (final p in rig.t.phones) p.id: p.offers.length};
        stopRound.pick(local, pickId: stopSaveId);
        await _tryUntil(rig, () => rig.t.phones.every((p) => p.offers.length > before[p.id]!));
        for (final phone in rig.t.phones) {
          expect(
            phone.offers.length,
            greaterThan(before[phone.id]!),
            reason: '${phone.id} was sent an offer after the undo',
          );
          _expectRealLeft(phone.offers.last, who: phone.id);
        }
        expect(_isOpen(rig), isTrue);
        expect(tester.takeException(), isNull);
      },
    );
  }

  systestWidgets(
    'CD7 pause with about 3 s of the hold left: every phone is told paused and about 3 s; resume closes 3 s '
    'later',
    (tester) async {
      final rig = await _openAtStop(tester);
      await _lockAllAndSettle(rig);
      final clocks = _Clocks(rig);
      await clocks.advanceTo(const Duration(seconds: 2));
      expect(_isOpen(rig), isTrue, reason: 'the hold is 5 s: the stop is open 2 s into it');
      final before = {for (final p in rig.t.phones) p.id: p.offers.length};

      _controller(rig).pause();
      await _tryUntil(rig, () => rig.t.phones.every((p) => p.offers.length > before[p.id]!));
      final pausedMs = {for (final p in rig.t.phones) p.id: p.offers.last.endsInMs};
      for (final phone in rig.t.phones) {
        final offer = phone.offers.last;
        expect(
          phone.offers.length,
          greaterThan(before[phone.id]!),
          reason: '${phone.id} was sent an offer at the pause',
        );
        expect(offer.paused, isTrue, reason: '${phone.id} is told paused');
        expect(
          offer.endsInMs,
          closeTo(_countdownMs - 2000, 2 * _slackMs),
          reason: '${phone.id} is told the frozen hold left',
        );
      }

      await rig.t.elapse(const Duration(seconds: 6));
      expect(_isOpen(rig), isTrue, reason: 'a paused hold does not close the stop');
      final resumeClocks = _Clocks(rig);
      _controller(rig).resume();
      await _tryUntil(rig, () => rig.t.phones.every((p) => !p.offers.last.paused));
      for (final phone in rig.t.phones) {
        expect(phone.offers.last.paused, isFalse, reason: '${phone.id} is told the pause is over');
        expect(
          phone.offers.last.endsInMs,
          closeTo(pausedMs[phone.id]!, 2 * _slackMs),
          reason: '${phone.id}: the count goes on from the frozen value',
        );
      }
      await resumeClocks.advanceTo(const Duration(seconds: 2), real: false);
      expect(_isOpen(rig), isTrue, reason: '2 s after the resume the stop is still open');
      await resumeClocks.advanceTo(const Duration(milliseconds: 3500), real: false);
      expect(_isOpen(rig), isFalse, reason: 'the stop closed about 3 s after the resume');
      expect(tester.takeException(), isNull);
    },
  );

  systestWidgets('CD9 control: no timer is left pending after the stop ends', (tester) async {
    final rig = await _openAtStop(tester);
    await _lockAllAndSettle(rig);
    await rig.t.elapse(const Duration(seconds: 6), step: const Duration(seconds: 1));
    expect(rig.container.read(cityStopProvider)?.reveal, isNotNull, reason: 'the hold closed the stop');
    rig.scheduler.fires.last();
    await rig.t.until(() => rig.container.read(cityStopProvider) == null);
    await rig.t.elapse(const Duration(seconds: 3));

    expect(tester.binding.hasScheduledFrame, isFalse, reason: 'nothing is scheduled once the stop is over');
    expect(tester.takeException(), isNull);
    // The harness closes the host after this body and fails the test on any timer still pending (the hold's included).
  });

  systestWidgets('CD10 an undo sent right as the countdown starts ends with every phone on the real time left', (
    tester,
  ) async {
    final rig = await _openAtStop(tester);
    final [local, p1, p2] = rig.seats;
    final stopRound = _controller(rig).round!;
    await rig.pickCard(local, 1, stopSaveId);
    await rig.pickCard(p2, 1, stopSaveId);
    await rig.t.until(() => stopRound.lockedIds.containsAll([local, p2]));
    final phone1 = _phone(rig, p1);
    await rig.t.until(() => phone1.offers.isNotEmpty);
    final before = {for (final p in rig.t.phones) p.id: p.offers.length};
    final saveAt = phone1.offers.last.cards.indexWhere((c) => c.id == stopSaveId);

    phone1.vote(saveAt);
    phone1.vote(saveAt, locked: false);
    await _tryUntil(rig, () => rig.t.phones.every((p) => p.offers.length > before[p.id]!));
    await rig.t.elapse(const Duration(seconds: 1));

    for (final phone in rig.t.phones) {
      expect(phone.offers.length, greaterThan(before[phone.id]!), reason: '${phone.id} was sent an offer for the lock');
      _expectRealLeft(phone.offers.last, who: phone.id);
    }
    expect(stopRound.lockedIds, isNot(contains(p1)), reason: 'the undo won: phone 1 ends unlocked');
    expect(phone1.offers.last.locked, isFalse);
    await rig.t.elapse(_afterEnd);
    expect(_isOpen(rig), isTrue, reason: 'no hold is left running after the undo');
    expect(tester.takeException(), isNull);
  });

  systestWidgets('CD11 never adds time: every seat locks with about 3 s of the stop left, so the phones are told about 3 s '
      'and the stop closes at its own deadline, once', (tester) async {
    final rig = await _openAtStop(tester);
    final [local, ...phoneIds] = rig.seats;
    final clocks = _Clocks(rig);
    final reveals = _watchReveals(rig);
    final controller = _controller(rig);
    // The phones lock early (a vote over the socket takes the harness a few s of the clock to land); the host seat
    // locks last, on the panel, so the moment of the last lock is exact.
    for (final id in phoneIds) {
      await rig.pickCard(id, 1, stopSaveId);
    }
    await rig.t.until(() => controller.round!.lockedIds.containsAll(phoneIds));
    await clocks.advanceTo(Duration(milliseconds: _stopMs - 3000));
    expect(_isOpen(rig), isTrue, reason: 'the stop is open with about 3 s left');
    await rig.pickCard(local, 1, stopSaveId);
    await _tryUntil(rig, () => rig.t.phones.every((p) => p.offers.last.endsInMs <= _countdownMs + _slackMs));

    expect(
      controller.secondsLeft,
      inInclusiveRange(1, 4),
      reason: 'the stop has about 3 s left when the last seat locks',
    );
    for (final phone in rig.t.phones) {
      expect(
        phone.offers.last.endsInMs,
        inInclusiveRange(1500, 3600),
        reason:
            '${phone.id} is told the stop time left (about 3 s), never the 5 s countdown (${phone.offers.last.endsInMs} ms)',
      );
    }
    await clocks.advanceTo(Duration(milliseconds: _stopMs - 500), real: false);
    expect(_isOpen(rig), isTrue, reason: 'the stop runs to its own deadline');
    await clocks.advanceTo(Duration(milliseconds: _stopMs + 1000), real: false);
    expect(_isOpen(rig), isFalse, reason: 'the stop closed at its own deadline, no later');
    expect(reveals, hasLength(1), reason: 'the stop was revealed once');
    expect(tester.takeException(), isNull);
  });
}
