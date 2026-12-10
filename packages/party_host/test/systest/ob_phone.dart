import 'dart:async';

import 'package:connection/connection.dart';
import 'package:protocol/protocol.dart';

import 'systest_support.dart';

/// A phone for the opening1b cases: raw frames over the real WebSocket, listing exactly the capabilities the case
/// names, recording every message the host sends it. It pairs with the host's code, and [reconnect] is the same
/// controller coming back after [drop].
final class ObPhone {
  ObPhone._(this.id, this._t, this.capabilities);

  static const _codec = MessageCodec();

  /// The controller (and player) id.
  final String id;

  /// What the phone lists in its hello.
  final List<String> capabilities;
  final Systest _t;
  MessageChannel? _channel;
  bool _isPaired = false;

  /// Every message the host sent over every connection of this phone, oldest first.
  final received = <Message>[];

  /// Connects a new phone [id] listing [capabilities] and returns once the host lists it as present.
  static Future<ObPhone> join(Systest t, String id, {List<String> capabilities = const [Capability.choices]}) async {
    final phone = ObPhone._(id, t, capabilities);
    await phone.reconnect();
    return phone;
  }

  /// The messages of type [T] received so far.
  List<T> all<T extends Message>() => received.whereType<T>().toList();

  /// The latest message of type [T], or null.
  T? last<T extends Message>() => all<T>().lastOrNull;

  /// The latest message of type [T] that arrived before [message], or null: the order the phone saw them in.
  T? lastBefore<T extends Message>(Message message) {
    final at = received.indexWhere((m) => identical(m, message));
    return received.take(at < 0 ? received.length : at).whereType<T>().lastOrNull;
  }

  /// Forgets what was received so far.
  void forget() => received.clear();

  /// Whether the phone is connected and paired.
  bool get isUp => _isPaired;

  /// Votes [pick] ([count] of it) for [round] and locks it, as a tap on the card and Lock in does.
  void pick(int round, String pick, {int count = 1, bool locked = true}) =>
      _send(ChoicePickMessage(round: round, pick: pick, count: count, locked: locked));

  /// Sends the opening's Next as a raw frame, as a phone's Next button does.
  void sendOpeningNext() => _send(const OpeningNextMessage());

  /// Sends the opening's Skip as a raw frame, as a phone's Skip button does.
  void sendOpeningSkip() => _send(const OpeningSkipMessage());

  /// Cuts the connection as a dropped network does.
  Future<void> drop() async {
    final channel = _channel;
    _isPaired = false;
    _channel = null;
    if (channel == null) return;
    unawaited(channel.close(CloseCodes.goingAway, 'dropped'));
    await _t.until(() => _t.host.players.any((p) => p.id == id && p.away));
  }

  /// Connects (again) with the host's pairing code and waits until the host lists the phone as present.
  Future<void> reconnect() async {
    final connector = WebSocketConnector(connectTimeout: const Duration(seconds: 1));
    unawaited(
      connector.open(_t.address, isCancelled: () => false).then((channel) {
        _channel = channel;
        channel.incoming.listen(_onFrame);
        _send(
          HelloMessage(
            controllerId: id,
            name: 'Phone $id',
            platform: 'android',
            appVersion: 'test',
            capabilities: capabilities,
          ),
        );
      }),
    );
    await _t.until(() => _isPaired && _t.host.players.any((p) => p.id == id && !p.away));
  }

  void _send(Message message) => _channel?.send(_codec.encode(message));

  void _onFrame(String frame) {
    final message = _codec.decode(frame);
    if (message == null) return;
    received.add(message);
    switch (message) {
      case WelcomeMessage():
        _send(PairRequestMessage(code: _t.server.pairingCode));
      case PairResultMessage():
        _isPaired = message.ok;
      case PingMessage():
        _send(PongMessage.answering(message));
      default:
    }
  }
}
