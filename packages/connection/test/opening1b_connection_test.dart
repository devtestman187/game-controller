import 'dart:async';
import 'dart:convert';

import 'package:connection/connection.dart';
import 'package:protocol/protocol.dart';
import 'package:test/test.dart';

import 'fake_host.dart';
import 'helpers.dart';
import 'wire_phone.dart';

const _codec = MessageCodec();

const _cards = [ChoiceCard(id: 'save', title: 'Save'), ChoiceCard(id: 'build', title: 'Build', cost: 3, maxCount: 3)];

const _shop = ChoiceShop(bolts: 7, tilesBuilt: 2, roadLength: 6, tokenIndex: 1, nextTileGated: true);

const _opening = OpeningMessage(active: true, seat: 1, players: 3, price: 3, games: 5);

const _city = CityStateMessage(
  startPlayers: 2,
  kids: false,
  roadLength: 6,
  tilesBuilt: {'a': 0},
  tokens: [CityTokenState(playerId: 'p1', roadId: 'a', tilePosition: 0, absent: false)],
  bolts: {'p1': 3},
  roadworks: false,
);

const _newCaps = [Capability.choices, Capability.opening, Capability.city];

String _frame(String type, Map<String, Object?> payload) => jsonEncode({'v': protocolVersion, 't': type, ...payload});

/// A scripted host that pairs the phone at once; it writes the channel it paired on into [channels].
Future<FakeHost> _pairingHost(TestTransport transport, List<MessageChannel> channels, List<String> capabilities) async {
  final host = await FakeHost.start(transport);
  host.onChannel = (channel) => channel.incoming.listen((data) {
    final message = _codec.decode(data);
    switch (message) {
      case HelloMessage():
        channel.send(
          _codec.encode(
            WelcomeMessage(hostId: 'tv-1', hostName: 'Test TV', appVersion: 'test', capabilities: capabilities),
          ),
        );
      case PairRequestMessage():
        channels.add(channel);
        channel.send(_codec.encode(const PairResultMessage.accepted(token: 'token')));
      case PingMessage():
        channel.send(_codec.encode(PongMessage.answering(message)));
      default:
    }
  });
  return host;
}

