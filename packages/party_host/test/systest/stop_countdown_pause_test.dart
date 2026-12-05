import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/stop_cards.dart';

import 'stop_countdown_support.dart';
import 'systest_support.dart';

void main() {
  systestWidgets(
    'CD7 pause with about 3 s of the hold left: every phone is told paused and about 3 s; resume closes 3 s '
    'later',
    (tester) async {
      final rig = await openAtStop(tester);
      await lockAllAndSettle(rig);
      final clocks = Clocks(rig);
      await clocks.advanceTo(const Duration(seconds: 2));
      expect(isStopOpen(rig), isTrue, reason: 'the hold is 5 s: the stop is open 2 s into it');
      final before = {for (final p in rig.t.phones) p.id: p.offers.length};

      stopControllerOf(rig).pause();
      await tryUntil(rig, () => rig.t.phones.every((p) => p.offers.length > before[p.id]!));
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
          closeTo(countdownMs - 2000, 2 * slackMs),
          reason: '${phone.id} is told the frozen hold left',
        );
      }

      await rig.t.elapse(const Duration(seconds: 6));
      expect(isStopOpen(rig), isTrue, reason: 'a paused hold does not close the stop');
      final resumeClocks = Clocks(rig);
      stopControllerOf(rig).resume();
      await tryUntil(rig, () => rig.t.phones.every((p) => !p.offers.last.paused));
      for (final phone in rig.t.phones) {
        expect(phone.offers.last.paused, isFalse, reason: '${phone.id} is told the pause is over');
        expect(
          phone.offers.last.endsInMs,
          closeTo(pausedMs[phone.id]!, 2 * slackMs),
          reason: '${phone.id}: the count goes on from the frozen value',
        );
      }
      await resumeClocks.advanceTo(const Duration(seconds: 2), real: false);
      expect(isStopOpen(rig), isTrue, reason: '2 s after the resume the stop is still open');
      await resumeClocks.advanceTo(const Duration(milliseconds: 3500), real: false);
      expect(isStopOpen(rig), isFalse, reason: 'the stop closed about 3 s after the resume');
      expect(tester.takeException(), isNull);
    },
  );

  systestWidgets('CD11 never adds time: every seat locks with about 3 s of the stop left, so the phones are told about 3 s '
      'and the stop closes at its own deadline, once', (tester) async {
    final rig = await openAtStop(tester);
    final [local, ...phoneIds] = rig.seats;
    final clocks = Clocks(rig);
    final reveals = watchReveals(rig);
    final controller = stopControllerOf(rig);
    // The phones lock early (a vote over the socket takes the harness a few s of the clock to land); the host seat
    // locks last, on the panel, so the moment of the last lock is exact.
    for (final id in phoneIds) {
      await rig.pickCard(id, 1, stopSaveId);
    }
    await rig.t.until(() => controller.round!.lockedIds.containsAll(phoneIds));
    await clocks.advanceTo(Duration(milliseconds: stopMs - 3000));
    expect(isStopOpen(rig), isTrue, reason: 'the stop is open with about 3 s left');
    await rig.pickCard(local, 1, stopSaveId);
    await tryUntil(rig, () => rig.t.phones.every((p) => p.offers.last.endsInMs <= countdownMs + slackMs));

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
    await clocks.advanceTo(Duration(milliseconds: stopMs - 500), real: false);
    expect(isStopOpen(rig), isTrue, reason: 'the stop runs to its own deadline');
    await clocks.advanceTo(Duration(milliseconds: stopMs + 1000), real: false);
    expect(isStopOpen(rig), isFalse, reason: 'the stop closed at its own deadline, no later');
    expect(reveals, hasLength(1), reason: 'the stop was revealed once');
    expect(tester.takeException(), isNull);
  });
}
