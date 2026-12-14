import 'dart:convert';

import 'package:protocol/protocol.dart';
import 'package:test/test.dart';

const codec = MessageCodec();

Message? roundTrip(Message m) => codec.decode(codec.encode(m));

void main() {
  group('layout (P5)', () {
    test('labels, hidden buttons and allowed modes round-trip', () {
      final m = GameLayoutMessage(
        modes: ['dpad', 'sticks'],
        defaultMode: 'sticks',
        labels: {ControllerButton.a: 'Pick up', ControllerButton.x: 'Rotate ⟳'},
        hidden: {ControllerButton.b, ControllerButton.lb},
      );
      final back = roundTrip(m) as GameLayoutMessage;
      expect(back, m);
      expect(back.labels[ControllerButton.x], 'Rotate ⟳');
      expect(back.allows('gyro'), isFalse);
      expect(back.allows('sticks'), isTrue);
    });

    test('the standard layout clears everything and allows every mode', () {
      final back = roundTrip(GameLayoutMessage.standard()) as GameLayoutMessage;
      expect(back.isStandard, isTrue);
      expect(back.allows('gyro'), isTrue);
    });

    test('long labels are cut, unknown modes and buttons are ignored', () {
      final frame = jsonEncode({
        'v': protocolVersion,
        't': 'layout',
        'modes': ['dpad', 'hover'],
        'default': 'hover',
        'labels': {'a': 'A label that is much too long', 'zz': 'x'},
        'hidden': ['b', 'paddle'],
      });
      final m = codec.decode(frame) as GameLayoutMessage;
      expect(m.modes, ['dpad']);
      expect(m.defaultMode, isNull);
      expect(m.labels, {ControllerButton.a: 'A label that'});
      expect(m.hidden, {ControllerButton.b});
    });

    test('halves mode and its default round-trip', () {
      final m = GameLayoutMessage(modes: ['halves', 'dpad'], defaultMode: 'halves');
      final back = roundTrip(m) as GameLayoutMessage;
      expect(back.modes, ['halves', 'dpad']);
      expect(back.defaultMode, 'halves');
      expect(back.allows('halves'), isTrue);
    });

    test('a halves list passed through an older filter (no halves) becomes dpad only', () {
      // Local copy of the list an older phone knows: validModes before 'halves' was added.
      const olderValid = ['dpad', 'gyro', 'sticks'];
      final filtered = ['halves', 'dpad'].where(olderValid.contains).toList();
      expect(filtered, ['dpad']);
      final older = olderValid.contains('halves') ? 'halves' : null;
      expect(older, isNull);
    });
  });

  group('status (P6)', () {
    test('text, a turned polygon and progress round-trip', () {
      final m = StatusMessage(
        text: 'Holding: roof',
        shape: const StatusShape.polygon([(-1, 1), (0, -1), (1, 1)], color: 0xFFE53935, angle: 33.333),
        progress: 0.4567,
        warning: true,
      );
      final back = roundTrip(m) as StatusMessage;
      expect(back.text, 'Holding: roof');
      expect(back.shape!.points, [(-1.0, 1.0), (0.0, -1.0), (1.0, 1.0)]);
      expect(back.shape!.angle, 33.33);
      expect(back.progress, 0.46);
      expect(back.warning, isTrue);
    });

    test('ticks round-trip, are clamped to 0-1 and capped at four', () {
      final back = roundTrip(StatusMessage(text: 'Lap 1', ticks: const [0.5, 0.2])) as StatusMessage;
      expect(back.ticks, [0.5, 0.2]);
      final clamped = roundTrip(StatusMessage(ticks: const [1.5, -0.3, 0.25, 0.75, 0.9])) as StatusMessage;
      expect(clamped.ticks, [1.0, 0.0, 0.25, 0.75]);
    });

    test('an empty ticks list is left out of the payload', () {
      final json = jsonDecode(codec.encode(StatusMessage(text: 'Lap 1'))) as Map<String, Object?>;
      expect(json.containsKey('ticks'), isFalse);
    });

    test('an old-style status without ticks decodes with empty ticks', () {
      final frame = jsonEncode({'v': protocolVersion, 't': 'status', 'text': 'Holding: roof', 'progress': 0.5});
      final m = codec.decode(frame) as StatusMessage;
      expect(m.ticks, isEmpty);
      expect(m.text, 'Holding: roof');
    });

    test('a bolt badge round-trips with literal wire keys', () {
      final m = StatusMessage(text: '8th Lap 5/5', badge: const StatusBadge(StatusIcon.bolt, 12));
      final json = jsonDecode(codec.encode(m)) as Map<String, Object?>;
      expect(json['badge'], 'bolt');
      expect(json['badgeCount'], 12);
      final back = roundTrip(m) as StatusMessage;
      expect(back.badge!.icon, StatusIcon.bolt);
      expect(back.badge!.count, 12);
      expect(back.isHidden, isFalse);
    });

    test('a badge count is clamped to 0..999', () {
      expect(const StatusBadge(StatusIcon.bolt, 5000).count, 999);
      expect(const StatusBadge(StatusIcon.bolt, -3).count, 0);
    });

    test('an absent badge decodes to null and stays out of the payload', () {
      final json = jsonDecode(codec.encode(StatusMessage(text: 'Lap 1'))) as Map<String, Object?>;
      expect(json.containsKey('badge'), isFalse);
      expect(json.containsKey('badgeCount'), isFalse);
      final frame = jsonEncode({'v': protocolVersion, 't': 'status', 'text': 'Lap 1'});
      expect((codec.decode(frame) as StatusMessage).badge, isNull);
    });

    test('a wrong-typed badge throws a FormatException', () {
      for (final bad in [
        {'badge': 7, 'badgeCount': 1},
        {'badge': 'bolt', 'badgeCount': 'x'},
        {'badge': 'bolt'},
      ]) {
        expect(() => StatusMessage.fromPayload({'text': 'Lap 1', ...bad}), throwsFormatException, reason: '$bad');
        // The codec wraps it as the protocol's own bad-message error.
        final frame = jsonEncode({'v': protocolVersion, 't': 'status', 'text': 'Lap 1', ...bad});
        expect(() => codec.decode(frame), throwsA(isA<ProtocolFormatException>()), reason: '$bad');
      }
    });

    test('a circle, and an empty status hides the panel', () {
      final c = roundTrip(StatusMessage(shape: const StatusShape.circle(color: 0xFF00FF00))) as StatusMessage;
      expect(c.shape!.circle, isTrue);
      expect((roundTrip(StatusMessage.hidden()) as StatusMessage).isHidden, isTrue);
    });

    test('limits: text length, point count, values clamped', () {
      final frame = jsonEncode({
        'v': protocolVersion,
        't': 'status',
        'text': 'x' * 100,
        'progress': 3,
        'shape': {
          'color': 1,
          'points': [
            for (var i = 0; i < 40; i++) [5, -5],
          ],
        },
      });
      final m = codec.decode(frame) as StatusMessage;
      expect(m.text, hasLength(StatusMessage.maxTextLength));
      expect(m.progress, 1.0);
      expect(m.shape!.points, hasLength(StatusShape.maxPoints));
      expect(m.shape!.points.first, (1.0, -1.0));
      expect(codec.encode(m).length, lessThan(1024));
    });
  });

  test('new haptic events have natural lengths, and old phones still know the v1 four', () {
    for (final e in HapticEvent.values) {
      expect(roundTrip(HapticEventMessage(event: e)), isA<HapticEventMessage>());
      expect(e.defaultDurationMs, greaterThan(0));
    }
    expect(HapticEvent.v1, [HapticEvent.hit, HapticEvent.success, HapticEvent.error, HapticEvent.rumble]);
    expect(
      roundTrip(HapticEventMessage(event: HapticEvent.dropReady)),
      HapticEventMessage(event: HapticEvent.dropReady),
    );
  });
}
