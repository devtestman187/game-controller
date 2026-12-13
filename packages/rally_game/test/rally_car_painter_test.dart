import 'dart:math' as math;
import 'dart:ui' show Color, PaintingStyle, Rect, Size;

import 'package:flutter/painting.dart' show HSLColor;
import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

import 'rally_paint_recorder.dart';

final _stage = RallyStage.fit(const Size(1920, 1080));

/// A warm red-orange body, so its three shades are told apart from the pale blue glass.
const _bodyColor = Color(0xFFE0573F);

RallyCarView _car({double heading = 0, int tier = 0, double x = 6.5, double y = 3.5}) => RallyCarView(
  id: 'a',
  x: x,
  y: y,
  heading: heading,
  speed: 3,
  driftTier: tier,
  boostRemaining: 0,
  progress: 3,
  lap: 0,
);

RallyCarLook _look([ToyAccessory accessory = ToyAccessory.crown, bool cpu = false]) =>
    RallyCarLook(body: _bodyColor, accessory: accessory, cpu: cpu);

RecordingCanvas _paint({
  double heading = 0,
  int tier = 0,
  double side = 1,
  ToyAccessory accessory = ToyAccessory.crown,
  RallyDetail detail = RallyDetail.normal,
}) {
  final canvas = RecordingCanvas();
  paintRallyCar(
    canvas,
    _stage,
    _car(heading: heading, tier: tier),
    _look(accessory),
    detail: detail,
    driftSide: side,
  );
  return canvas;
}

List<String> _sigs(RecordingCanvas c) => [for (final d in c.draws) d.signature];

/// Fills in the body's own hue: the three shades of the body.
List<HSLColor> _bodyShades(RecordingCanvas c) {
  final target = HSLColor.fromColor(_bodyColor).hue;
  final shades = <int, HSLColor>{};
  for (final d in c.draws) {
    if (d.kind != RecKind.path || d.style != PaintingStyle.fill) continue;
    final hsl = HSLColor.fromColor(Color(d.color));
    if (hsl.saturation > 0.3 && (hsl.hue - target).abs() < 6) shades[d.color] = hsl;
  }
  return shades.values.toList();
}

int _firstOval(RecordingCanvas c) => c.draws.indexWhere((d) => d.kind == RecKind.oval);

