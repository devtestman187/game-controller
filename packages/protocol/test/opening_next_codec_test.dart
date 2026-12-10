import 'dart:convert';

import 'package:protocol/protocol.dart';
import 'package:test/test.dart';

const _codec = MessageCodec();

void main() {
  group('OpeningNextMessage', () {
    test('is written as the openingNext type with no fields beyond the envelope', () {
      final json = jsonDecode(_codec.encode(const OpeningNextMessage())) as Map<String, Object?>;

      expect(json, {'v': protocolVersion, 't': 'openingNext'});
      expect(OpeningNextMessage.wireType, 'openingNext');
    });

    test('round trips', () {
      final decoded = _codec.decode(_codec.encode(const OpeningNextMessage()));

      expect(decoded, isA<OpeningNextMessage>());
      expect(decoded, const OpeningNextMessage());
    });

    test('an unknown extra field is ignored', () {
      final frame = jsonEncode({'v': protocolVersion, 't': 'openingNext', 'card': 3, 'note': 'later'});

      expect(_codec.decode(frame), const OpeningNextMessage());
    });

    test('a frame with no fields beyond the envelope decodes', () {
      expect(_codec.decode('{"v":$protocolVersion,"t":"openingNext"}'), const OpeningNextMessage());
    });
  });
}
