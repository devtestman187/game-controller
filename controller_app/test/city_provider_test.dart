import 'package:connection/connection.dart';
import 'package:controller/src/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol/protocol.dart';

import 'support/fakes.dart';
import 'support/joined.dart';
import 'support/pump_app.dart';

/// The roads of the first four seats, as the board names them.
const _roads = {'a': 'cog-hill', 'b': 'candy-harbour', 'c': 'pepper-park', 'd': 'lantern-ridge'};

CityStateMessage _city({int players = 2, Map<String, int>? bolts, CityGateState? gate, int built = 0}) {
  final ids = ['a', 'b', 'c', 'd'].take(players).toList();
  return CityStateMessage(
    startPlayers: players,
    kids: false,
    roadLength: 6,
    gate: gate,
    tilesBuilt: {for (final id in ids) _roads[id]!: built},
    tokens: [for (final id in ids) CityTokenState(playerId: id, roadId: _roads[id]!, tilePosition: 0, absent: false)],
    bolts: bolts ?? {for (final id in ids) id: 3},
    roadworks: false,
  );
}

const _shop = ChoiceShop(bolts: 7, tilesBuilt: 2, roadLength: 6, tokenIndex: 1);

const _cards = [ChoiceCard(id: 'build', title: 'Build', cost: 3, maxCount: 3), ChoiceCard(id: 'save', title: 'Save')];

ChoicesMessage _round({ChoiceShop? shop = _shop, int round = 1, String? picked, int count = 1, bool locked = false}) =>
    ChoicesMessage(
      round: round,
      title: 'Shop',
      cards: _cards,
      endsInMs: 20000,
      picked: picked,
      pickedCount: count,
      locked: locked,
      shop: shop,
    );

