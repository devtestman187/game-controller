import 'dart:convert';

import 'package:connection/connection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:protocol/protocol.dart';

import 'ob_phone.dart';
import 'ob_start_card.dart' show newPhoneCapabilities;
import 'ob_stop.dart';
import 'systest_support.dart';

/// The most bytes the `city` message of 8 players may take (OB10 measures it; the plan estimates 1.2-1.6 KB).
const _cityBudgetBytes = 2048;

/// How many players OB10 seats: the most a night takes.
const _eightPlayers = 8;

/// The gate game of a five-game night, whose sole winner may gate a rival.
const _gateGame = 3;

const _codec = MessageCodec();

/// The cards of a build round, as the plain choices of today's host carry them.
const _plainCards = [
  ChoiceCard(id: 'save', title: 'Save'),
  ChoiceCard(id: 'build', title: 'Build', cost: 3, maxCount: 3),
];

String _frame(String type, Map<String, Object?> payload) => jsonEncode({'v': protocolVersion, 't': type, ...payload});

Map<String, Object?> _choices({Object? shop = _absent}) => {
  'round': 1,
  'title': 'Shop',
  'cards': [for (final c in _plainCards) c.toJson()],
  'endsInMs': 5000,
  'pickedCount': 1,
  'locked': false,
  if (shop != _absent) 'shop': shop,
};

/// Marks "no shop key at all" in [_choices].
const _absent = Object();

Map<String, Object?> _goodShop() => {
  'bolts': 7,
  'tilesBuilt': 2,
  'roadLength': 6,
  'tokenIndex': 1,
  'nextTileGated': false,
};

Map<String, Object?> _goodCity() => {
  'startPlayers': 2,
  'kids': false,
  'roadLength': 6,
  'gate': null,
  'tilesBuilt': {'a': 0, 'b': 1},
  'tokens': [
    {'playerId': 'a', 'roadId': 'r1', 'tilePosition': 0, 'absent': false},
    {'playerId': 'b', 'roadId': 'r2', 'tilePosition': 1, 'absent': false},
  ],
  'bolts': {'a': 3, 'b': 1},
  'roadworks': false,
};

Map<String, Object?> _goodOpening() => {'active': true, 'seat': 2, 'players': 4, 'price': 3, 'games': 5};

