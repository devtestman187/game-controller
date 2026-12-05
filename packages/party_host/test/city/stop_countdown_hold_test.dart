import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stop_controller.dart';

import 'stop_hold_rig.dart';

/// The tests of the stop's 5 s hold ("Building in 5..1"): when it starts, its length, the undo and the relock. The
/// restart rules, the away seats, the pause and what the phones are told are in `stop_countdown_hold_restart_test.dart`;
/// the rig is `stop_hold_rig.dart`.
void main() {
  rigTest('all locked: the stop closes after 5 s, not 2 s', (tester) async {
    final rig = await newRig(tester);
    await startStop(tester, rig);
    lockSeats(rig, rigSeats);
    await settle(tester);
    expect(rig.controller.holdLeftMs, closeTo(holdMs, slackMs));
    expect(rig.controller.holdSecondsLeft, 5);

    await advance(tester, rig.clock, 4900);
    expect(rig.controller.isRunning, isTrue, reason: 'at 4.9 s the hold is not over');
    expect(rig.controller.holdLeftMs, closeTo(100, slackMs));
    expect(rig.controller.holdSecondsLeft, 1);
    await advance(tester, rig.clock, 100 + pastMs);
    final reveals = (await tester.runAsync(() => rig.controller.result))!;

    expect(rig.controller.isRunning, isFalse, reason: 'closed at 5.0 s + 2 ms');
    expect(reveals.every((r) => !r.byDefault), isTrue, reason: 'every seat locked its own pick');
  });

  rigTest('hold never adds time: 3 s left on the stop clock when the last seat locks -> holdSecondsLeft 3 and the stop '
      'closes at the stop end', (tester) async {
    final rig = await newRig(tester);
    await startStop(tester, rig);
    await advance(tester, rig.clock, stopMs - 3000);
    expect(rig.controller.secondsLeft, 3);
    final before = sentCounts(rig);

    lockSeats(rig, rigSeats);
    await settle(tester);
    expect(rig.controller.holdSecondsLeft, 3);
    expect(rig.controller.holdLeftMs, closeTo(3000, slackMs));
    expectSent(rig, before, got: rigSeats.toSet(), endsInMs: 3000, why: 'hold start with 3 s left');

    await expectClosesIn(tester, rig, 3000);
  });

  rigTest('hold length <= 0 starts no hold: the stop clock is at its end when the last seat locks', (tester) async {
    final rig = await newRig(tester);
    await startStop(tester, rig);
    await tester.pump();
    final before = sentCounts(rig);
    rig.clock.ms += stopMs;

    lockSeats(rig, rigSeats);
    await settle(tester);
    expect(rig.controller.isRunning, isTrue, reason: 'the round has not closed yet, its end timer is still due');
    expect(rig.controller.holdLeftMs, isNull, reason: 'nothing is left to hold');
    expect(rig.controller.holdSecondsLeft, isNull);
    expectSent(rig, before, got: {}, why: 'no hold, no countdown');

    await tester.pump(stopDuration);
    final reveals = (await tester.runAsync(() => rig.controller.result))!;
    expect(reveals.every((r) => !r.byDefault), isTrue);
    expect(rig.controller.isRunning, isFalse);
  });

  rigTest('solo night: one seat locks -> 5 s hold', (tester) async {
    final rig = await newRig(tester, seats: ['a']);
    await startStop(tester, rig);
    lockSeats(rig, ['a']);
    await settle(tester);
    expect(rig.controller.holdSecondsLeft, 5);
    expect(rig.controller.holdLeftMs, closeTo(holdMs, slackMs));

    await expectClosesIn(tester, rig, holdMs);
  });

  rigTest('an undo at 2 s left drops the hold: holdLeftMs null, holdSecondsLeft null, secondsLeft is the stop clock '
      'again', (tester) async {
    final rig = await newRig(tester);
    await startStop(tester, rig);
    lockSeats(rig, rigSeats);
    await advance(tester, rig.clock, 3000);
    expect(rig.controller.holdSecondsLeft, 2);
    final before = sentCounts(rig);

    rig.round.pick('b', pickId: stopSaveId);
    await settle(tester);

    expect(rig.controller.holdLeftMs, isNull);
    expect(rig.controller.holdSecondsLeft, isNull);
    expect(rig.controller.secondsLeft, 27, reason: 'the stop clock: 30 s minus the 3 s that passed');
    expectSent(rig, before, got: rigSeats.toSet(), endsInMs: stopMs - 3000, why: 'the drop gives the real time left');
    expect(rig.phones['b']!.offers.last.locked, isFalse);
    expect(rig.phones['a']!.offers.last.locked, isTrue, reason: 'the other seats stay locked');

    await advance(tester, rig.clock, 5000);
    expect(rig.controller.isRunning, isTrue, reason: 'no hold is left to close the stop');
  });

  rigTest('relock after the undo: a fresh hold of min(5 s, left)', (tester) async {
    final rig = await newRig(tester);
    await startStop(tester, rig);
    lockSeats(rig, rigSeats);
    await advance(tester, rig.clock, 3000);
    rig.round.pick('b', pickId: stopSaveId);
    await settle(tester);
    final before = sentCounts(rig);

    lockSeats(rig, ['b']);
    await settle(tester);

    expect(rig.controller.holdLeftMs, closeTo(holdMs, slackMs), reason: 'a fresh 5 s, not the 2 s that were left');
    expectSent(rig, before, got: rigSeats.toSet(), endsInMs: holdMs, why: 'the relock starts a hold');
    await expectClosesIn(tester, rig, holdMs);
  });

  rigTest('relock late after the undo: the fresh hold never goes beyond the stop end', (tester) async {
    final rig = await newRig(tester);
    await startStop(tester, rig);
    lockSeats(rig, rigSeats);
    await advance(tester, rig.clock, 2000);
    rig.round.pick('b', pickId: stopSaveId);
    await advance(tester, rig.clock, 25500);
    expect(rig.controller.secondsLeft, 3, reason: '2.5 s of the stop are left');
    final before = sentCounts(rig);

    lockSeats(rig, ['b']);
    await settle(tester);

    expect(rig.controller.holdLeftMs, closeTo(2500, slackMs));
    expect(rig.controller.holdSecondsLeft, 3);
    expectSent(rig, before, got: rigSeats.toSet(), endsInMs: 2500, why: 'the capped hold');
    await expectClosesIn(tester, rig, 2500);
  });

  rigTest('the same locked picks re-sent (identical pick message) do not restart: holdLeftMs keeps counting', (
    tester,
  ) async {
    final rig = await newRig(tester);
    await startStop(tester, rig);
    for (final id in rigSeats) {
      await wirePick(tester, rig, id);
    }
    expect(rig.controller.holdLeftMs, closeTo(holdMs, slackMs));
    await advance(tester, rig.clock, 2000);
    final before = sentCounts(rig);
    var stopChanges = 0;
    final sub = rig.controller.changes.listen((_) => stopChanges++);

    await wirePick(tester, rig, 'a');

    expect(stopChanges, 1, reason: 'the identical pick did reach the controller as a change');
    expect(rig.controller.holdLeftMs, closeTo(3000, slackMs), reason: 'the count went on, it did not restart at 5 s');
    expectSent(rig, before, got: {}, why: 'a no-change sends nothing');
    await expectClosesIn(tester, rig, 3000);
    await tester.runAsync(sub.cancel);
  });
}
