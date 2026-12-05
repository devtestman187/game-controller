import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/gate_round.dart';
import 'package:party_host/src/city/stop_cards.dart';

import 'stop_hold_rig.dart';

/// The tests of the stop's 5 s hold ("Building in 5..1"): its restart rule, away and returning seats, the pause, the
/// gate pick round and what the phones are told. The start, the length, the undo and the relock are in
/// `stop_countdown_hold_test.dart`; the rig is `stop_hold_rig.dart`.
void main() {
  rigTest('a re-lock with another card while locked restarts', (tester) async {
    final rig = await newRig(tester);
    expect(rig.night.bolts('a'), greaterThanOrEqualTo(rig.night.rules.tileCost), reason: 'seat a can afford a Build');
    await startStop(tester, rig);
    lockSeats(rig, rigSeats);
    await advance(tester, rig.clock, 2000);
    final before = sentCounts(rig);

    rig.round.pick('a', pickId: stopBuildId, locked: true);
    await settle(tester);

    expect(rig.round.heldPicks['a']!.cardId, stopBuildId, reason: 'the new pick was stored');
    expect(rig.controller.holdLeftMs, closeTo(holdMs, slackMs), reason: 'a fresh 5 s');
    expectSent(rig, before, got: rigSeats.toSet(), endsInMs: holdMs, why: 'the changed pick restarts the hold');
    await expectClosesIn(tester, rig, holdMs);
  });

  rigTest('an away default landing (the last unlocked seat becomes locked by default) starts the hold', (tester) async {
    final rig = await newRig(tester, graceMs: shortGraceMs);
    await startStop(tester, rig);
    lockSeats(rig, ['a', 'b', 'c']);
    rig.phones['d']!.client.disconnect();
    await settleUntil(tester, () => !isPhoneConnected(rig, 'd'), 'phone d dropped');
    expect(rig.controller.holdLeftMs, isNull, reason: 'seat d is away and unlocked');
    final before = sentCounts(rig);

    await advance(tester, rig.clock, shortGraceMs);

    expect(rig.controller.lockedIds, contains('d'), reason: 'the grace ended and d got its default');
    expect(rig.controller.holdSecondsLeft, 5);
    expectSent(rig, before, got: {'a', 'b', 'c'}, endsInMs: holdMs, why: 'the connected phones hear the hold');
    await expectClosesIn(tester, rig, holdMs);
  });

  rigTest('reconnect at 2 s left continues the count', (tester) async {
    final rig = await newRig(tester);
    await startStop(tester, rig);
    for (final id in rigSeats) {
      await wirePick(tester, rig, id);
    }
    await advance(tester, rig.clock, 3000);
    final before = sentCounts(rig);

    rig.phones['a']!.client.disconnect();
    await settleUntil(tester, () => !isPhoneConnected(rig, 'a'), 'phone a dropped');
    expect(rig.round.lockedIds, contains('a'), reason: 'the drop does not unlock the seat');
    expect(rig.controller.holdLeftMs, closeTo(2000, slackMs));
    expectSent(rig, before, got: {}, why: 'a drop of a locked seat changes nothing');

    await connectPhone(tester, rig, 'a');

    expect(rig.controller.holdLeftMs, closeTo(2000, slackMs), reason: 'the reconnect did not restart the hold');
    expect(rig.round.lockedIds, contains('a'), reason: 'the returned seat is still locked');
    expectSent(rig, before, got: {'a'}, endsInMs: 2000, why: 'the returning phone gets the hold left');
    expect(rig.phones['a']!.offers.last.locked, isTrue);
    await expectClosesIn(tester, rig, 2000);
  });

  rigTest('pause at 3 s left freezes holdLeftMs; resume continues at 3 s; the stop closes 3 s after resume', (
    tester,
  ) async {
    final rig = await newRig(tester);
    await startStop(tester, rig);
    lockSeats(rig, rigSeats);
    await advance(tester, rig.clock, 2000);
    var before = sentCounts(rig);

    rig.controller.pause();
    await settle(tester);
    expectSent(rig, before, got: rigSeats.toSet(), endsInMs: 3000, why: 'the pause');
    expect(rig.phones['a']!.offers.last.paused, isTrue);
    await advance(tester, rig.clock, 10000);
    expect(rig.controller.isRunning, isTrue, reason: 'a paused hold does not run');
    expect(rig.controller.holdLeftMs, closeTo(3000, slackMs), reason: 'frozen');
    expect(rig.controller.holdSecondsLeft, 3);
    expectSent(rig, before, got: rigSeats.toSet(), why: 'nothing more while paused');

    before = sentCounts(rig);
    rig.controller.resume();
    await settle(tester);
    expect(rig.controller.holdLeftMs, closeTo(3000, slackMs), reason: 'it continues from the frozen value');
    expectSent(
      rig,
      before,
      got: rigSeats.toSet(),
      endsInMs: 3000,
      why: 'the resume: the round resends once, not twice',
    );
    expect(rig.phones['a']!.offers.last.paused, isFalse);
    await expectClosesIn(tester, rig, 3000);
  });

  rigTest('a seat away and unlocked: no hold, the stop waits for the grace/stop end', (tester) async {
    final rig = await newRig(tester, phoneIds: ['a', 'b', 'c']);
    await startStop(tester, rig);
    final before = sentCounts(rig);
    lockSeats(rig, ['a', 'b', 'c']);
    await advance(tester, rig.clock, 10000);

    expect(rig.controller.isRunning, isTrue);
    expect(rig.controller.holdLeftMs, isNull);
    expect(rig.controller.holdSecondsLeft, isNull);
    expectSent(rig, before, got: {}, why: 'no hold, no countdown');

    await expectClosesIn(tester, rig, stopMs - 10000);
    final reveals = (await tester.runAsync(() => rig.controller.result))!;
    expect(reveals.singleWhere((r) => r.playerId == 'd').byDefault, isTrue, reason: 'the deadline defaulted d');
  });

  rigTest('gate pick round: locking the winner starts no hold and sends no showCountdown', (tester) async {
    final rig = await newRig(tester, gateRound: true);
    await startStop(tester, rig);
    expect(rig.controller.isGatePick, isTrue);
    final before = sentCounts(rig);

    rig.round.pick('a', pickId: '${gateCardPrefix}b', locked: true);
    await advance(tester, rig.clock, holdMs + 1000);

    expect(rig.controller.isGatePick, isTrue, reason: 'the winner locked, and the pick round still waits for its end');
    expect(rig.controller.holdLeftMs, isNull);
    expect(rig.controller.holdSecondsLeft, isNull);
    expectSent(rig, before, got: {}, why: 'the pick round shows no countdown');
  });

  rigTest('the phones: hold start, no change, a late connect and a drop, one send per phone per event', (tester) async {
    final rig = await newRig(tester, phoneIds: ['a', 'b', 'c']);
    await startStop(tester, rig);
    for (final id in ['a', 'b', 'c']) {
      await wirePick(tester, rig, id);
    }
    var before = sentCounts(rig);

    rig.round.pick('d', pickId: stopSaveId, locked: true);
    await settle(tester);
    expectSent(rig, before, got: {'a', 'b', 'c'}, endsInMs: holdMs, why: 'hold start');
    for (final id in ['a', 'b', 'c']) {
      expect(rig.phones[id]!.offers.last.locked, isTrue, reason: '$id is shown locked in the countdown');
    }

    await advance(tester, rig.clock, 1000);
    before = sentCounts(rig);
    await connectPhone(tester, rig, 'd');
    expectSent(rig, before, got: {'d'}, endsInMs: 4000, why: 'a phone that connects during the hold');
    expect(rig.phones['d']!.offers.last.locked, isTrue);

    before = sentCounts(rig);
    await wirePick(tester, rig, 'a');
    expectSent(rig, before, got: {}, why: 'an identical re-sent pick');

    await advance(tester, rig.clock, 1000);
    before = sentCounts(rig);
    await wirePick(tester, rig, 'b', locked: false);
    expectSent(
      rig,
      before,
      got: rigSeats.toSet(),
      endsInMs: stopMs - 2000,
      why: 'the drop: the real time left, to all',
    );
    expect(rig.phones['b']!.offers.last.locked, isFalse);
    expect(rig.phones['c']!.offers.last.locked, isTrue, reason: 'a phone that did not change still gets the message');
  });
}