void main() {
  test('one car stays within 30 paths at normal and 18 at low, low fewer', () {
    final normal = _paint().paths;
    final low = _paint(detail: RallyDetail.low).paths;
    expect(normal, lessThanOrEqualTo(30));
    expect(low, lessThanOrEqualTo(18));
    expect(low, lessThan(normal));
    for (var i = 0; i < 8; i++) {
      for (final a in ToyAccessory.values) {
        expect(_paint(heading: i * math.pi / 4, accessory: a).paths, lessThanOrEqualTo(30));
        expect(_paint(heading: i * math.pi / 4, accessory: a, detail: RallyDetail.low).paths, lessThanOrEqualTo(18));
      }
    }
  });

  test('the shadow is drawn first, soft at normal and hard at low', () {
    final n = _paint().draws.first;
    expect(n.kind, RecKind.path);
    expect(n.blurred, isTrue);
    expect(Color(n.color).a, lessThan(0.6));
    final l = _paint(detail: RallyDetail.low).draws.first;
    expect(l.kind, RecKind.path);
    expect(l.blurred, isFalse);
    expect(_paint().draws.skip(1).where((d) => d.blurred), isEmpty);
  });

  test('order: shadow, body faces and wheels, then the face, then the accessory last', () {
    final c = _paint();
    final faceAt = _firstOval(c);
    expect(faceAt, greaterThan(5), reason: 'the face comes after the shadow, wheels and body');
    final ink = argb(ToyColors.sunny.ink);
    // Before the face: only paths (shadow, wheels, body, glass).
    expect(c.draws.take(faceAt).every((d) => d.kind == RecKind.path), isTrue);
    expect(c.draws.take(faceAt).where((d) => d.color == ink && d.style == PaintingStyle.fill), isNotEmpty);
    // Every body shade is painted before the face.
    final lastBodyFill = c.draws.lastIndexWhere((d) {
      final h = HSLColor.fromColor(Color(d.color));
      return d.kind == RecKind.path &&
          d.style == PaintingStyle.fill &&
          h.saturation > 0.3 &&
          (h.hue - HSLColor.fromColor(_bodyColor).hue).abs() < 6;
    });
    expect(lastBodyFill, lessThan(faceAt));
    // The accessory is last: two cars that differ only by accessory share everything up to the face.
    final a = _sigs(_paint(accessory: ToyAccessory.ears));
    final b = _sigs(_paint(accessory: ToyAccessory.bow));
    var same = 0;
    while (same < a.length && same < b.length && a[same] == b[same]) {
      same++;
    }
    expect(same, greaterThan(faceAt));
  });

  test('three distinct shades of the body color: light top, mid side, dark side', () {
    final shades = _bodyShades(_paint())..sort((p, q) => q.lightness.compareTo(p.lightness));
    expect(shades.length, 3);
    expect(shades[0].lightness, greaterThan(shades[1].lightness + 0.05));
    expect(shades[1].lightness, greaterThan(shades[2].lightness + 0.05));
    // The mid shade is the body color itself.
    expect(shades[1].lightness, closeTo(HSLColor.fromColor(_bodyColor).lightness, 0.01));
  });

  test('four wheels are ink paths at normal; one batched path at low', () {
    final ink = argb(ToyColors.sunny.ink);
    final wheels = _paint().draws.where(
      (d) => d.kind == RecKind.path && d.color == ink && d.style == PaintingStyle.fill,
    );
    expect(wheels.length, 4);
    final low = _paint(detail: RallyDetail.low).draws
        .where((d) => d.kind == RecKind.path && d.color == ink && d.style == PaintingStyle.fill);
    expect(low.length, 1);
  });

  test('a face is drawn: eyes and a mouth at normal, two dots at low', () {
    final n = _paint();
    final paper = argb(ToyColors.sunny.paper);
    expect(n.draws.where((d) => d.kind == RecKind.oval && d.color == paper).length, 2);
    final low = _paint(detail: RallyDetail.low);
    expect(low.count(RecKind.oval), 0);
    expect(low.draws.where((d) => d.kind == RecKind.circle && d.color == argb(ToyColors.sunny.ink)).length, 2);
  });

  test('all six accessories draw, each differently, after the face', () {
    expect(ToyAccessory.values.length, 6);
    final seen = <String>{};
    for (final a in ToyAccessory.values) {
      final c = _paint(accessory: a);
      final tail = _sigs(c).skip(_firstOval(c) + 5).toList();
      expect(tail, isNotEmpty, reason: '$a drew nothing');
      expect(seen.add(tail.join(';')), isTrue, reason: '$a looks the same as an earlier accessory');
    }
    // And the accessory changes the picture compared with a different one.
    expect(_sigs(_paint(accessory: ToyAccessory.cap)), isNot(_sigs(_paint(accessory: ToyAccessory.tuft))));
  });

  test('8 headings give 8 different pictures and the car is wide enough', () {
    final tw = _stage.tileWidth;
    expect(tw, closeTo(129.5, 1e-9));
    final pictures = <String>{};
    for (var i = 0; i < 8; i++) {
      final c = _paint(heading: i * math.pi / 4);
      pictures.add(_sigs(c).join(';'));
      // Width of the body: the paths that are not the shadow (first) or the accessory (after the face).
      final body = c.draws.skip(1).take(_firstOval(c) - 1);
      final box = body.map((d) => d.bounds).reduce((p, q) => p.expandToInclude(q));
      if (i.isEven) {
        expect(box.width, greaterThanOrEqualTo(0.93 * tw), reason: 'heading $i is ${box.width} px wide');
      } else {
        expect(box.width, greaterThan(0.45 * tw), reason: 'heading $i is ${box.width} px wide');
      }
    }
    expect(pictures.length, 8);
  });

  test('every heading puts the face on the car and the accessory above it', () {
    for (var i = 0; i < 8; i++) {
      final c = _paint(heading: i * math.pi / 4);
      final faceAt = _firstOval(c);
      final faceBox = c.draws[faceAt].bounds;
      final body = c.draws.skip(1).take(faceAt - 1).map((d) => d.bounds).reduce((p, q) => p.expandToInclude(q));
      expect(body.contains(faceBox.center), isTrue, reason: 'face off the car at heading $i');
      final last = c.draws.last.bounds;
      expect(last.center.dy, lessThan(faceBox.center.dy), reason: 'accessory not above the face at heading $i');
    }
  });

  test('turning is smooth: 5 degrees apart is a different picture', () {
    final five = 5 * math.pi / 180;
    for (final base in [0.0, 0.7, 2.0, -1.3]) {
      expect(_sigs(_paint(heading: base)), isNot(_sigs(_paint(heading: base + five))));
    }
  });

  test('the nose angles into the drift: tier 1 and tier 2 differ, tier 0 ignores the side', () {
    final none = _sigs(_paint());
    final t1 = _sigs(_paint(tier: 1));
    final t2 = _sigs(_paint(tier: 2));
    expect(t1, isNot(none));
    expect(t2, isNot(t1));
    expect(_sigs(_paint(tier: 1, side: -1)), isNot(t1));
    expect(_sigs(_paint(side: -1)), none);
    expect(_sigs(_paint(side: 0, tier: 2)), none);
  });

  test('a computer car is painted differently from a player car', () {
    final c = RecordingCanvas();
    paintRallyCar(c, _stage, _car(), _look(ToyAccessory.crown, true));
    expect(_sigs(c), isNot(_sigs(_paint())));
  });

  test('heading index: nearest of 8 steps, 0 is +x', () {
    const pi = math.pi;
    final table = <double, int>{
      0: 0,
      pi / 4: 1,
      pi / 2: 2,
      3 * pi / 4: 3,
      pi: 4,
      -3 * pi / 4: 5,
      -pi / 2: 6,
      -pi / 4: 7,
      2 * pi: 0,
      -2 * pi: 0,
      0.39: 0,
      0.40: 1,
      -0.39: 0,
      -0.40: 7,
      3 * pi: 4,
      1.9: 2,
    };
    table.forEach((heading, index) {
      expect(rallyHeadingIndex(heading), index, reason: 'heading $heading');
    });
  });

  test('car footprint is a plain Rect on screen (sanity: bounds are finite)', () {
    final c = _paint(heading: 1.0);
    for (final d in c.draws) {
      expect(d.bounds.isFinite, isTrue);
      expect(d.bounds, isNot(Rect.zero));
    }
  });
}
