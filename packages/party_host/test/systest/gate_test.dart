import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/gate_round.dart' show gateCardPrefix;
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/text/shop_text.dart';

import 'city_rig.dart';
import 'systest_support.dart';

/// The game of the night whose winner may gate a rival (the rules' gate game).
const _gateGame = 3;

/// Plays game [game] with [order] first place first and pays the hand count by place.
Future<void> _play(CityRig rig, int game, List<String> order) async {
  await rig.play(rig.solo({for (var i = 0; i < order.length; i++) order[i]: order.length - i}));
  rig.pay({for (var i = 0; i < order.length; i++) order[i]: rig.placeBolts(i + 1, game)});
}

/// Whether [phone] was offered a card round with a gate card in it.
bool _hasGateOffer(SystestPhone phone) => phone.offers.any((o) => o.cards.any((c) => c.id.startsWith(gateCardPrefix)));

/// Plays games 1 and 2 with everyone saving (so every road is empty and every seat is rich), then game 3 won by
/// [winner]; [rival] is second so the pick has the rival to choose.
Future<CityRig> _openAtGatePick(WidgetTester tester, {required int winner, required int rival}) async {
  final rig = await CityRig.open(tester, remotePhones: 3, mount: true);
  final saves = {for (final id in rig.seats) id: stopSaveId};
  for (var game = 1; game < _gateGame; game++) {
    await _play(rig, game, rig.seats);
    await rig.finishStop(game, picks: saves);
  }
  final order = [
    rig.seats[winner],
    rig.seats[rival],
    ...rig.seats.where((id) => id != rig.seats[winner] && id != rig.seats[rival]),
  ];
  await _play(rig, _gateGame, order);
  return rig;
}

/// The gate flow after the game: the pick banner shows, only [winnerId] is offered the rivals, the pick places the
/// gate on [rivalId]'s road, only the rival's phone gets the open-the-gate card, and the gate opens once.
Future<void> _gateAndOpen(WidgetTester tester, CityRig rig, {required String winnerId, required String rivalId}) async {
  final controller = rig.container.read(cityStopProvider)!.controller;
  expect(controller.isGatePick, isTrue, reason: 'game $_gateGame is the gate game and has a sole winner');
  expect(controller.gatePicker, winnerId);
  await tester.pump();
  expect(find.byKey(const Key('gateBanner')), findsOneWidget, reason: 'the mounted host screen shows the pick banner');
  for (final phone in rig.t.phones.where((p) => p.id != winnerId)) {
    expect(_hasGateOffer(phone), isFalse, reason: '${phone.id} is no winner and is not offered rivals');
  }

  await rig.gatePick(winnerId, rivalId);
  await rig.t.until(() => controller.gateTarget == rivalId);
  await tester.pump();
  expect(find.byKey(const Key('gateBanner')), findsOneWidget, reason: 'the banner names the gated rival');
  final token = rig.night.tokenOf(rivalId)!;
  final gate = rig.night.board.gate;
  expect(gate, isNotNull, reason: 'the pick placed a gate');
  expect(gate!.roadId, token.roadId, reason: 'the gate is on the rival\'s road');
  expect(gate.tileIndex, rig.night.tilesBuilt(rivalId), reason: 'on the rival\'s next unbuilt tile');
  for (final id in rig.seats.where((id) => id != rivalId)) {
    expect(rig.night.nextTileGated(id), isFalse, reason: '$id\'s road is free');
  }
  expect(rig.night.nextTileGated(rivalId), isTrue);

  final phones = {for (final p in rig.t.phones) p.id: p};
  final rivalPhone = phones[rivalId]!;
  await rig.t.until(() => rivalPhone.offers.last.cards.any((c) => c.id == stopBuildId && c.title == ShopText.openGate));
  final rivalBuild = rivalPhone.offers.last.cards.firstWhere((c) => c.id == stopBuildId);
  expect(rivalBuild.enabled, isTrue, reason: 'the rival holds a Build\'s Bolts');
  for (final phone in phones.values.where((p) => p.id != rivalId)) {
    await rig.t.until(() => phone.offers.last.cards.any((c) => c.id == stopBuildId));
    final build = phone.offers.last.cards.firstWhere((c) => c.id == stopBuildId);
    expect(build.title, ShopText.build, reason: '${phone.id} is offered the plain Build card');
    expect(build.title, isNot(rivalBuild.title), reason: 'the open-the-gate card differs from the plain one');
  }
  expect(
    rig.t.phones.where(_hasGateOffer).length,
    phones.containsKey(winnerId) ? 1 : 0,
    reason: 'the rivals were offered once, to the phone winner only',
  );

  final reveals = await rig.finishStop(_gateGame, picks: {rivalId: stopBuildId});
  expect(reveals.where((r) => r.openedGate).map((r) => r.playerId), [rivalId], reason: 'one gate opened, the rival\'s');
  expect(rig.night.board.gateOpen, isTrue, reason: 'the gate is open after the rival\'s pick');
  expect(rig.night.tilesBuilt(rivalId), 0, reason: 'opening the gate builds no tile');
  for (final id in rig.seats) {
    expect(rig.night.bolts(id), rig.expected[id], reason: 'the Bolts of $id equal the hand count');
  }
  expect(tester.takeException(), isNull);
}

void main() {
  systestWidgets('a local winner gates a remote rival: banner, gate and open-the-gate card only for the rival', (
    tester,
  ) async {
    final rig = await _openAtGatePick(tester, winner: 0, rival: 1);
    await _gateAndOpen(tester, rig, winnerId: rig.seats[0], rivalId: rig.seats[1]);
  });

  systestWidgets('a remote winner gates by wire: banner, gate and open-the-gate card only for the rival', (
    tester,
  ) async {
    final rig = await _openAtGatePick(tester, winner: 1, rival: 2);
    await _gateAndOpen(tester, rig, winnerId: rig.seats[1], rivalId: rig.seats[2]);
  });
}
