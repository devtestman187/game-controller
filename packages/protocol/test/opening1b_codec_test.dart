import 'dart:convert';

import 'package:protocol/protocol.dart';
import 'package:test/test.dart';

import 'old_choices_decoder.dart';

const _codec = MessageCodec();

const _cards = [
  ChoiceCard(id: 'save', title: 'Save +2', cost: 2),
  ChoiceCard(id: 'build', title: 'Build', cost: 3, maxCount: 3),
];

const _shop = ChoiceShop(bolts: 7, tilesBuilt: 2, roadLength: 6, tokenIndex: 1, nextTileGated: true);

ChoicesMessage _round({ChoiceShop? shop}) => ChoicesMessage(
  round: 2,
  title: 'Shop',
  cards: _cards,
  endsInMs: 5000,
  defaultId: 'save',
  currency: 'Bolts',
  shop: shop,
);

/// A frame of [type] with [payload] in the envelope.
String _frame(String type, Map<String, Object?> payload) => jsonEncode({'v': protocolVersion, 't': type, ...payload});

/// The payload of [message] as the codec writes it.
Map<String, Object?> _payload(Message message) => message.toPayload();

/// A choices payload with [shop] as given.
Map<String, Object?> _choicesWith(Object? shop) => {..._payload(_round()), 'shop': shop};

Map<String, Object?> _shopJson() => _shop.toJson();

Map<String, Object?> _cityJson() => {
  'startPlayers': 2,
  'kids': false,
  'roadLength': 6,
  'gate': {'roadId': 'r2', 'tileIndex': 3, 'kind': 'brokenBridge', 'open': false},
  'tilesBuilt': {'r1': 0, 'r2': 1},
  'tokens': [
    {'playerId': 'a', 'roadId': 'r1', 'tilePosition': 0, 'absent': false},
    {'playerId': 'b', 'roadId': 'r2', 'tilePosition': 1, 'absent': true},
  ],
  'bolts': {'a': 3, 'b': 1},
  'roadworks': true,
};

const _city = CityStateMessage(
  startPlayers: 2,
  kids: false,
  roadLength: 6,
  gate: CityGateState(roadId: 'r2', tileIndex: 3, kind: 'brokenBridge', open: false),
  tilesBuilt: {'r1': 0, 'r2': 1},
  tokens: [
    CityTokenState(playerId: 'a', roadId: 'r1', tilePosition: 0, absent: false),
    CityTokenState(playerId: 'b', roadId: 'r2', tilePosition: 1, absent: true),
  ],
  bolts: {'a': 3, 'b': 1},
  roadworks: true,
);

