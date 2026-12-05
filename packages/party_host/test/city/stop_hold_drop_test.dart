import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stop_hold.dart';

import 'stop_hold_rig.dart';

/// What the phones are told when a running hold is dropped because the stop has no time left (see `StopHold.sync`).
/// The rig is `stop_hold_rig.dart`.
void main() {
  rigTest('a hold runs, the stop clock is at its end while the round is open: one showCountdown(null), the phones '
      'then carry the round\'s own time, not the hold number', (tester) async {
    final rig = await newRig(tester);
    await startStop(tester, rig);
    lockSeats(rig, rigSeats);
    await settle(tester);
    expect(rig.controller.holdLeftMs, closeTo(holdMs, slackMs), reason: 'a hold of 5 s runs');
    for (final phone in rig.phones.values) {
      expect(phone.offers.last.endsInMs, closeTo(holdMs, slackMs), reason: 'phone ${phone.id} was told the hold');
    }
    final before = sentCounts(rig);

    // The stop clock reaches its end before the round's end timer fires; a locked pick changes, so sync runs.
    rig.clock.ms += stopMs;
    rig.round.pick('a', pickId: stopBuildId, locked: true);
    await settle(tester);

    expect(rig.controller.isRunning, isTrue, reason: 'the round is still open, its end timer is still due');
    expect(rig.controller.holdLeftMs, isNull, reason: 'the hold is dropped: no time left');
    expectSent(rig, before, got: rigSeats.toSet(), endsInMs: 0, why: 'hold dropped at no time left');
    for (final phone in rig.phones.values) {
      expect(phone.offers.last.endsInMs, isNot(closeTo(holdMs, slackMs)), reason: 'phone ${phone.id}: not stale');
    }
  });

  rigTest('the round already closed when sync runs with no time left: no throw, no send', (tester) async {
    final rig = await newRig(tester);
    await startStop(tester, rig);
    lockSeats(rig, rigSeats);
    await settle(tester);
    final round = rig.round;
    // A hold of its own on the open round, then a changed pick so the next sync sees a new signature.
    final hold = StopHold(() {});
    addTearDown(hold.stop);
    final now = rig.clock.ms;
    hold.sync(round, nowMs: now, endsAtMs: now + stopMs, maxMs: holdMs);
    expect(hold.isRunning, isTrue);
    round.pick('a', pickId: stopBuildId, locked: true);
    round.close();
    await settle(tester);
    final before = sentCounts(rig);

    expect(() => hold.sync(round, nowMs: now, endsAtMs: now, maxMs: holdMs), returnsNormally);
    await settle(tester);

    expect(hold.isRunning, isFalse, reason: 'dropped');
    expect(tester.takeException(), isNull);
    expectSent(rig, before, got: {}, why: 'the round is closed, showCountdown is silent');
  });
}
