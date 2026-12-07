import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:protocol/protocol.dart' show ChoicesEndMessage;

import '../support/all_looks.dart';
import 'stop_countdown_support.dart';
import 'systest_support.dart';

void main() {
  systestWidgets(
    'CD1 all remote phones locked: each phone is told about 5 s and locked, the stop closes at 5 s not 2 s',
    (tester) async {
      final rig = await openAtStop(tester);
      await lockAllAndSettle(rig);
      final clocks = Clocks(rig);

      for (final phone in rig.t.phones) {
        final offer = phone.offers.last;
        expect(
          offer.endsInMs,
          closeTo(countdownMs, slackMs),
          reason: '${phone.id}: the last offer carries the countdown, not the real time left (${offer.endsInMs} ms)',
        );
        expect(offer.locked, isTrue, reason: '${phone.id} is shown as locked');
      }
      await clocks.advanceTo(beforeEnd, real: false);
      expect(isStopOpen(rig), isTrue, reason: 'the stop is still open at 4.2 s of the hold');
      await clocks.advanceTo(afterEnd, real: false);
      expect(isStopOpen(rig), isFalse, reason: 'the hold has closed the stop by about 5 s');
      expect(rig.container.read(cityStopProvider)?.reveal, hasLength(rig.seats.length));
      expect(tester.takeException(), isNull);
    },
  );

  systestWidgets('CD2 undo from phone 1 about 2 s into the hold: every phone gets the real time left, no close at the '
      'old end', (tester) async {
    final rig = await openAtStop(tester);
    final [_, p1, p2] = rig.seats;
    await lockAllAndSettle(rig);
    final clocks = Clocks(rig);
    await clocks.advanceTo(const Duration(seconds: 2), real: false);
    expect(isStopOpen(rig), isTrue, reason: 'the hold is 5 s: the stop is open 2 s into it');
    final before = {for (final p in rig.t.phones) p.id: p.offers.length};

    final phone1 = phoneById(rig, p1);
    phone1.vote(phone1.offers.last.cards.indexWhere((c) => c.id == stopSaveId), locked: false);
    await tryUntil(rig, () => rig.t.phones.every((p) => p.offers.length > before[p.id]!));

    for (final phone in rig.t.phones) {
      expect(
        phone.offers.length,
        greaterThan(before[phone.id]!),
        reason: '${phone.id} was sent an offer after the undo',
      );
      expectRealLeft(phone.offers.last, who: phone.id);
    }
    expect(phoneById(rig, p2).offers.last.locked, isTrue, reason: 'phone 2 stays locked: only phone 1 undid');
    expect(phone1.offers.last.locked, isFalse, reason: 'phone 1 is unlocked');
    await clocks.advanceTo(afterEnd, real: false);
    expect(isStopOpen(rig), isTrue, reason: 'the undo dropped the hold: nothing closes the stop at the old hold end');
    expect(tester.takeException(), isNull);
  });

  systestWidgets('CD3 an undo that arrives after the hold closed the round: no crash, one reveal, one end per phone', (
    tester,
  ) async {
    final rig = await openAtStop(tester);
    final [_, p1, _] = rig.seats;
    final ends = <String, List<ChoicesEndMessage>>{};
    final subs = <StreamSubscription<ChoicesEndMessage>>[];
    for (final phone in rig.t.phones) {
      ends[phone.id] = [];
      subs.add(phone.client.choicesEnds.listen(ends[phone.id]!.add));
    }
    final reveals = watchReveals(rig);
    await lockAllAndSettle(rig);

    final phone1 = phoneById(rig, p1);
    final unlockAt = phone1.offers.last.cards.indexWhere((c) => c.id == stopSaveId);
    stopControllerOf(rig).round!.close();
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

  systestWidgets('CD10 an undo sent right as the countdown starts ends with every phone on the real time left', (
    tester,
  ) async {
    final rig = await openAtStop(tester);
    final [local, p1, p2] = rig.seats;
    final stopRound = stopControllerOf(rig).round!;
    await rig.pickCard(local, 1, stopSaveId);
    await rig.pickCard(p2, 1, stopSaveId);
    await rig.t.until(() => stopRound.lockedIds.containsAll([local, p2]));
    final phone1 = phoneById(rig, p1);
    await rig.t.until(() => phone1.offers.isNotEmpty);
    final saveAt = phone1.offers.last.cards.indexWhere((c) => c.id == stopSaveId);

    // Before the votes p1 holds no pick; once the undo is handled it holds Save, unlocked. That proves the host got both.
    bool undoHandled() => stopRound.heldPicks[p1]?.cardId == stopSaveId && !stopRound.lockedIds.contains(p1);
    expect(stopRound.heldPicks[p1], isNull, reason: 'phone 1 holds no pick before its votes');

    // The host may handle the two frames in one turn or in two: then the lock is never acted on, and no offer is due.
    phone1.vote(saveAt);
    phone1.vote(saveAt, locked: false);
    await tryUntil(rig, undoHandled);
    expect(undoHandled(), isTrue, reason: 'the host handled the lock and the undo: phone 1 holds Save, unlocked');
    await rig.t.elapse(const Duration(seconds: 1));

    for (final phone in rig.t.phones) {
      expectRealLeft(phone.offers.last, who: phone.id);
    }
    expect(stopRound.lockedIds, isNot(contains(p1)), reason: 'the undo won: phone 1 ends unlocked');
    expect(phone1.offers.last.locked, isFalse);
    await rig.t.elapse(afterEnd);
    expect(isStopOpen(rig), isTrue, reason: 'no hold is left running after the undo');
    expect(tester.takeException(), isNull);
  });

  systestWidgets(
    'CD10b a lock and its undo handled in one event-loop turn: the hold never starts, no countdown is shown',
    (tester) async {
      final rig = await openAtStop(tester);
      final [local, p1, p2] = rig.seats;
      final stopRound = stopControllerOf(rig).round!;
      await rig.pickCard(local, 1, stopSaveId);
      await rig.pickCard(p2, 1, stopSaveId);
      await rig.t.until(() => stopRound.lockedIds.containsAll([local, p2]));
      final phone1 = phoneById(rig, p1);
      await rig.t.until(() => phone1.offers.isNotEmpty);
      final before = {for (final p in rig.t.phones) p.id: p.offers.length};

      // Both frames reach the host in one turn (as when one socket read holds both): no event-loop turn between them.
      // This is the order seen on CI. The lock is never acted on, so no countdown is shown and nothing is sent.
      stopRound.pick(p1, pickId: stopSaveId, locked: true);
      stopRound.pick(p1, pickId: stopSaveId);
      await rig.t.elapse(const Duration(seconds: 1));

      expect(stopControllerOf(rig).holdLeftMs, isNull, reason: 'the hold never started');
      for (final phone in rig.t.phones) {
        expect(
          phone.offers.skip(before[phone.id]!).where((o) => o.endsInMs <= countdownMs + slackMs),
          isEmpty,
          reason: '${phone.id} was never shown a countdown',
        );
        expectRealLeft(phone.offers.last, who: phone.id);
      }
      expect(stopRound.lockedIds, isNot(contains(p1)), reason: 'phone 1 ends unlocked');
      expect(phone1.offers.last.locked, isFalse);
      await rig.t.elapse(afterEnd);
      expect(isStopOpen(rig), isTrue, reason: 'no hold is left running after the undo');
      expect(tester.takeException(), isNull);
    },
  );

  systestWidgets(
    'CD10c an undo in a later turn than the lock: every phone is sent the real time left, the hold drops',
    (tester) async {
      final rig = await openAtStop(tester);
      final [local, p1, p2] = rig.seats;
      final stopRound = stopControllerOf(rig).round!;
      await rig.pickCard(local, 1, stopSaveId);
      await rig.pickCard(p2, 1, stopSaveId);
      await rig.t.until(() => stopRound.lockedIds.containsAll([local, p2]));
      final phone1 = phoneById(rig, p1);
      await rig.t.until(() => phone1.offers.isNotEmpty);
      final saveAt = phone1.offers.last.cards.indexWhere((c) => c.id == stopSaveId);

      phone1.vote(saveAt);
      await rig.t.until(() => rig.t.phones.every((p) => p.offers.last.endsInMs <= countdownMs + slackMs));
      expect(stopControllerOf(rig).holdLeftMs, isNotNull, reason: 'the hold has started');
      final before = {for (final p in rig.t.phones) p.id: p.offers.length};

      phone1.vote(saveAt, locked: false);
      await tryUntil(rig, () => rig.t.phones.every((p) => p.offers.length > before[p.id]!));
      await rig.t.elapse(const Duration(seconds: 1));

      for (final phone in rig.t.phones) {
        expect(
          phone.offers.length,
          greaterThan(before[phone.id]!),
          reason: '${phone.id} was sent an offer for the undo',
        );
        expectRealLeft(phone.offers.last, who: phone.id);
      }
      expect(stopControllerOf(rig).holdLeftMs, isNull, reason: 'the hold dropped');
      expect(phone1.offers.last.locked, isFalse);
      await rig.t.elapse(afterEnd);
      expect(isStopOpen(rig), isTrue, reason: 'nothing closes the stop at the old hold end');
      expect(tester.takeException(), isNull);
    },
  );

  for (final look in HostLook.values) {
    final kind = look == HostLook.tv ? 'TV host with a keyboard seat' : 'phone host';
    systestWidgets(
      'CD8 $kind: the host seat locks last and the hold starts; its undo gives every phone the real time',
      (tester) async {
        final rig = await openAtStop(tester, look: look);
        final [local, ...phoneIds] = rig.seats;
        final stopRound = stopControllerOf(rig).round!;
        for (final id in phoneIds) {
          await rig.pickCard(id, 1, stopSaveId);
        }
        await rig.t.until(() => stopRound.lockedIds.containsAll(phoneIds));
        for (final phone in rig.t.phones) {
          expectRealLeft(phone.offers.last, who: '${phone.id} before the host seat locked');
        }

        await rig.pickCard(local, 1, stopSaveId);
        await rig.t.until(() => stopRound.lockedIds.length == rig.seats.length);
        await tryUntil(rig, () => rig.t.phones.every((p) => p.offers.last.endsInMs <= countdownMs + slackMs));
        for (final phone in rig.t.phones) {
          expect(
            phone.offers.last.endsInMs,
            closeTo(countdownMs, slackMs),
            reason: '${phone.id} is told the countdown',
          );
        }
        expect(isStopOpen(rig), isTrue, reason: 'the hold has just begun');

        final before = {for (final p in rig.t.phones) p.id: p.offers.length};
        stopRound.pick(local, pickId: stopSaveId);
        await tryUntil(rig, () => rig.t.phones.every((p) => p.offers.length > before[p.id]!));
        for (final phone in rig.t.phones) {
          expect(
            phone.offers.length,
            greaterThan(before[phone.id]!),
            reason: '${phone.id} was sent an offer after the undo',
          );
          expectRealLeft(phone.offers.last, who: phone.id);
        }
        expect(isStopOpen(rig), isTrue);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
