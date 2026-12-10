import 'dart:async';

import 'package:connection/connection.dart';
import 'package:protocol/protocol.dart';
import 'package:test/test.dart';

import 'fake_host.dart';
import 'helpers.dart';
import 'wire_phone.dart';

const _codec = MessageCodec();

const _openingCap = [Capability.opening];

/// A scripted host that pairs the phone at once; it sends every message the phone sends after the hello into
/// [fromPhone].
Future<FakeHost> _pairingHost(TestTransport transport, StreamController<Message> fromPhone) async {
  final host = await FakeHost.start(transport);
  host.onChannel = (channel) => channel.incoming.listen((data) {
    final message = _codec.decode(data);
    if (message == null) return;
    switch (message) {
      case HelloMessage():
        channel.send(
          _codec.encode(
            const WelcomeMessage(hostId: 'tv-1', hostName: 'Test TV', appVersion: 'test', capabilities: _openingCap),
          ),
        );
      case PairRequestMessage():
        channel.send(_codec.encode(const PairResultMessage.accepted(token: 'token')));
      case PingMessage():
        channel.send(_codec.encode(PongMessage.answering(message)));
      default:
        if (!fromPhone.isClosed) fromPhone.add(message);
    }
  });
  return host;
}

void main() {
  for (final t in TestTransport.values) {
    group(t.name, () {
      test('the host hears the sender id of a seated phone that lists opening, once per Skip', () async {
        final server = await startHost(t, capabilities: _openingCap);
        final ids = <String>[];
        final sub = server.openingSkips.listen(ids.add);
        addTearDown(sub.cancel);
        final phone = await WirePhone.open(
          server,
          t,
          controllerId: 'phone-1',
          capabilities: _openingCap,
          code: server.pairingCode,
        );

        phone.send(const OpeningSkipMessage());
        phone.send(const OpeningSkipMessage());
        await phone.drain();

        expect(ids, ['phone-1', 'phone-1']);
      });

      test('the host hears nothing from a phone that has not paired', () async {
        final server = await startHost(t, capabilities: _openingCap);
        final ids = <String>[];
        final sub = server.openingSkips.listen(ids.add);
        addTearDown(sub.cancel);
        final unseated = await WirePhone.open(server, t, controllerId: 'phone-9', capabilities: _openingCap);
        final seated = await WirePhone.open(
          server,
          t,
          controllerId: 'phone-1',
          capabilities: _openingCap,
          code: server.pairingCode,
        );

        unseated.send(const OpeningSkipMessage());
        await unseated.drain();
        seated.send(const OpeningSkipMessage());
        await seated.drain();

        expect(ids, ['phone-1'], reason: 'only the seated phone is heard');
      });

      test('the host hears nothing from a phone that did not list opening, and keeps it paired', () async {
        final server = await startHost(t, capabilities: _openingCap);
        final ids = <String>[];
        final sub = server.openingSkips.listen(ids.add);
        addTearDown(sub.cancel);
        final older = await WirePhone.open(
          server,
          t,
          controllerId: 'phone-9',
          capabilities: const [Capability.choices],
          code: server.pairingCode,
        );

        older.send(const OpeningSkipMessage());
        // A pong only comes back if the phone is still paired, so the drain shows it was not closed.
        await older.drain();

        expect(ids, isEmpty);
        expect(stateOf(server.snapshot, 'phone-9'), ControllerState.connected);
      });

      test('a Skip does not reach the openingNexts stream', () async {
        final server = await startHost(t, capabilities: _openingCap);
        final nexts = <String>[];
        final sub = server.openingNexts.listen(nexts.add);
        addTearDown(sub.cancel);
        final phone = await WirePhone.open(
          server,
          t,
          controllerId: 'phone-1',
          capabilities: _openingCap,
          code: server.pairingCode,
        );

        phone.send(const OpeningSkipMessage());
        await phone.drain();

        expect(nexts, isEmpty);
      });

      test('a client sends one openingSkip per call while connected', () async {
        final fromPhone = StreamController<Message>.broadcast();
        addTearDown(fromPhone.close);
        final host = await _pairingHost(t, fromPhone);
        final client = newClient(t, connector: host, capabilities: _openingCap);
        final received = <Message>[];
        final sub = fromPhone.stream.listen(received.add);
        addTearDown(sub.cancel);

        client.connect(host.address, code: '0000');
        await clientStatus(client, ClientStatus.connected);
        client.sendOpeningSkip();
        // The stats share goes out on the same channel after the Skip, so once the host has it the Skip is in.
        final marker = fromPhone.stream.firstWhere((m) => m is StatsShareMessage);
        client.setStatsShare(true);
        await marker;

        expect(received.whereType<OpeningSkipMessage>(), hasLength(1));

        client.sendOpeningSkip();
        final second = fromPhone.stream.firstWhere((m) => m is OpeningSkipMessage);
        await second;

        expect(received.whereType<OpeningSkipMessage>(), hasLength(2));
      });

      test('a client that is not connected sends no openingSkip', () async {
        final fromPhone = StreamController<Message>.broadcast();
        addTearDown(fromPhone.close);
        final host = await _pairingHost(t, fromPhone);
        final client = newClient(t, connector: host, capabilities: _openingCap);
        final received = <Message>[];
        final sub = fromPhone.stream.listen(received.add);
        addTearDown(sub.cancel);

        client.sendOpeningSkip();
        client.connect(host.address, code: '0000');
        await clientStatus(client, ClientStatus.connected);
        final marker = fromPhone.stream.firstWhere((m) => m is StatsShareMessage);
        client.setStatsShare(true);
        await marker;

        expect(received.whereType<OpeningSkipMessage>(), isEmpty, reason: 'it was not connected when called');
      });

      test('a client that did not list opening sends no openingSkip', () async {
        final fromPhone = StreamController<Message>.broadcast();
        addTearDown(fromPhone.close);
        final host = await _pairingHost(t, fromPhone);
        final client = newClient(t, connector: host, capabilities: const [Capability.choices]);
        final received = <Message>[];
        final sub = fromPhone.stream.listen(received.add);
        addTearDown(sub.cancel);

        client.connect(host.address, code: '0000');
        await clientStatus(client, ClientStatus.connected);
        client.sendOpeningSkip();
        final marker = fromPhone.stream.firstWhere((m) => m is StatsShareMessage);
        client.setStatsShare(true);
        await marker;

        expect(received.whereType<OpeningSkipMessage>(), isEmpty);
      });
    });
  }
}
