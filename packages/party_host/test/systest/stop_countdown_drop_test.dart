import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/gate_round.dart' show gateCardPrefix;
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:protocol/protocol.dart' show ChoicePickMessage, ChoicesMessage;

import 'stop_countdown_support.dart';
import 'systest_support.dart';

void main() {
  systestWidgets('CD4 a locked phone drops and returns inside the hold: offered the round again with the hold left, '
      'no restart', (tester) async {
    final rig = await openAtStop(tester);
    final [_, p1, _] = rig.seats;
    await lockAllAndSettle(rig);
    final clocks = Clocks(rig);
    final phone = phoneById(rig, p1);

    await clocks.advanceTo(const Duration(seconds: 1));
    phone.client.disconnect();
    await rig.t.until(() => rig.t.host.players.any((p) => p.id == p1 && p.away));
    await clocks.advanceTo(const Duration(seconds: 2));
    expect(isStopOpen(rig), isTrue, reason: 'the hold is 5 s: the stop is open 2 s into it');
    expect(stopControllerOf(rig).round!.lockedIds, contains(p1), reason: 'the drop does not unlock the seat');
    final before = phone.offers.length;
    final realBefore = clocks.realMs;
    await rig.t.rejoin(phone);
    await tryUntil(rig, () => phone.offers.length > before);
    final realAfter = clocks.realMs;

    expect(phone.offers.length, greaterThan(before), reason: 'the returning phone is offered the round again');
    final offer = phone.offers.last;
    expect(offer.locked, isTrue, reason: 'it is shown as locked');
    // The hold left, as the host counts it: the countdown less the real time since the hold began.
    expect(
      offer.endsInMs,
      inInclusiveRange(countdownMs - realAfter - slackMs, countdownMs - realBefore + slackMs),
      reason: 'the returning phone is told the hold left (${offer.endsInMs} ms), not the real time left of the stop',
    );
    await clocks.advanceTo(beforeEnd, real: false);
    expect(isStopOpen(rig), isTrue, reason: 'the stop is still open at 4.2 s: the return did not end the hold early');
    await clocks.advanceTo(afterEnd, real: false);
    expect(isStopOpen(rig), isFalse, reason: 'the stop closed at the original hold end: the return did not restart it');
    expect(tester.takeException(), isNull);
  });

  systestWidgets(
    'CD5 control: a phone away and unlocked means no hold; the others see the real time; its default lands at '
    'the deadline',
    (tester) async {
      final rig = await openAtStop(tester);
      final [local, p1, p2] = rig.seats;
      final away = phoneById(rig, p1);
      await rig.t.until(() => away.offers.isNotEmpty);
      away.client.disconnect();
      await rig.t.until(() => rig.t.host.players.any((p) => p.id == p1 && p.away));
      await rig.pickCard(local, 1, stopSaveId);
      await rig.pickCard(p2, 1, stopSaveId);
      final stopRound = stopControllerOf(rig).round!;
      await rig.t.until(() => stopRound.lockedIds.containsAll([local, p2]));
      await rig.t.elapse(const Duration(seconds: 8), step: const Duration(seconds: 1));

      expect(isStopOpen(rig), isTrue, reason: 'one seat is away and unlocked: no hold has closed the stop 8 s in');
      final watcher = phoneById(rig, p2);
      expectRealLeft(watcher.offers.last, who: p2);
      expect(stopRound.lockedIds, isNot(contains(p1)), reason: 'the away seat has no default yet');

      await rig.t.elapse(Duration(milliseconds: stopMs), step: const Duration(seconds: 3));
      expect(isStopOpen(rig), isFalse, reason: 'the stop closes at its own deadline');
      final reveal = rig.container.read(cityStopProvider)?.reveal;
      expect(reveal, isNotNull);
      expect(reveal!.singleWhere((r) => r.playerId == p1).byDefault, isTrue, reason: 'the away seat got the default');
      expect(tester.takeException(), isNull);
    },
  );

  systestWidgets(
    'CD6 control: the gate pick round has no hold and no resend: the winner locks and the round stays open',
    (tester) async {
      final rig = await openAtGatePick(tester);
      final [_, winnerId, rivalId, _] = rig.seats;
      final controller = stopControllerOf(rig);
      expect(controller.isGatePick, isTrue, reason: 'game 3 is the gate game and has a sole winner');
      final winner = phoneById(rig, winnerId);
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
    final rig = await openAtGatePick(tester);
    final [_, winnerId, rivalId, _] = rig.seats;
    await rig.gatePick(winnerId, rivalId);
    expect(stopControllerOf(rig).isGatePick, isFalse, reason: 'the build round has begun');
    await rig.t.until(() => rig.t.phones.every((p) => p.offers.last.cards.any((c) => c.id == stopSaveId)));
    await lockAllAndSettle(rig, round: 3);

    for (final phone in rig.t.phones) {
      expect(phone.offers.last.endsInMs, closeTo(countdownMs, slackMs), reason: '${phone.id} is told the countdown');
      expect(phone.offers.last.locked, isTrue);
    }
    expect(tester.takeException(), isNull);
  });

  systestWidgets('CD9 control: no timer is left pending after the stop ends', (tester) async {
    final rig = await openAtStop(tester);
    await lockAllAndSettle(rig);
    await rig.t.elapse(const Duration(seconds: 6), step: const Duration(seconds: 1));
    expect(rig.container.read(cityStopProvider)?.reveal, isNotNull, reason: 'the hold closed the stop');
    rig.scheduler.fires.last();
    await rig.t.until(() => rig.container.read(cityStopProvider) == null);
    await rig.t.elapse(const Duration(seconds: 3));

    expect(tester.binding.hasScheduledFrame, isFalse, reason: 'nothing is scheduled once the stop is over');
    expect(tester.takeException(), isNull);
    // The harness closes the host after this body and fails the test on any timer still pending (the hold's included).
  });
}