/// What a joined phone holds of the city and when the map shop applies (opening1b B3; OB5, OB7, OB9 and OB13 on the
/// phone's side). The host's side is in party_host's test/systest/opening1b_*_test.dart.
void main() {
  late FakeClient client;
  late ProviderContainer container;

  Future<void> flush() => Future<void>.delayed(Duration.zero);

  setUp(() async {
    client = FakeClient();
    container = ProviderContainer(overrides: [clientProvider.overrideWithValue(client)]);
    container
      ..read(cityProvider)
      ..read(choicesProvider)
      ..read(mapShopProvider);
    client.emit(connected);
    await flush();
  });

  tearDown(() async {
    container.dispose();
    await client.dispose();
  });

  Future<void> sendCity([CityStateMessage? city]) async {
    client.city(city ?? _city());
    await flush();
  }

  Future<void> sendRound([ChoicesMessage? round]) async {
    client.choicesRound(round ?? _round());
    await flush();
  }

  group('the city state', () {
    test('none is held before the host sends one', () {
      expect(container.read(cityProvider), isNull);
    });

    test('each city message sets the snapshot, and the next one replaces it', () async {
      await sendCity();
      final first = container.read(cityProvider)!;
      expect(first.tokens.map((t) => t.playerId), ['a', 'b']);
      expect(first.tilesBuilt['cog-hill'], 0);

      await sendCity(_city(players: 3));
      final second = container.read(cityProvider)!;
      expect(second, isNot(same(first)));
      expect(second.tokens.map((t) => t.playerId), ['a', 'b', 'c']);
    });

    test(
      'a city that cannot be a snapshot (its road length does not fit its rules) leaves none, not the old one',
      () async {
        await sendCity();
        expect(container.read(cityProvider), isNotNull);
        client.city(
          const CityStateMessage(
            startPlayers: 2,
            kids: false,
            roadLength: 11,
            tilesBuilt: {},
            tokens: [],
            bolts: {},
            roadworks: false,
          ),
        );
        await flush();
        expect(container.read(cityProvider), isNull, reason: 'a stale city never stands in for a new one');
      },
    );

    test('a dropped link clears it', () async {
      await sendCity();
      client.emit(const ClientSnapshot(status: ClientStatus.idle));
      await flush();
      expect(container.read(cityProvider), isNull);
    });

    test('the host going away clears it', () async {
      await sendCity();
      client.hostAway(30);
      await flush();
      expect(container.read(cityProvider), isNull);
    });

    test('the night\'s end clears it', () async {
      await sendCity();
      client.nightEnd(const NightEndMessage(awards: [], standings: []));
      await flush();
      expect(container.read(cityProvider), isNull);
    });

    test('a choices message, an opening message or a view start does not clear it', () async {
      await sendCity();
      await sendRound();
      client.opening(const OpeningMessage(active: true, seat: 0, players: 2, price: 3, games: 5));
      await flush();
      expect(container.read(cityProvider), isNotNull, reason: 'the city goes before the choices it belongs to');
      client.viewStart(arenaStart());
      await flush();
      expect(container.read(cityProvider), isNotNull, reason: 'a game starting does not end the night');
    });
  });

  group('when the map shop applies', () {
    test('OB5: with the shop block and the city it carries the seat\'s Bolts, the Build price and the city', () async {
      await sendCity();
      await sendRound();
      final shop = container.read(mapShopProvider);
      expect(shop, isNotNull);
      expect(shop!.shop.bolts, 7);
      expect(shop.choices.message.cards.firstWhere((c) => c.id == 'build').cost, 3, reason: 'the Build price');
      expect(shop.city.tokens, hasLength(2));
    });

    test('OB5: Build 2 then Lock in reaches the host as one pick of two, locked', () async {
      await sendCity();
      await sendRound();
      final choices = container.read(choicesProvider.notifier)
        ..pick('build')
        ..step('build', 1)
        ..lock();
      expect(choices, isNotNull);
      final sent = client.choicePicks.last;
      expect((sent.round, sent.pick, sent.count, sent.locked), (1, 'build', 2, true));
      expect(container.read(mapShopProvider), isNotNull, reason: 'locking in keeps the map shop up');
    });

    test('a gated next tile is passed on, so the rail can show Open gate and Roadworks', () async {
      await sendCity();
      await sendRound(
        _round(shop: const ChoiceShop(bolts: 7, tilesBuilt: 2, roadLength: 6, tokenIndex: 1, nextTileGated: true)),
      );
      expect(container.read(mapShopProvider)!.shop.nextTileGated, isTrue);
    });

    test('F2: a shop block with no city state falls back to the plain screen (no map shop)', () async {
      await sendRound();
      expect(container.read(choicesProvider), isNotNull, reason: 'the round is there for the plain list');
      expect(container.read(mapShopProvider), isNull, reason: 'a shop but no city');
    });

    test('a city with no shop block (a round of plain cards, the gate pick) is no map shop', () async {
      await sendCity();
      await sendRound(_round(shop: null));
      expect(container.read(mapShopProvider), isNull);
    });

    test('the map shop goes with the round: its end and its hold clear it with the choices', () async {
      await sendCity();
      await sendRound();
      client.choicesEnd(const ChoicesEndMessage(round: 1, result: 'save', count: 1, byDefault: false));
      await flush();
      expect(container.read(mapShopProvider), isNotNull, reason: 'the result is held for a moment');
      client.emit(const ClientSnapshot(status: ClientStatus.idle));
      await flush();
      expect(container.read(mapShopProvider), isNull);
    });

    test('OB13: a city of an earlier stop is not used with a new shop block after the link dropped', () async {
      await sendCity(_city(built: 1));
      client.emit(const ClientSnapshot(status: ClientStatus.idle));
      await flush();
      client.emit(connected);
      await flush();
      await sendRound();
      expect(container.read(mapShopProvider), isNull, reason: 'the host has not sent the city again');
      await sendCity(_city(built: 2));
      expect(container.read(mapShopProvider)!.city.tilesBuilt['cog-hill'], 2, reason: 'the new city is the one used');
    });

    test('OB13: a city of an earlier night is not used after the night end', () async {
      await sendCity();
      client.nightEnd(const NightEndMessage(awards: [], standings: []));
      await flush();
      await sendRound(_round(round: 9));
      expect(container.read(mapShopProvider), isNull);
    });

    test(
      'OB13: a gate placed after the stop started arrives with the build round\'s city and replaces the old one',
      () async {
        await sendCity();
        const gate = CityGateState(roadId: 'cog-hill', tileIndex: 2, kind: 'riverFerry', open: false);
        await sendCity(_city(gate: gate));
        await sendRound();
        expect(container.read(cityProvider)!.board.gate, isNotNull, reason: 'the map the shop shows has the gate');
      },
    );

    test(
      'OB7: a phone that returns mid-stop and is sent the city then the choices again shows its pick and lock',
      () async {
        await sendCity();
        await sendRound(_round(picked: 'build', count: 2));
        client.emit(const ClientSnapshot(status: ClientStatus.idle));
        await flush();
        expect(container.read(mapShopProvider), isNull, reason: 'dropped');
        client.emit(connected);
        await flush();
        await sendCity();
        await sendRound(_round(picked: 'build', count: 2, locked: true));
        final shop = container.read(mapShopProvider)!;
        expect((shop.choices.picked, shop.choices.count, shop.choices.locked), ('build', 2, true));
        expect(shop.shop.bolts, 7);
      },
    );

    test('OB9: a late joiner\'s city carries its token, and the map shop draws it', () async {
      await sendCity(_city(players: 3));
      await sendRound();
      final tokens = container.read(mapShopProvider)!.city.tokens.map((t) => t.playerId);
      expect(tokens, contains('c'), reason: 'the joiner\'s token is on the map');
    });
  });
}
