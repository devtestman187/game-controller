/// The Dart end of the TV's loopback feed: a WebSocket on 127.0.0.1 that one Godot renderer connects to.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';
import 'dart:math';

import 'feed_codec.dart';

/// Close code: the first frame was not a hello with the right token, or no hello came in time.
const int feedCloseBadHello = 4001;

/// Close code: another client is already connected.
const int feedCloseBusy = 4009;

/// Close code for a normal shutdown by the host.
const int _closeNormal = 1000;

/// A loopback WebSocket that one Godot client at a time may connect to.
///
/// The client's first frame must be a [GodotHello] with [token]; otherwise it is closed with [feedCloseBadHello].
/// A second client while one is connected is closed with [feedCloseBusy]. The host stays the authority: this server
/// only carries [FeedMessage]s out and [GodotMessage]s in.
final class FeedServer {
  FeedServer._(this._http, this.token, this._helloTimeout);

  final HttpServer _http;
  final Duration _helloTimeout;

  /// 32 lowercase hex characters. Godot gets it through the intent extras.
  final String token;

  final StreamController<GodotMessage> _messages = StreamController<GodotMessage>.broadcast();
  final StreamController<bool> _connected = StreamController<bool>.broadcast();
  final Set<WebSocket> _open = <WebSocket>{};
  WebSocket? _client;
  bool _closed = false;

  /// Binds 127.0.0.1 on [port] (0: a free one). [token] is used as given; without it a new one is made, with [random]
  /// as its source (the default is a secure random source). A port already in use throws a [SocketException].
  /// A client that does not send a good hello within [helloTimeout] is closed.
  static Future<FeedServer> start({
    Random? random,
    Duration helloTimeout = const Duration(seconds: 2),
    int port = 0,
    String? token,
  }) async {
    final http = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
    final server = FeedServer._(http, token ?? _newToken(random ?? Random.secure()), helloTimeout);
    http.listen(server._onRequest, onError: (Object _) {});
    return server;
  }

  /// The port Godot connects to.
  int get port => _http.port;

  /// Whether a client has said a good hello and is still connected.
  bool get isConnected => _client != null;

  /// Messages from the connected client, after its hello. Broadcast: events are not kept for a late listener.
  Stream<GodotMessage> get messages => _messages.stream;

  /// True when a client says a good hello; false when that client closes.
  Stream<bool> get connected => _connected.stream;

  /// Sends [message] to the connected client. Does nothing when no client is connected.
  void send(FeedMessage message) {
    _client?.add(jsonEncode(message.toJson()));
  }

  /// Closes the client, if any, and stops listening.
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    if (_client != null) {
      _client = null;
      _connected.add(false);
    }
    for (final socket in _open.toList()) {
      _shut(socket, _closeNormal);
    }
    _open.clear();
    await _connected.close();
    await _messages.close();
    await _http.close(force: true);
  }

  Future<void> _onRequest(HttpRequest request) async {
    if (_closed || !WebSocketTransformer.isUpgradeRequest(request)) {
      request.response.statusCode = HttpStatus.notFound;
      await request.response.close();
      return;
    }
    final WebSocket socket;
    try {
      socket = await WebSocketTransformer.upgrade(request);
    } on Exception {
      return;
    }
    _open.add(socket);
    _admit(socket);
  }

  void _admit(WebSocket socket) {
    var accepted = false;
    final timer = Timer(_helloTimeout, () {
      if (!accepted) _shut(socket, feedCloseBadHello);
    });
    socket.listen(
      (Object? data) {
        if (accepted) {
          final message = data is String ? decodeGodot(data) : null;
          if (message == null) developer.log('ignored a frame it could not read', name: 'godot_feed');
          if (message != null && !_closed) _messages.add(message);
          return;
        }
        final hello = data is String ? decodeGodot(data) : null;
        timer.cancel();
        if (hello is! GodotHello || hello.token != token) {
          _shut(socket, feedCloseBadHello);
          return;
        }
        if (_client != null || _closed) {
          _shut(socket, feedCloseBusy);
          return;
        }
        accepted = true;
        _client = socket;
        _connected.add(true);
      },
      onDone: () {
        timer.cancel();
        _open.remove(socket);
        if (identical(_client, socket)) {
          _client = null;
          if (!_closed) _connected.add(false);
        }
      },
      onError: (Object _) {},
    );
    if (_client != null) {
      timer.cancel();
      _shut(socket, feedCloseBusy);
    }
  }

  static void _shut(WebSocket socket, int code) {
    socket.close(code).ignore();
  }

  static String _newToken(Random random) {
    final buffer = StringBuffer();
    for (var i = 0; i < 16; i++) {
      buffer.write(random.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buffer.toString();
  }
}