void main() {
  group('the capabilities', () {
    test('opening and city are named as the plan says', () {
      expect(Capability.opening, 'opening');
      expect(Capability.city, 'city');
    });
  });

  group('the shop block on choices', () {
    test('a round with a shop round-trips and keeps every field', () {
      final decoded = _codec.decode(_codec.encode(_round(shop: _shop))) as ChoicesMessage;
      expect(decoded, _round(shop: _shop));
      expect(decoded.shop!.bolts, 7);
      expect(decoded.shop!.tilesBuilt, 2);
      expect(decoded.shop!.roadLength, 6);
      expect(decoded.shop!.tokenIndex, 1);
      expect(decoded.shop!.nextTileGated, isTrue);
      expect(decoded.shop!.byDefault, isFalse);
    });

    test('a round with no shop writes no shop key and decodes with none', () {
      expect(_payload(_round()).containsKey('shop'), isFalse);
      expect((_codec.decode(_codec.encode(_round())) as ChoicesMessage).shop, isNull);
    });

    test('byDefault is written only when true, and survives the round trip', () {
      expect(_shopJson().containsKey('byDefault'), isFalse);
      const chosen = ChoiceShop(bolts: 0, tilesBuilt: 0, roadLength: 2, tokenIndex: 0, byDefault: true);
      expect(chosen.toJson()['byDefault'], isTrue);
      expect((_codec.decode(_codec.encode(_round(shop: chosen))) as ChoicesMessage).shop, chosen);
    });

    test('the limits are accepted: bolts 0 and 9999, road length 2 and 12', () {
      for (final shop in const [
        ChoiceShop(bolts: 0, tilesBuilt: 0, roadLength: 2, tokenIndex: 0),
        ChoiceShop(bolts: 9999, tilesBuilt: 12, roadLength: 12, tokenIndex: 11),
      ]) {
        expect((_codec.decode(_codec.encode(_round(shop: shop))) as ChoicesMessage).shop, shop);
      }
    });

    final bad = <String, Object?>{
      'a number': 5,
      'a string': 'shop',
      'a list': [1],
      'a bool': true,
      'a map with no fields': <String, Object?>{},
      'bolts a string': {..._shopJson(), 'bolts': 'x'},
      'bolts a double': {..._shopJson(), 'bolts': 1.5},
      'bolts above 9999': {..._shopJson(), 'bolts': 10000},
      'bolts below 0': {..._shopJson(), 'bolts': -1},
      'tilesBuilt missing': Map<String, Object?>.of(_shopJson())..remove('tilesBuilt'),
      'tilesBuilt negative': {..._shopJson(), 'tilesBuilt': -1},
      'roadLength 1': {..._shopJson(), 'roadLength': 1},
      'roadLength 13': {..._shopJson(), 'roadLength': 13},
      'tokenIndex null': {..._shopJson(), 'tokenIndex': null},
      'tokenIndex a map': {..._shopJson(), 'tokenIndex': <String, Object?>{}},
      'nextTileGated a number': {..._shopJson(), 'nextTileGated': 1},
      'byDefault a string': {..._shopJson(), 'byDefault': 'true'},
    };
    for (final MapEntry(:key, :value) in bad.entries) {
      test('a shop that is $key gives an absent shop and a whole round, never a throw', () {
        final message = _codec.decode(_frame('choices', _choicesWith(value))) as ChoicesMessage;
        expect(message.shop, isNull);
        expect(message.cards, _cards);
        expect(message.round, 2);
      });
    }

    test('a key the shop block does not know is ignored', () {
      final json = {
        ..._shopJson(),
        'weather': 'rain',
        'extra': <Object?>[1],
      };
      expect((_codec.decode(_frame('choices', _choicesWith(json))) as ChoicesMessage).shop, _shop);
    });

    test('an unknown key beside the shop is ignored too', () {
      final frame = _frame('choices', {..._choicesWith(_shopJson()), 'future': 1});
      expect((_codec.decode(frame) as ChoicesMessage).shop, _shop);
    });

    test('a bad round with a good shop is still refused: only the shop is lenient', () {
      final frame = _frame('choices', {..._choicesWith(_shopJson()), 'round': 'two'});
      expect(() => _codec.decode(frame), throwsA(isA<ProtocolFormatException>()));
    });
  });

  group('the old decoder (today\'s store build)', () {
    test('reads a round that carries a shop, and sees the same fields as without it', () {
      final withShop = decodeChoicesLikeOldPhone(_codec.encode(_round(shop: _shop)));
      final without = decodeChoicesLikeOldPhone(_codec.encode(_round()));
      expect(withShop, isNotNull);
      expect(withShop, without, reason: 'the new key changes nothing it reads');
    });

    test('a malformed shop does not stop it either', () {
      final frame = _frame('choices', _choicesWith('not a shop'));
      expect(decodeChoicesLikeOldPhone(frame), isNotNull);
    });

    test('an opening or city frame is an unknown type to it, ignored', () {
      expect(decodeChoicesLikeOldPhone(_codec.encode(const OpeningMessage.ended())), isNull);
      expect(decodeChoicesLikeOldPhone(_codec.encode(_city)), isNull);
    });
  });

  group('the opening message', () {
    const opening = OpeningMessage(active: true, seat: 2, players: 4, price: 3, games: 5);

    test('an active opening round-trips', () {
      expect(_codec.decode(_codec.encode(opening)), opening);
    });

    test('the ended form is exactly {"active":false}', () {
      expect(_payload(const OpeningMessage.ended()), {'active': false});
      final decoded = _codec.decode(_codec.encode(const OpeningMessage.ended())) as OpeningMessage;
      expect(decoded.active, isFalse);
    });

    test('the limits are accepted: seat 0 and 7, players 1 and 8, price and games 1 and 9', () {
      for (final m in const [
        OpeningMessage(active: true, seat: 0, players: 1, price: 1, games: 1),
        OpeningMessage(active: true, seat: 7, players: 8, price: 9, games: 9),
      ]) {
        expect(_codec.decode(_codec.encode(m)), m);
      }
    });

    final bad = <String, Map<String, Object?>>{
      'active missing': {'seat': 0, 'players': 1, 'price': 1, 'games': 1},
      'active a string': {..._payload(opening), 'active': 'yes'},
      'seat 8': {..._payload(opening), 'seat': 8},
      'seat -1': {..._payload(opening), 'seat': -1},
      'players 0': {..._payload(opening), 'players': 0},
      'players 9': {..._payload(opening), 'players': 9},
      'price 0': {..._payload(opening), 'price': 0},
      'price 10': {..._payload(opening), 'price': 10},
      'games 0': {..._payload(opening), 'games': 0},
      'games 10': {..._payload(opening), 'games': 10},
      'games a double': {..._payload(opening), 'games': 2.5},
      'players a list': {..._payload(opening), 'players': <Object?>[]},
      'seat missing on an active one': Map<String, Object?>.of(_payload(opening))..remove('seat'),
    };
    for (final MapEntry(:key, :value) in bad.entries) {
      test('an opening with $key decodes to null and does not throw', () {
        expect(_codec.decode(_frame('opening', value)), isNull);
      });
    }

    test('an unknown key is ignored', () {
      expect(_codec.decode(_frame('opening', {..._payload(opening), 'x': 1})), opening);
    });

    group('the board time (map redesign 4c)', () {
      const day = OpeningMessage(active: true, seat: 2, players: 4, price: 3, games: 5, daylight: true);

      test('a day opening round-trips and the wire carries daylight true', () {
        expect(_payload(day)['daylight'], isTrue);
        final decoded = _codec.decode(_codec.encode(day)) as OpeningMessage;
        expect(decoded.daylight, isTrue);
        expect(decoded.seat, 2);
        expect(decoded.players, 4);
        expect(decoded.price, 3);
        expect(decoded.games, 5);
      });

      test('a night opening round-trips and the wire carries daylight false', () {
        expect(_payload(opening)['daylight'], isFalse);
        expect((_codec.decode(_codec.encode(opening)) as OpeningMessage).daylight, isFalse);
      });

      test('the default is night', () {
        expect(opening.daylight, isFalse);
        expect(const OpeningMessage.ended().daylight, isFalse);
      });

      test('a message from an older host (no daylight key) reads as night and stays whole', () {
        final old = Map<String, Object?>.of(_payload(opening))..remove('daylight');
        final decoded = _codec.decode(_frame('opening', old)) as OpeningMessage?;
        expect(decoded, isNotNull);
        expect(decoded!.daylight, isFalse);
        expect(decoded.active, isTrue);
        expect(decoded.seat, 2);
        expect(decoded.players, 4);
        expect(decoded.price, 3);
        expect(decoded.games, 5);
      });

      for (final wrong in <Object?>['true', 1, null, <Object?>[]]) {
        test('daylight $wrong (wrong type) reads as night and the message stays whole', () {
          final decoded = _codec.decode(_frame('opening', {..._payload(day), 'daylight': wrong})) as OpeningMessage?;
          expect(decoded, isNotNull);
          expect(decoded!.daylight, isFalse);
          expect(decoded.seat, 2);
          expect(decoded.games, 5);
        });
      }

      test('the ended form still carries only active', () {
        expect(_payload(const OpeningMessage.ended()), {'active': false});
      });
    });
  });

  group('the city message', () {
    test('a city with a gate round-trips', () {
      expect(_codec.decode(_codec.encode(_city)), _city);
    });

    test('a city with no gate writes none and decodes with a null gate', () {
      const noGate = CityStateMessage(
        startPlayers: 1,
        kids: true,
        roadLength: 6,
        tilesBuilt: {},
        tokens: [],
        bolts: {},
        roadworks: false,
      );
      expect(_payload(noGate).containsKey('gate'), isFalse);
      final decoded = _codec.decode(_codec.encode(noGate)) as CityStateMessage;
      expect(decoded.gate, isNull);
      expect(decoded, noGate);
    });

    test('the night\'s own Bolts values round-trip', () {
      const withRules = CityStateMessage(
        startPlayers: 2,
        kids: false,
        roadLength: 6,
        tilesBuilt: {},
        tokens: [],
        bolts: {},
        roadworks: false,
        tileCost: 4,
        placeBolts: [5, 3, 2, 1],
        saveBonus: 3,
      );
      final decoded = _codec.decode(_codec.encode(withRules)) as CityStateMessage;
      expect(decoded.tileCost, 4);
      expect(decoded.placeBolts, [5, 3, 2, 1]);
      expect(decoded.saveBonus, 3);
      expect(decoded, withRules);
    });

    test('an old host\'s city without the new keys decodes with three nulls', () {
      final decoded = _codec.decode(_frame('city', _cityJson())) as CityStateMessage;
      expect(decoded.tileCost, isNull);
      expect(decoded.placeBolts, isNull);
      expect(decoded.saveBonus, isNull);
    });

    test('wrong-typed Bolts values decode to null fields and the message still decodes', () {
      final decoded = _codec.decode(
        _frame('city', {
          ..._cityJson(),
          'tileCost': 'four',
          'placeBolts': [5, 'x', 2],
          'saveBonus': 2.5,
        }),
      ) as CityStateMessage?;
      expect(decoded, isNotNull);
      expect(decoded!.tileCost, isNull);
      expect(decoded.placeBolts, isNull);
      expect(decoded.saveBonus, isNull);
      expect(decoded.startPlayers, 2);
      final notAList = _codec.decode(_frame('city', {..._cityJson(), 'placeBolts': 7})) as CityStateMessage?;
      expect(notAList, isNotNull);
      expect(notAList!.placeBolts, isNull);
    });

    test('a city with null Bolts values omits the keys', () {
      final payload = _payload(_city);
      expect(payload.containsKey('tileCost'), isFalse);
      expect(payload.containsKey('placeBolts'), isFalse);
      expect(payload.containsKey('saveBonus'), isFalse);
    });

    test('an explicit null gate decodes like a missing one', () {
      final decoded = _codec.decode(_frame('city', {..._cityJson(), 'gate': null})) as CityStateMessage;
      expect(decoded.gate, isNull);
    });

    test('eight players fit and the message stays small', () {
      final ids = [for (var i = 1; i <= 8; i++) 'phone-$i'];
      final big = CityStateMessage(
        startPlayers: 8,
        kids: false,
        roadLength: 12,
        tilesBuilt: {for (final id in ids) 'road-$id': 3},
        tokens: [
          for (final id in ids) CityTokenState(playerId: id, roadId: 'road-$id', tilePosition: 4, absent: false),
        ],
        bolts: {for (final id in ids) id: 99},
        roadworks: false,
      );
      expect(_codec.decode(_codec.encode(big)), big);
      expect(utf8.encode(_codec.encode(big)).length, lessThan(2048));
    });

    final bad = <String, Map<String, Object?>>{
      'startPlayers a string': {..._cityJson(), 'startPlayers': 'two'},
      'startPlayers 0': {..._cityJson(), 'startPlayers': 0},
      'startPlayers 9': {..._cityJson(), 'startPlayers': 9},
      'kids missing': Map<String, Object?>.of(_cityJson())..remove('kids'),
      'roadLength 1': {..._cityJson(), 'roadLength': 1},
      'roadLength 13': {..._cityJson(), 'roadLength': 13},
      'gate a string': {..._cityJson(), 'gate': 'bridge'},
      'gate with no road': {
        ..._cityJson(),
        'gate': {'tileIndex': 3, 'kind': 'brokenBridge', 'open': false},
      },
      'gate open a number': {
        ..._cityJson(),
        'gate': {'roadId': 'r2', 'tileIndex': 3, 'kind': 'brokenBridge', 'open': 1},
      },
      'tokens a map': {..._cityJson(), 'tokens': <String, Object?>{}},
      'tokens with a string in it': {
        ..._cityJson(),
        'tokens': ['a'],
      },
      'a token with no road': {
        ..._cityJson(),
        'tokens': [
          {'playerId': 'a', 'tilePosition': 0, 'absent': false},
        ],
      },
      'a token position negative': {
        ..._cityJson(),
        'tokens': [
          {'playerId': 'a', 'roadId': 'r1', 'tilePosition': -1, 'absent': false},
        ],
      },
      'nine tokens': {
        ..._cityJson(),
        'tokens': [
          for (var i = 0; i < 9; i++) {'playerId': 'p$i', 'roadId': 'r$i', 'tilePosition': 0, 'absent': false},
        ],
      },
      'bolts a list': {..._cityJson(), 'bolts': <Object?>[]},
      'a bolts count a string': {
        ..._cityJson(),
        'bolts': {'a': 'x'},
      },
      'a bolts count above 9999': {
        ..._cityJson(),
        'bolts': {'a': 10000},
      },
      'tilesBuilt a string count': {
        ..._cityJson(),
        'tilesBuilt': {'r1': 'x'},
      },
      'tilesBuilt a list': {..._cityJson(), 'tilesBuilt': <Object?>[]},
      'roadworks a string': {..._cityJson(), 'roadworks': 'yes'},
    };
    for (final MapEntry(:key, :value) in bad.entries) {
      test('a city with $key decodes to null and does not throw', () {
        expect(_codec.decode(_frame('city', value)), isNull);
      });
    }

    test('an unknown key is ignored', () {
      expect(_codec.decode(_frame('city', {..._cityJson(), 'x': 1})), _city);
    });
  });
}
