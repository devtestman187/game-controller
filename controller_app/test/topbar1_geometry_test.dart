import 'package:controller/src/layout.dart';
import 'package:controller/src/layout_corner.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

/// topbar1 Part A, A5 (TB7): the floating Pause and dots (50x50, 4 from the top, 8 from the right, 6 apart) must not
/// overlap any pad rectangle or touch area at the three screens the pictures were drawn at. Written before the layout
/// code. A gap of 0 or less is a stop: the numbers go back to the owner before any more code.

/// The screens, with the px per millimetre each is laid out at (a full-size iPad has the larger one).
const _screens = [
  ('852x393', Size(852, 393), phonePxPerMm),
  ('640x360', Size(640, 360), phonePxPerMm),
  ('1180x820', Size(1180, 820), iPadPxPerMm),
];

/// The two buttons, Pause on the left.
List<(String, ControlShape)> _buttons(Size box) {
  final group = cornerRect(box);
  return [
    ('Pause', ControlShape.rect(Rect.fromLTWH(group.left, group.top, 50, 50))),
    ('dots', ControlShape.rect(Rect.fromLTWH(group.right - 50, group.top, 50, 50))),
  ];
}

/// The four circles A, B, X and Y take touches in, as D-pad and gyro mode draw them (0.26 of the square's side round
/// each button's center).
Map<String, ControlShape> _faceTouch(Rect square) => {
  for (final entry in FaceGeometry.classic.centers.entries)
    'touch ${entry.key.name}': ControlShape.circle(
      Rect.fromCircle(
        center: square.topLeft + entry.value * square.width,
        radius: FaceGeometry.classic.touch * square.width,
      ),
    ),
};

/// A fixed stick takes touches up to [stickTouch] times its circle.
ControlShape _stickTouch(Rect disc) =>
    ControlShape.circle(Rect.fromCircle(center: disc.center, radius: disc.width / 2 * stickTouch));

/// The smallest gap, with the pair that makes it, between every button and every shape.
(double, String) _smallest(Size box, Map<String, ControlShape> shapes) {
  var best = double.infinity;
  var who = '';
  for (final (name, button) in _buttons(box)) {
    for (final entry in shapes.entries) {
      final gap = button.distanceTo(entry.value);
      if (gap < best) {
        best = gap;
        who = '$name vs ${entry.key}';
      }
    }
  }
  return (best, who);
}

void main() {
  group('the corner group sits 4 from the top and 8 from the right', () {
    for (final (name, box, _) in _screens) {
      test('at $name: Pause and dots are 50x50, 6 apart, and the group ends 8 before the edge', () {
        final group = cornerRect(box);
        expect(group.top, 4);
        expect(box.width - group.right, 8);
        expect(group.width, 106);
        expect(group.height, 50);
        final [(_, pause), (_, dots)] = _buttons(box);
        expect(dots.bounds.left - pause.bounds.right, 6);
        expect(cornerRect(box, pause: false).width, 50, reason: 'the dots alone');
      });
    }
  });

  group('D-pad and gyro: no corner button meets a pad rectangle or touch area', () {
    for (final (name, box, mm) in _screens) {
      test('at $name every gap is positive', () {
        final layout = padLayoutClear(box, mm: mm);
        final shapes = {
          ...layout.controls,
          ..._faceTouch(layout.faceButtons),
          'tilt area': ControlShape.rect(layout.leftArea),
        };
        final (gap, who) = _smallest(box, shapes);
        // ignore: avoid_print
        print('GAP pad $name: ${gap.toStringAsFixed(1)} ($who)');
        expect(gap, greaterThan(0), reason: '$who at $name');
      });
    }

    test('at 852x393 the squares sit 10 px lower (the areas start at 56), at their old size', () {
      final old = padLayout(const Size(852, 393));
      final now = padLayoutClear(const Size(852, 393));
      expect(now.faceButtons.width, closeTo(old.faceButtons.width, 0.01));
      expect(now.dpad.top, closeTo(57, 0.6));
      expect(now.faceButtons.top, closeTo(57, 0.6));
      expect(now.dpad.top - old.dpad.top, closeTo(10.2, 0.6));
      expect(now.faceButtons.bottom, lessThanOrEqualTo(393 - 16));
    });

    for (final (name, box, mm) in _screens.skip(1)) {
      test('at $name nothing moves', () {
        final old = padLayout(box, mm: mm);
        final now = padLayoutClear(box, mm: mm);
        expect(now.dpad, old.dpad);
        expect(now.faceButtons, old.faceButtons);
        expect(now.leftArea, old.leftArea);
        expect(now.select, old.select);
      });
    }
  });

  group('sticks: no corner button meets a control or its touch area, and RB ends 8 before Pause', () {
    for (final (name, box, mm) in _screens) {
      test('at $name every gap is positive and RB keeps 8', () {
        final layout = stickLayoutClear(box, mm: mm);
        final shapes = {
          ...layout.controls,
          'left stick touch': _stickTouch(layout.leftStick),
          'right stick touch': _stickTouch(layout.rightStick),
        };
        final (gap, who) = _smallest(box, shapes);
        // ignore: avoid_print
        print('GAP sticks $name: ${gap.toStringAsFixed(1)} ($who)');
        expect(gap, greaterThan(0), reason: '$who at $name');
        final pause = _buttons(box).first.$2.bounds;
        // RB only moves where it would be under the buttons (a tablet has the room).
        final rbRowTouchesCorner = layout.rb.top < pause.bottom;
        if (rbRowTouchesCorner) {
          expect(pause.left - layout.rb.right, greaterThanOrEqualTo(8 - 1e-6), reason: 'RB ends 8 before Pause');
        }
      });
    }

    test('at 852x393 RB moves left by 106 and keeps its size; LB stays', () {
      const box = Size(852, 393);
      final old = stickLayout(box);
      final now = stickLayoutClear(box);
      expect(now.rb.width, old.rb.width);
      expect(now.rb.height, old.rb.height);
      expect(now.rb.top, old.rb.top);
      expect(old.rb.right - now.rb.right, closeTo(106, 0.6));
      expect(now.lb, old.lb);
      expect(now.faceButtons, old.faceButtons);
    });

    test('on the tablet nothing moves', () {
      const box = Size(1180, 820);
      expect(stickLayoutClear(box, mm: iPadPxPerMm).rb, stickLayout(box, mm: iPadPxPerMm).rb);
    });
  });

  test('the circle helper is right: a circle 3 away from a rectangle has gap 3', () {
    final gap = const ControlShape.rect(Rect.fromLTWH(0, 0, 10, 10))
        .distanceTo(ControlShape.circle(Rect.fromCircle(center: const Offset(18, 5), radius: 5)));
    expect(gap, closeTo(3, 1e-9));
  });
}
