import 'dart:math' as math;
import 'dart:ui' show Color, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart';
import 'package:protocol/protocol.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

import 'rally_paint_recorder.dart';

final _stage = RallyStage.fit(const Size(1920, 1080));

RallyCarView _car(String id, {SlotKind kind = SlotKind.phone}) => RallyCarView(
  id: id,
  x: 6.5,
  y: 3.5,
  heading: 0,
  speed: 3,
  driftTier: 0,
  boostRemaining: 0,
  progress: 3,
  lap: 0,
  kind: kind,
);

ViewContext _ctx({
  Map<String, ({int number, String name})> roster = const {},
  Map<String, PlayerCharacter> characters = const {},
}) => (
  roster: roster,
  playerId: null,
  wholeMatch: false,
  padRects: const [],
  hudRects: const [],
  pxPerMm: 1,
  characters: characters,
);

/// WCAG contrast ratio of two opaque colours, written out here so the test does not lean on the code.
double _contrast(Color a, Color b) {
  double lum(Color c) {
    double lin(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
  }

  final la = lum(a);
  final lb = lum(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  group('rallyCarLookFor: phone cars', () {
    test('a phone car with a choice wears the choice slot and accessory, not the number default', () {
      // Player 1's default would be slot 1 with ears; the choice is slot 4 with a bow.
      final look = rallyCarLookFor(
        car: _car('a'),
        number: 1,
        choice: const PlayerCharacter(colourSlot: 4, accessory: PlayerAccessory.bow),
      );
      expect(look.body, ToyColors.sunny.player(4));
      expect(look.accessory, ToyAccessory.bow);
      expect(look.cpu, isFalse);
    });

    test('a phone car with no choice uses ToyCharacter.forPlayer(number)', () {
      // Number 2 is slot 2 with the antenna, the look's default for player 2.
      final look = rallyCarLookFor(car: _car('b'), number: 2);
      expect(look.body, ToyColors.sunny.player(2));
      expect(look.accessory, ToyAccessory.antenna);
      expect(look.cpu, isFalse);
    });
  });

  group('rallyCarLookFor: CPU cars', () {
    test('a CPU car gets the antenna, the first free slot, and the cpu flag', () {
      // Slot 1 is taken by a phone car, so the CPU car takes slot 2.
      final look = rallyCarLookFor(
        car: _car('c', kind: SlotKind.cpu),
        number: 3,
        usedSlots: const {1},
      );
      expect(look.body, ToyColors.sunny.player(2));
      expect(look.accessory, ToyAccessory.antenna);
      expect(look.cpu, isTrue);
    });

    test('wraps to slot 1 when all six slots are taken', () {
      final look = rallyCarLookFor(
        car: _car('c', kind: SlotKind.cpu),
        number: 7,
        usedSlots: const {1, 2, 3, 4, 5, 6},
      );
      expect(look.body, ToyColors.sunny.player(1));
      expect(look.accessory, ToyAccessory.antenna);
      expect(look.cpu, isTrue);
    });
  });

  group('rallyCarLooks', () {
    test('two CPU cars get two different free slots, in slot order', () {
      final view = RallyView(
        track: RallyTrack.loopA,
        time: 0,
        cars: [
          _car('p'),
          _car('x', kind: SlotKind.cpu),
          _car('y', kind: SlotKind.cpu),
        ],
      );
      // Phone car 'p' is player 1 with no choice, so slot 1 is taken.
      final looks = rallyCarLooks(view, _ctx(roster: const {'p': (number: 1, name: 'P')}));
      expect(looks['x']!.body, ToyColors.sunny.player(2));
      expect(looks['y']!.body, ToyColors.sunny.player(3));
      expect(looks['x']!.body, isNot(looks['y']!.body));
    });

    test('fills every car id, including phone cars with no roster entry', () {
      final view = RallyView(
        track: RallyTrack.loopA,
        time: 0,
        cars: [
          _car('a'),
          _car('b', kind: SlotKind.cpu),
          _car('c'),
        ],
      );
      final looks = rallyCarLooks(view, _ctx());
      expect(looks.keys, unorderedEquals(['a', 'b', 'c']));
      expect(looks['c']!.body, ToyColors.sunny.player(3));
    });
  });

  group('rallyCpuBadge', () {
    test('the text is CPU', () {
      expect(rallyCpuBadgeText, 'CPU');
    });

    test('draws for a CPU car, with the chip and the text', () {
      final canvas = RecordingCanvas();
      paintRallyCpuBadge(canvas, _stage, _car('c', kind: SlotKind.cpu));
      expect(canvas.draws, hasLength(3));
    });

    test('draws nothing for a phone car', () {
      final canvas = RecordingCanvas();
      paintRallyCpuBadge(canvas, _stage, _car('a'));
      expect(canvas.draws, isEmpty);
    });

    test('still draws the text at low detail', () {
      final canvas = RecordingCanvas();
      paintRallyCpuBadge(canvas, _stage, _car('c', kind: SlotKind.cpu), detail: RallyDetail.low);
      expect(canvas.draws.where((d) => d.kind == RecKind.other), isNotEmpty);
    });

    test('the font is at least 2% of the 1080-unit stage height at unit 1', () {
      final painter = rallyCpuBadgePainter(_stage);
      expect(painter.text!.style!.fontSize, greaterThanOrEqualTo(0.02 * 1080));
    });

    test('ink on paper has a contrast of at least 4.5', () {
      expect(_contrast(ToyColors.sunny.ink, ToyColors.sunny.paper), greaterThanOrEqualTo(4.5));
    });
  });
}