void main() {
  for (final t in TestTransport.values) {
    group(t.name, () {
      test('the opening and the city go only to a phone that lists them; the shop rides for any phone', () async {
        final server = await startHost(t, capabilities: _newCaps);
        final newer = await WirePhone.open(
          server,
          t,
          controllerId: 'new',
          capabilities: _newCaps,
          code: server.pairingCode,
        );
        final older = await WirePhone.open(
          server,
          t,
          controllerId: 'old',
          capabilities: const [Capability.choices],
          code: server.pairingCode,
        );
        final bare = await WirePhone.open(server, t, controllerId: 'bare', code: server.pairingCode);

        expect(server.send('new', _opening), isTrue);
        expect(server.send('new', _city), isTrue);
        expect(server.send('old', _opening), isFalse, reason: 'it did not list opening');
        expect(server.send('old', _city), isFalse, reason: 'it did not list city');
        expect(server.send('bare', _city), isFalse);
        expect(server.sendToAll(_city), 1, reason: 'only one phone lists city');
        for (final phone in [newer, older, bare]) {
          await phone.drain();
        }

        expect(newer.fromHost.whereType<OpeningMessage>().single, _opening);
        expect(newer.fromHost.whereType<CityStateMessage>(), hasLength(2));
        expect(older.fromHost.whereType<OpeningMessage>(), isEmpty);
        expect(older.fromHost.whereType<CityStateMessage>(), isEmpty);
        expect(bare.fromHost.whereType<CityStateMessage>(), isEmpty);
      });

      test('a phone that sends an opening or a city message is closed as for any host-only message', () async {
        final server = await startHost(t, capabilities: _newCaps);
        final phone = await WirePhone.open(
          server,
          t,
          controllerId: 'new',
          capabilities: _newCaps,
          code: server.pairingCode,
        );
        phone.send(_opening);
        await hostUntil(server, (h) => stateOf(h, 'new') != ControllerState.connected);
      });

      test(
        'a round writes the shop its setup gives, to every phone that takes the round, and again on a rejoin',
        () async {
          final server = await startHost(t, capabilities: _newCaps);
          final shopFor = <String, ChoiceShop?>{'new': _shop, 'old': _shop, 'plain': null};
          final newer = await WirePhone.open(
            server,
            t,
            controllerId: 'new',
            capabilities: _newCaps,
            code: server.pairingCode,
          );
          final older = await WirePhone.open(
            server,
            t,
            controllerId: 'old',
            capabilities: const [Capability.choices],
            code: server.pairingCode,
          );
          final round = ChoiceRound(
            server: server,
            players: const ['new', 'old'],
            setup: ChoiceRoundSetup(
              round: 4,
              title: 'Shop',
              cardsFor: (_) => _cards,
              shopFor: (id) => shopFor[id],
              defaultId: 'save',
            ),
            timing: ChoiceTiming(
              duration: const Duration(seconds: 30),
              grace: const Duration(seconds: 30),
              nowMs: () => 0,
            ),
          );
          addTearDown(round.dispose);
          round.start();
          await newer.drain();
          await older.drain();

          expect(newer.fromHost.whereType<ChoicesMessage>().single.shop, _shop);
          expect(
            older.fromHost.whereType<ChoicesMessage>().single.shop,
            _shop,
            reason: 'the shop key rides for any phone',
          );

          newer.send(const ChoicePickMessage(round: 4, pick: 'build', count: 2, locked: true));
          await newer.drain();
          server.dropAllConnections();
          await hostUntil(server, (h) => stateOf(h, 'new') == ControllerState.disconnected);
          final back = await WirePhone.open(
            server,
            t,
            controllerId: 'new',
            capabilities: _newCaps,
            code: server.pairingCode,
          );
          await hostUntil(server, (h) => stateOf(h, 'new') == ControllerState.connected);
          await back.drain();

          final resent = back.fromHost.whereType<ChoicesMessage>().single;
          expect(resent.shop, _shop, reason: 'a resend after a rejoin carries the shop');
          expect(resent.picked, 'build');
          expect(resent.locked, isTrue);
        },
      );

      test('a round with no shopFor writes no shop key', () async {
        final server = await startHost(t);
        final phone = await WirePhone.open(
          server,
          t,
          controllerId: 'p',
          capabilities: const [Capability.choices],
          code: server.pairingCode,
        );
        final round = ChoiceRound(
          server: server,
          players: const ['p'],
          setup: ChoiceRoundSetup(round: 1, title: 'Shop', cardsFor: (_) => _cards, defaultId: 'save'),
          timing: ChoiceTiming(
            duration: const Duration(seconds: 30),
            grace: const Duration(seconds: 30),
            nowMs: () => 0,
          ),
        );
        addTearDown(round.dispose);
        round.start();
        await phone.drain();
        expect(phone.fromHost.whereType<ChoicesMessage>().single.shop, isNull);
        expect(phone.fromHost.whereType<ChoicesMessage>().single.toPayload().containsKey('shop'), isFalse);
      });

      test('a real client routes the opening and the city, and drops them without the capability', () async {
        final channels = <MessageChannel>[];
        final host = await _pairingHost(t, channels, _newCaps);
        final client = newClient(t, connector: host, capabilities: _newCaps);
        final plain = newClient(t, id: 'phone-2', connector: host, capabilities: const [Capability.choices]);
        final openings = <OpeningMessage>[];
        final cities = <CityStateMessage>[];
        final plainOpenings = <OpeningMessage>[];
        final subs = [
          client.openings.listen(openings.add),
          client.cities.listen(cities.add),
          plain.openings.listen(plainOpenings.add),
        ];
        addTearDown(() => Future.wait(subs.map((s) => s.cancel())));

        client.connect(host.address, code: '0000');
        await clientStatus(client, ClientStatus.connected);
        plain.connect(host.address, code: '0000');
        await clientStatus(plain, ClientStatus.connected);
        for (final channel in channels) {
          channel.send(_codec.encode(_opening));
          channel.send(_codec.encode(_city));
        }
        await clientUntil(client, (_) => openings.isNotEmpty && cities.isNotEmpty);

        expect(openings.single, _opening);
        expect(cities.single.tokens.single.playerId, 'p1');
        expect(plainOpenings, isEmpty, reason: 'a phone that did not list opening is handed none');
      });

      test('a malformed shop, opening or city keeps a real client connected and handed nothing', () async {
        final channels = <MessageChannel>[];
        final host = await _pairingHost(t, channels, _newCaps);
        final client = newClient(t, connector: host, capabilities: _newCaps);
        final seen = <Object>[];
        final subs = [
          client.openings.listen(seen.add),
          client.cities.listen(seen.add),
          client.choices.listen(seen.add),
        ];
        addTearDown(() => Future.wait(subs.map((s) => s.cancel())));
        client.connect(host.address, code: '0000');
        await clientStatus(client, ClientStatus.connected);

        final channel = channels.single;
        channel.send(_frame('opening', {'active': true, 'seat': 99, 'players': 4, 'price': 3, 'games': 5}));
        channel.send(_frame('opening', {'active': 'yes'}));
        channel.send(_frame('city', {'startPlayers': 'two', 'kids': false}));
        channel.send(_frame('city', {'startPlayers': 2, 'tokens': <String, Object?>{}}));
        channel.send(
          _frame('choices', {
            'round': 1,
            'title': 'Shop',
            'cards': [for (final c in _cards) c.toJson()],
            'endsInMs': 5000,
            'shop': {'bolts': 'seven', 'roadLength': 99},
          }),
        );
        await clientUntil(client, (_) => seen.isNotEmpty);

        expect(seen.whereType<OpeningMessage>(), isEmpty);
        expect(seen.whereType<CityStateMessage>(), isEmpty);
        final choices = seen.whereType<ChoicesMessage>().single;
        expect(choices.cards, hasLength(_cards.length), reason: 'the round arrives whole');
        expect(choices.shop, isNull, reason: 'the bad shop is absent');
        expect(client.snapshot.status, ClientStatus.connected, reason: 'the link stays up');
      });
    });
  }
}
