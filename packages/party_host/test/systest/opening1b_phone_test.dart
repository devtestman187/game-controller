import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/text/shop_text.dart';
import 'package:protocol/protocol.dart';

import 'late_join_support.dart' show expectHowTo, flowOf, lateId;
import 'ob_phone.dart';
import 'ob_start_card.dart';
import 'ob_stop.dart';
import 'opening_support.dart';
import 'systest_support.dart';

/// How long the cases let the clock run after a start, in s: past the opening's first beats, short of its end.
const _beatsS = 3;

/// The gate game of a five-game night.
const _gateGame = 3;

/// opening1b Part B, the joined phone's cases against a real host (docs/test/system-test-plan.md OB4 to OB13). A raw
/// phone sees what the app's providers see: the host's messages in order, so each case checks what the phone is sent
/// and what the stop does with its pick. What the phone does with them (clears, the map-shop rule) is in
/// controller_app/test/opening_provider_test.dart and city_provider_test.dart; the screens come with B4 and B5.
void main() {
  systestWidgets('OB4: a Skip ends the opening on the phones, and a phone that returns later is not given it again', (
    tester,
  ) async {
    final card = await ObStartCard.open(tester);
    await startAndSeeOpening(tester);
    await elapseS(tester, _beatsS);
    await card.settle();
    expect(card.newOnes.every((p) => p.last<OpeningMessage>()!.active), isTrue, reason: 'it runs');

    await tapSkip(tester);
    await card.settle();
    for (final phone in card.newOnes) {
      expect(phone.last<OpeningMessage>()!.active, isFalse, reason: '${phone.id}: Skip ends it');
    }

    final phone = card.newOnes.first;
    final openings = phone.all<OpeningMessage>().length;
    await phone.drop();
    await phone.reconnect();
    await elapseS(tester, 1);
    await card.settle();
    expect(phone.all<OpeningMessage>().where((o) => o.active).length, 1, reason: 'no active true came again');
    expect(phone.all<OpeningMessage>().length, lessThanOrEqualTo(openings + 1), reason: 'at most an end');
    expect(tester.takeException(), isNull);
  });

  systestWidgets('OB5: Build 2 and Lock in from a phone reach the stop, which pays them as it does today', (
    tester,
  ) async {
    final stop = await ObStop.open(tester);
    final [p1, p2] = stop.newOnes;
    final night = stop.rig.night;
    while (night.bolts(p1.id) < 2 * night.rules.tileCost) {
      night.saveBolts(p1.id);
    }
    await stop.play([p1.id, p2.id]);
    await stop.rig.t.until(() => p1.last<ChoicesMessage>() != null);
    final offer = p1.last<ChoicesMessage>()!;
    final build = offer.cards.firstWhere((c) => c.id == stopBuildId);
    final price = night.rules.tileCost;
    final bolts = night.bolts(p1.id);
    final built = night.tilesBuilt(p1.id);
    expect(offer.shop!.bolts, bolts, reason: 'the shop shows the phone\'s own Bolts');
    expect(build.cost, price, reason: 'and the Build price');
    expect(build.maxCount, greaterThanOrEqualTo(2), reason: 'the winner holds the Bolts of two Builds');

    final stopRound = stop.rig.container.read(cityStopProvider)!.controller.round!;
    p1.pick(1, stopBuildId, count: 2);
    await stop.pick(p2.id, 1, stopSaveId);
    await stop.rig.t.until(() => stopRound.lockedIds.length == 2);
    stopRound.close();
    await stop.rig.t.until(() => stop.rig.container.read(cityStopProvider)?.reveal != null);
    await stop.rig.t.until(() => p1.last<ChoicesEndMessage>() != null);

    expect(night.tilesBuilt(p1.id), built + 2, reason: 'two tiles were built');
    expect(night.bolts(p1.id), bolts - 2 * price, reason: 'and paid');
    expect(night.bolts(p2.id), greaterThan(0), reason: 'the saver kept its Bolts and got the save bonus');
    expect(p1.last<ChoicesEndMessage>()!.result, stopBuildId);
    expect(p1.last<ChoicesEndMessage>()!.count, 2);
    expect(tester.takeException(), isNull);
  });

  systestWidgets(
    'OB6: a gated next tile reaches the phone as the gate and the Open gate card (one pick, no Roadworks)',
    (tester) async {
      final stop = await ObStop.open(tester, localPlayer: true);
      final rig = stop.rig;
      final [local, other, rival] = rig.seats;
      for (var game = 1; game < _gateGame; game++) {
        await stop.play();
        await stop.finish(game);
      }
      await stop.play([local, other, rival]);
      await rig.gatePick(local, rival);
      final phone = stop.phones[rival]!;
      await rig.t.until(() => phone.last<ChoicesMessage>()?.round == _gateGame);
      final offer = phone.last<ChoicesMessage>()!;
      final build = offer.cards.firstWhere((c) => c.id == stopBuildId);
      expect(offer.shop!.nextTileGated, isTrue, reason: 'the shop says the next tile is gated');
      expect(build.title, ShopText.openGate, reason: 'Build reads Open gate');
      expect(build.maxCount, 1, reason: 'one pick: there is nothing to step down from');
      expect(offer.cards.map((c) => c.id), [
        stopBuildId,
        stopSaveId,
      ], reason: 'the host rule: no Roadworks while the next tile is gated, even for the last place');
      final city = phone.lastBefore<CityStateMessage>(offer)!;
      expect(city.gate, isNotNull, reason: 'the map the shop sits on has the gate');
      expect(tester.takeException(), isNull);
    },
  );

  systestWidgets('OB7: the shop never says the host chose: a seat that picked nothing keeps byDefault false', (
    tester,
  ) async {
    final stop = await ObStop.open(tester);
    final [p1, p2] = stop.newOnes;
    await stop.play([p1.id, p2.id]);
    await stop.rig.t.until(() => p2.last<ChoicesMessage>() != null);
    final stopRound = stop.rig.container.read(cityStopProvider)!.controller.round!;
    await stop.pick(p1.id, 1, stopSaveId);
    await p2.drop();
    await p2.reconnect();
    await stop.rig.t.until(() => p2.all<ChoicesMessage>().length > 1);
    expect(stopRound.isClosed, isFalse, reason: 'the round is still open: p2 has not picked');
    expect(p2.all<ChoicesMessage>().every((c) => c.shop != null && !c.shop!.byDefault), isTrue);
    expect(p2.last<ChoicesMessage>()!.picked, isNull, reason: 'it picked nothing before it dropped');
    expect(tester.takeException(), isNull);
  });

  systestWidgets('OB9: a late joiner admitted at a stop is sent the shop and a city with its own token', (
    tester,
  ) async {
    final stop = await ObStop.open(tester);
    final rig = stop.rig;
    await stop.play();
    await stop.finish(1);
    await expectHowTo(rig, 2);
    flowOf(rig).startNow();
    final late = await ObPhone.join(rig.t, lateId, capabilities: newPhoneCapabilities);
    await rig.t.elapse(const Duration(seconds: 1));
    expect(
      rig.night.playerIds,
      isNot(contains(lateId)),
      reason: 'game 2 is on: the late phone is not seated in it yet',
    );

    await stop.play(rig.seats.reversed.toList());
    await rig.t.until(() => late.last<ChoicesMessage>() != null);
    final offer = late.last<ChoicesMessage>()!;
    final night = rig.night;
    expect(night.playerIds, contains(lateId), reason: 'the stop let it in');
    expect(offer.shop, isNotNull, reason: 'it is sent the shop');
    expect(offer.shop!.bolts, night.bolts(lateId));
    expect(offer.shop!.tilesBuilt, night.tilesBuilt(lateId));
    final city = late.lastBefore<CityStateMessage>(offer)!;
    final token = city.tokens.singleWhere((t) => t.playerId == lateId, orElse: () => fail('no token for the joiner'));
    expect(token.roadId, night.tokenOf(lateId)!.roadId, reason: 'its token stands on its own road');
    expect(city.bolts[lateId], night.bolts(lateId));
    expect(city.tokens.length, night.playerIds.length, reason: 'every seat has a token, the joiner too');
    expect(tester.takeException(), isNull);
  });
}
