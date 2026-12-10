import 'dart:convert';

import 'package:protocol/protocol.dart';
import 'package:test/test.dart';

const _codec = MessageCodec();

void main() {
  group('OpeningSkipMessage', () {
    test('is written as the openingSkip type with no fields beyond the envelope', () {
      final json = jsonDecode(_codec.encode(const OpeningSkipMessage())) as Map<String, Object?>;

      expect(json, {'v': protocolVersion, 't': 'openingSkip'});
      expect(OpeningSkipMessage.wireType, 'openingSkip');
    });

    test('round trips', () {
      final decoded = _codec.decode(_codec.encode(const OpeningSkipMessage()));

      expect(decoded, isA<OpeningSkipMessage>());
      expect(decoded, const OpeningSkipMessage());
    });

    test('an unknown extra field is ignored', () {
      final frame = jsonEncode({'v': protocolVersion, 't': 'openingSkip', 'card': 3, 'note': 'later'});

      expect(_codec.decode(frame), const OpeningSkipMessage());
    });

    test('a frame with no fields beyond the envelope decodes', () {
      expect(_codec.decode('{"v":$protocolVersion,"t":"openingSkip"}'), const OpeningSkipMessage());
    });
  });
}
