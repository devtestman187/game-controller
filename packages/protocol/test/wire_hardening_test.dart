import 'dart:convert';

import 'package:protocol/protocol.dart';
import 'package:test/test.dart';

/// A message with a wrong-typed or out-of-range field is dropped by the
/// receiver, so the codec's only complaint is a [ProtocolFormatException]:
/// never a TypeError or RangeError that would escape the receive path.
void main() {
  const codec = MessageCodec();

  const types = [
    'choices', 'choice_pick', 'choices_end', 'city', 'layout', 'status', 'haptic', 'players', 'set_character', //
    'input', 'hello', 'welcome', 'pair', 'pair_result', 'ping', 'pong', 'player', 'metrics', 'metrics_ack',
    'rate_ask', 'rating', 'night_end', 'opening', 'stats_share', 'view_start', 'frame', 'view_end', 'host_away',
    'host_back', 'player_away', 'player_back',
  ];
  const keys = [
    'a', 'absent', 'acks', 'active', 'angle', 'appVersion', 'at', 'bolts', 'buttons', 'byDefault', 'c', 'caps', //
    'character', 'circle', 'code', 'color', 'controllerId', 'cost', 'count', 'countOf', 'currency', 'data',
    'default', 'defaultId', 'detail', 'device', 'dx', 'dy', 'enabled', 'end', 'endsInMs', 'event', 'face', 'game',
    'games', 'gate', 'hMm', 'haptics', 'hidden', 'hostId', 'hostName', 'hz', 'i', 'id', 'intensity', 'kids', 'kind',
    'labels', 'locked', 'maxCount', 'mode', 'model', 'modes', 'ms', 'n', 'name', 'nextTileGated', 'of', 'ok', 'open',
    'os', 'outcome', 'paused', 'pick', 'picked', 'pickedCount', 'pl', 'place', 'platform', 'player', 'playerId',
    'players', 'points', 'price', 'progress', 'pts', 'reason', 'result', 'roadId', 'roadLength', 'roadworks', 'robo',
    'role', 'round', 'rounds', 's', 'seat', 'seg', 'sentAt', 'seq', 'shape', 'share', 'shop', 'snd', 'stages',
    'standings', 'startPlayers', 'sv', 'tags', 'text', 'tileIndex', 'tilePosition', 'tilesBuilt', 'time', 'title',
    'tl', 'token', 'tokenIndex', 'tokens', 'ts', 'view', 'w', 'wMm', 'warning', 'winners',
  ];
  // Wrong types and out-of-range numbers, one at a time.
  const junk = <Object?>[
    'text', 5, -1, 1e30, 0.5, true, <Object?>[], <Object?>[1], <Object?>[<Object?>[]], <String, Object?>{},
    <String, Object?>{'a': 1}, <String, Object?>{'a': <Object?>[]}, <Object?>['x', 'y'], //
  ];

  test('no wrong-typed or out-of-range field makes the codec throw anything but ProtocolFormatException', () {
    final escaped = <String>{};
    for (final type in types) {
      for (final key in keys) {
        for (final value in junk) {
          final frame = jsonEncode({'v': protocolVersion, 't': type, key: value});
          try {
            codec.decode(frame);
          } on ProtocolFormatException {
            // The wanted answer.
          } on Object catch (e) {
            escaped.add('$type.$key -> ${e.runtimeType}');
          }
        }
      }
    }
    expect(escaped, isEmpty);
  });

  test('a frame with several wrong fields at once is a ProtocolFormatException, not a crash', () {
    for (final type in types) {
      for (final value in junk) {
        final frame = jsonEncode({'v': protocolVersion, 't': type, for (final k in keys) k: value});
        try {
          codec.decode(frame);
        } on ProtocolFormatException {
          // The wanted answer.
        } on Object catch (e) {
          fail('$type with every field $value threw ${e.runtimeType}');
        }
      }
    }
  });
}