void main() {
  systestWidgets('OB1: an older phone gets no opening and no city, its pick reaches the stop and the link stays', (
    tester,
  ) async {
    final stop = await ObStop.open(tester, oldPhones: 1);
    final old = stop.phones['old-1']!;
    await stop.play();
    await stop.rig.t.until(() => old.last<ChoicesMessage>() != null);
    expect(stop.newOnes.every((p) => p.last<CityStateMessage>() != null), isTrue, reason: 'new phones got the city');

    old.pick(1, stopSaveId);
    final round = stop.rig.container.read(cityStopProvider)!.controller.round!;
    await stop.rig.t.until(() => round.lockedIds.contains('old-1'));
    expect(round.lockedIds, contains('old-1'), reason: 'the older phone\'s pick reached the stop');
    await stop.finish(1);
    expect(old.all<OpeningMessage>(), isEmpty, reason: 'it listed no opening, so none was sent');
    expect(old.all<CityStateMessage>(), isEmpty, reason: 'it listed no city, so none was sent');
    expect(old.isUp, isTrue, reason: 'the link stays');
    expect(tester.takeException(), isNull);
  });

  systestWidgets('OB2: a new phone against a host with no shop and no city gets plain choices and its pick works', (
    tester,
  ) async {
    final t = await openSystest(tester, webSocket: true);
    final phone = await ObPhone.join(t, 'new-1', capabilities: newPhoneCapabilities);
    var nowMs = 0;
    final round = ChoiceRound(
      server: t.server,
      players: const ['new-1'],
      setup: ChoiceRoundSetup(round: 1, title: 'Shop', cardsFor: (_) => _plainCards, defaultId: 'save'),
      timing: ChoiceTiming(
        duration: const Duration(seconds: 30),
        grace: const Duration(seconds: 30),
        nowMs: () => nowMs,
      ),
    )..start();
    await t.until(() => phone.last<ChoicesMessage>() != null);
    expect(phone.last<ChoicesMessage>()!.shop, isNull, reason: 'the round has no shop, so none is written');
    phone.pick(1, 'build');
    await t.until(() => round.lockedIds.contains('new-1'));
    nowMs += 1000;
    expect(phone.all<CityStateMessage>(), isEmpty, reason: 'a host with no city sends none');
    expect(phone.all<OpeningMessage>(), isEmpty, reason: 'a host with no opening sends none');
    expect(phone.isUp, isTrue);
    await round.dispose();
    expect(tester.takeException(), isNull);
  });

  group('OB3: a malformed shop, opening or city is ignored, never thrown out of the codec', () {
    final badShops = <String, Object?>{
      'a number': 5,
      'a string': 'shop',
      'a list': [1, 2],
      'an empty map': <String, Object?>{},
      'bolts a string': {..._goodShop(), 'bolts': 'seven'},
      'bolts above 9999': {..._goodShop(), 'bolts': 10000},
      'bolts below 0': {..._goodShop(), 'bolts': -1},
      'tilesBuilt a double': {..._goodShop(), 'tilesBuilt': 1.5},
      'roadLength below 2': {..._goodShop(), 'roadLength': 1},
      'roadLength above 12': {..._goodShop(), 'roadLength': 13},
      'tokenIndex a list': {..._goodShop(), 'tokenIndex': <Object?>[]},
      'nextTileGated a number': {..._goodShop(), 'nextTileGated': 1},
      'byDefault a string': {..._goodShop(), 'byDefault': 'yes'},
    };
    for (final MapEntry(:key, :value) in badShops.entries) {
      test('a shop that is $key leaves the choices whole and the shop absent', () {
        final message = _codec.decode(_frame('choices', _choices(shop: value)));
        expect(message, isA<ChoicesMessage>(), reason: 'the strict choices parse never fails because of the shop');
        final choices = message! as ChoicesMessage;
        expect(choices.shop, isNull);
        expect(choices.cards, hasLength(_plainCards.length));
      });
    }

    final badOpenings = <String, Map<String, Object?>>{
      'active missing': {'seat': 2, 'players': 4, 'price': 3, 'games': 5},
      'active a string': {..._goodOpening(), 'active': 'yes'},
      'seat above 7': {..._goodOpening(), 'seat': 8},
      'players 0': {..._goodOpening(), 'players': 0},
      'players above 8': {..._goodOpening(), 'players': 9},
      'price above 9': {..._goodOpening(), 'price': 10},
      'games 0': {..._goodOpening(), 'games': 0},
      'seat a list': {..._goodOpening(), 'seat': <Object?>[]},
    };
    for (final MapEntry(:key, :value) in badOpenings.entries) {
      test('an opening with $key decodes to null', () {
        expect(() => _codec.decode(_frame('opening', value)), returnsNormally);
        expect(_codec.decode(_frame('opening', value)), isNull);
      });
    }

    final badCities = <String, Map<String, Object?>>{
      'startPlayers a string': {..._goodCity(), 'startPlayers': 'two'},
      'startPlayers 0': {..._goodCity(), 'startPlayers': 0},
      'kids missing': Map<String, Object?>.of(_goodCity())..remove('kids'),
      'tokens a map': {..._goodCity(), 'tokens': <String, Object?>{}},
      'a token with no road': {
        ..._goodCity(),
        'tokens': [
          {'playerId': 'a', 'tilePosition': 0, 'absent': false},
        ],
      },
      'gate a string': {..._goodCity(), 'gate': 'bridge'},
      'bolts a list': {..._goodCity(), 'bolts': <Object?>[]},
      'tilesBuilt with a string count': {
        ..._goodCity(),
        'tilesBuilt': {'a': 'x'},
      },
      'roadLength above 12': {..._goodCity(), 'roadLength': 13},
    };
    for (final MapEntry(:key, :value) in badCities.entries) {
      test('a city with $key decodes to null', () {
        expect(() => _codec.decode(_frame('city', value)), returnsNormally);
        expect(_codec.decode(_frame('city', value)), isNull);
      });
    }

    test('the good forms of all three decode, so the cases above fail for the value, not the shape', () {
      expect((_codec.decode(_frame('choices', _choices(shop: _goodShop())))! as ChoicesMessage).shop, isNotNull);
      expect(_codec.decode(_frame('opening', _goodOpening())), isA<OpeningMessage>());
      expect(_codec.decode(_frame('city', _goodCity())), isA<CityStateMessage>());
    });
  });

  systestWidgets('OB7: a phone that drops and returns mid-stop gets the city, then the shop, with its pick kept', (
    tester,
  ) async {
    final stop = await ObStop.open(tester);
    final [p1, p2] = stop.newOnes;
    final night = stop.rig.night;
    await stop.play([p1.id, p2.id]);
    await stop.rig.t.until(() => p1.last<ChoicesMessage>() != null);
    final first = p1.last<ChoicesMessage>()!;
    final shop = first.shop!;
    expect(shop.bolts, night.bolts(p1.id), reason: 'the shop carries the seat\'s own Bolts');
    expect(shop.tilesBuilt, night.tilesBuilt(p1.id));
    expect(shop.roadLength, night.rules.roadLength);
    expect(shop.tokenIndex, night.tokenOf(p1.id)!.tilePosition);
    expect(shop.nextTileGated, night.nextTileGated(p1.id));
    expect(shop.byDefault, isFalse, reason: 'nobody chose for the seat');
    expect(p1.lastBefore<CityStateMessage>(first), isNotNull, reason: 'the city came before the choices it belongs to');

    await stop.pick(p1.id, 1, stopSaveId);
    await p1.drop();
    final cities = p1.all<CityStateMessage>().length;
    await p1.reconnect();
    await stop.rig.t.until(() => p1.all<CityStateMessage>().length > cities && p1.all<ChoicesMessage>().length > 1);
    final again = p1.last<ChoicesMessage>()!;
    expect(again.picked, stopSaveId, reason: 'the host kept the pick');
    expect(again.locked, isTrue, reason: 'and its lock');
    expect(again.shop, shop, reason: 'the shop comes again, the same');
    expect(p1.lastBefore<CityStateMessage>(again), isNotNull, reason: 'a city goes before the resent choices');
    expect(tester.takeException(), isNull);
  });

  systestWidgets('OB10: with 8 players the city message is measured and holds all 8 tokens', (tester) async {
    final stop = await ObStop.open(tester, newPhones: _eightPlayers);
    await stop.play();
    final phone = stop.newOnes.first;
    await stop.rig.t.until(() => phone.last<CityStateMessage>() != null);
    final city = phone.last<CityStateMessage>()!;
    final night = stop.rig.night;
    final bytes = utf8.encode(_codec.encode(city)).length;
    expect(bytes, lessThan(_cityBudgetBytes), reason: 'the 8-player city message measured $bytes bytes');
    expect(city.startPlayers, _eightPlayers);
    expect(city.tokens.map((t) => t.playerId).toSet(), stop.rig.seats.toSet(), reason: 'all 8 tokens');
    expect(city.bolts.keys.toSet(), stop.rig.seats.toSet(), reason: 'all 8 Bolts counts');
    expect(city.roadLength, night.rules.roadLength);
    for (final id in stop.rig.seats) {
      expect(city.bolts[id], night.bolts(id), reason: 'the Bolts of $id');
      expect(city.tokens.singleWhere((t) => t.playerId == id).roadId, night.tokenOf(id)!.roadId);
    }
    expect(tester.takeException(), isNull);
  });

  systestWidgets(
    'OB13: the city sent at the build round\'s start carries the gate the pick placed, before its choices',
    (tester) async {
      final stop = await ObStop.open(tester, localPlayer: true);
      final rig = stop.rig;
      final [local, rival, other] = rig.seats;
      final watcher = stop.phones[other]!;
      for (var game = 1; game < _gateGame; game++) {
        await stop.play();
        await stop.finish(game);
      }
      await stop.play([local, rival, other]);
      final controller = rig.container.read(cityStopProvider)!.controller;
      expect(controller.isGatePick, isTrue, reason: 'game 3 has a sole winner, so the gate pick comes first');
      await rig.t.until(() => watcher.last<CityStateMessage>() != null);
      expect(watcher.last<CityStateMessage>()!.gate, isNull, reason: 'the stop started with no gate placed yet');

      await rig.gatePick(local, rival);
      await rig.t.until(() => watcher.last<ChoicesMessage>()?.round == _gateGame);
      final build = watcher.last<ChoicesMessage>()!;
      final city = watcher.lastBefore<CityStateMessage>(build)!;
      final gate = rig.night.board.gate!;
      expect(city.gate, isNotNull, reason: 'the city before the build round carries the gate');
      expect(city.gate!.roadId, gate.roadId);
      expect(city.gate!.tileIndex, gate.tileIndex);
      expect(city.gate!.kind, gate.kind.name);
      expect(city.gate!.open, isFalse);
      await rig.t.until(() => stop.phones[rival]!.last<ChoicesMessage>()?.round == _gateGame);
      expect(
        stop.phones[rival]!.last<ChoicesMessage>()!.shop!.nextTileGated,
        isTrue,
        reason: 'the gated rival\'s shop',
      );
      expect(build.shop!.nextTileGated, isFalse, reason: 'a seat on a free road');
      expect(tester.takeException(), isNull);
    },
  );
}
