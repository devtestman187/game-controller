import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/godot/feed_codec.dart';
import 'package:party_host/src/godot/feed_server.dart';

/// A test client. It listens to its own stream, so the server's close frame is read: [closeCode] completes when the
/// server closes the socket. (WebSocket.done completes on the client's own close, so it is not used.)
final class _Peer {
  _Peer._(this.socket, void Function(Object? frame) onFrame) {
    socket.listen(onFrame, onError: (Object _) {}, onDone: () => _closed.complete(socket.closeCode ?? 0));
  }

  static Future<_Peer> connect(FeedServer server, {void Function(Object? frame)? onFrame}) async {
    return _Peer._(await WebSocket.connect('ws://127.0.0.1:${server.port}/feed'), onFrame ?? (Object? _) {});
  }

  final WebSocket socket;
  final Completer<int> _closed = Completer<int>();

  Future<int> get closeCode => _closed.future;

  void say(GodotMessage message) => socket.add(jsonEncode(message.toJson()));
}

void main() {
  test('the token is 32 lowercase hex characters and the port is a real one', () async {
    final server = await FeedServer.start();
    addTearDown(server.close);
    expect(RegExp(r'^[0-9a-f]{32}$').hasMatch(server.token), isTrue);
    expect(server.port, greaterThan(0));
    expect(server.isConnected, isFalse);
  });

  test('a wrong token is closed with 4001 and emits no message', () async {
    final server = await FeedServer.start();
    addTearDown(server.close);
    final received = <GodotMessage>[];
    server.messages.listen(received.add);

    final client = await _Peer.connect(server);
    client.say(const GodotHello(token: 'not-the-token'));

    expect(await client.closeCode, 4001);
    expect(received, isEmpty);
    expect(server.isConnected, isFalse);
  });

  test('no hello within the timeout is closed with 4001', () async {
    final server = await FeedServer.start(helloTimeout: const Duration(milliseconds: 50));
    addTearDown(server.close);

    final client = await _Peer.connect(server);

    expect(await client.closeCode, 4001);
    expect(server.isConnected, isFalse);
  });

  test('the right token connects, and the client\'s messages arrive on messages', () async {
    final server = await FeedServer.start(random: Random(7));
    addTearDown(server.close);
    final states = server.connected.take(2).toList();
    final firstMessage = server.messages.first;

    final client = await _Peer.connect(server);
    client.say(GodotHello(token: server.token));
    client.say(const GodotReady());

    expect(await firstMessage, isA<GodotReady>());
    expect(server.isConnected, isTrue);
    await client.socket.close();
    expect(await states, [true, false], reason: 'connected on hello, false when the client closes');
    expect(server.isConnected, isFalse);
  });

  test('a second client while one is connected is closed with 4009', () async {
    final server = await FeedServer.start();
    addTearDown(server.close);

    final first = await _Peer.connect(server);
    first.say(GodotHello(token: server.token));
    await server.connected.firstWhere((connected) => connected);

    final second = await _Peer.connect(server);

    expect(await second.closeCode, 4009);
    expect(server.isConnected, isTrue, reason: 'the first client keeps its place');
  });

  test('send reaches the connected client, and does nothing without one', () async {
    final server = await FeedServer.start();
    addTearDown(server.close);
    server.send(const FeedHide(seq: 1));

    final frame = Completer<String>();
    final client = await _Peer.connect(server, onFrame: (Object? f) => frame.complete(f as String));
    client.say(GodotHello(token: server.token));
    await server.connected.firstWhere((connected) => connected);

    server.send(const FeedShow(seq: 3));
    final text = await frame.future;
    expect(jsonDecode(text), {'v': 1, 't': 'show', 'seq': 3});
    expect(decodeFeed(text)?.toJson(), {'v': 1, 't': 'show', 'seq': 3});
  });

  test('a given port and token are used as given', () async {
    final first = await FeedServer.start();
    final port = first.port;
    await first.close();
    const token = 'a1b2c3d4e5f60718293a4b5c6d7e8f90';
    final server = await FeedServer.start(port: port, token: token);
    addTearDown(server.close);
    expect(server.port, port);
    expect(server.token, token);
  });

  test('a port already in use throws SocketException and leaves its owner alone', () async {
    final taken = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => taken.close(force: true));
    await expectLater(FeedServer.start(port: taken.port), throwsA(isA<SocketException>()));
  });
}
