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

RallyCarView _car({
  double heading = 0,
  int tier = 0,
  double x = 6.5,
  double y = 3.5,
  bool? drifting,
  double speed = 3,
}) => RallyCarView(
  id: 'a',
  x: x,
  y: y,
  heading: heading,
  speed: speed,
  driftTier: tier,
  boostRemaining: 0,
  progress: 3,
  lap: 0,
  drifting: drifting ?? tier > 0,
);

RallyCarLook _look([ToyAccessory accessory = ToyAccessory.crown, bool cpu = false]) =>
    RallyCarLook(body: _bodyColor, accessory: accessory, cpu: cpu);

RecordingCanvas _paint({
  double heading = 0,
  int tier = 0,
  bool? drifting,
  double side = 1,
  ToyAccessory accessory = ToyAccessory.crown,
  RallyDetail detail = RallyDetail.normal,
  bool daylight = false,
  double time = 0,
  double speed = 3,
}) {
  final canvas = RecordingCanvas();
  paintRallyCar(
    canvas,
    _stage,
    _car(heading: heading, tier: tier, drifting: drifting, speed: speed),
    _look(accessory),
    detail: detail,
    driftSide: side,
    daylight: daylight,
    time: time,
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

/// The headings (of 8) whose windshield turns toward the viewer: tile +x, the diagonal and +y.
/// Side-on (3 and 7) and the back views (4, 5, 6) show a plain rear and no face.
const _forwardHeadings = {0, 1, 2};

/// How many paper-colored ovals (the eyes) were drawn: 2 when a face is on the car, else 0.
int _eyes(RecordingCanvas c) =>
    c.draws.where((d) => d.kind == RecKind.oval && d.color == argb(ToyColors.sunny.paper)).length;

/// The draws of the car itself: everything after the shadow and before the accessory.
List<RecDraw> _bodyDraws(double heading) {
  final a = _sigs(_paint(heading: heading, accessory: ToyAccessory.ears));
  final b = _sigs(_paint(heading: heading, accessory: ToyAccessory.bow));
  var same = 0;
  while (same < a.length && same < b.length && a[same] == b[same]) {
    same++;
  }
  return _paint(heading: heading, accessory: ToyAccessory.ears).draws.skip(1).take(same - 1).toList();
}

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

  test('the car shadow is City\'s navy at night (55%) and its violet by day', () {
    // City's kit: ToyLight.nightTreeShadow is 0x8C121E4E (55%), ToyLight.shadowViolet is 0x593B3A8C.
    expect(_paint().draws.first.color, 0x8C121E4E);
    expect(_paint(daylight: true).draws.first.color, 0x593B3A8C);
    expect(_paint(daylight: true, detail: RallyDetail.low).draws.first.color, 0x593B3A8C);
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
      // Width of the body: the draws that are not the shadow (first) or the accessory (last).
      final box = _bodyDraws(i * math.pi / 4).map((d) => d.bounds).reduce((p, q) => p.expandToInclude(q));
      if (i.isEven) {
        expect(box.width, greaterThanOrEqualTo(0.93 * tw), reason: 'heading $i is ${box.width} px wide');
      } else {
        expect(box.width, greaterThan(0.45 * tw), reason: 'heading $i is ${box.width} px wide');
      }
    }
    expect(pictures.length, 8);
  });

  test('the face sits on the car and the accessory above it, at the forward-facing headings', () {
    for (final i in _forwardHeadings) {
      final c = _paint(heading: i * math.pi / 4);
      final faceBox = c.draws[_firstOval(c)].bounds;
      final body = _bodyDraws(i * math.pi / 4).map((d) => d.bounds).reduce((p, q) => p.expandToInclude(q));
      expect(body.contains(faceBox.center), isTrue, reason: 'face off the car at heading $i');
      expect(c.draws.last.bounds.center.dy, lessThan(faceBox.center.dy), reason: 'accessory not above the face at $i');
    }
  });

  test('opposite headings draw different cars, and only the forward-facing ones show the face', () {
    for (var i = 0; i < 8; i++) {
      final here = _paint(heading: i * math.pi / 4);
      final opposite = _paint(heading: (i + 4) * math.pi / 4);
      expect(_sigs(here), isNot(_sigs(opposite)), reason: 'headings $i and ${(i + 4) % 8} draw the same car');
      expect(_eyes(here), _forwardHeadings.contains(i) ? 2 : 0, reason: 'eyes at heading $i');
      expect(_eyes(_paint(heading: i * math.pi / 4, detail: RallyDetail.low)), 0);
      final dots = _paint(
        heading: i * math.pi / 4,
        detail: RallyDetail.low,
      ).draws.where((d) => d.kind == RecKind.circle && d.color == argb(ToyColors.sunny.ink));
      expect(dots.length, _forwardHeadings.contains(i) ? 2 : 0, reason: 'low-detail dots at heading $i');
    }
    // A rear view still has a back window: a light glass-colored path.
    final rear = _paint(heading: math.pi);
    expect(rear.draws.where((d) => d.kind == RecKind.path && d.color == 0xFFBFE6F5).length, 1);
  });

  test('the nose is a raised block on the leading side, at every heading and in between', () {
    final top = () {
      final shades = _bodyShades(_paint())..sort((p, q) => q.lightness.compareTo(p.lightness));
      return argb(shades.first.toColor());
    }();
    final headings = [for (var i = 0; i < 8; i++) i * math.pi / 4, 0.3, 1.2, 2.1, 3.9, 5.0];
    for (final h in headings) {
      final c = _paint(heading: h);
      final tops = c.draws.where((d) => d.kind == RecKind.path && d.color == top).map((d) => d.bounds.center).toList();
      // The nose: 0.38 tile ahead of the car's middle and 0.27 tile up. Nothing is there behind.
      final ahead = _stage.project(6.5 + 0.38 * math.cos(h), 3.5 + 0.38 * math.sin(h), 0.27);
      final behind = _stage.project(6.5 - 0.38 * math.cos(h), 3.5 - 0.38 * math.sin(h), 0.27);
      expect(tops.any((p) => (p - ahead).distance < 2), isTrue, reason: 'no nose ahead at heading $h');
      expect(tops.any((p) => (p - behind).distance < 2), isFalse, reason: 'a block behind at heading $h');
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

  test('a drifting car at tier 0 is drawn 3 degrees into the turn; a car not drifting is drawn square', () {
    const three = 3 * math.pi / 180;
    final tier0Drift = _sigs(_paint(drifting: true));
    expect(tier0Drift, isNot(_sigs(_paint())));
    expect(tier0Drift, _sigs(_paint(heading: three)));
    expect(_sigs(_paint(drifting: true, side: -1)), _sigs(_paint(heading: -three)));
    expect(_sigs(_paint(drifting: false)), _sigs(_paint()));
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

  test('at scale 0.5 the car is half as wide at all 8 headings, with the same path budget', () {
    Rect body(double heading, double scale) {
      final c = RecordingCanvas();
      paintRallyCar(c, _stage, _car(heading: heading), _look(ToyAccessory.ears), scale: scale);
      // Everything but the shadow (first) and the accessory (last): the car body itself.
      return c.draws
          .skip(1)
          .take(c.draws.length - 2)
          .where((d) => d.kind == RecKind.path)
          .map((d) => d.bounds)
          .reduce((p, q) => p.expandToInclude(q));
    }

    for (var i = 0; i < 8; i++) {
      final h = i * math.pi / 4;
      final full = body(h, 1);
      final half = body(h, 0.5);
      expect(half.width, closeTo(full.width / 2, 1), reason: 'width at heading $i');
      final canvas = RecordingCanvas();
      paintRallyCar(canvas, _stage, _car(heading: h), _look(), scale: 0.5);
      expect(canvas.paths, _paint(heading: h).paths, reason: 'path count at heading $i');
      final low = RecordingCanvas();
      paintRallyCar(low, _stage, _car(heading: h), _look(), scale: 0.5, detail: RallyDetail.low);
      expect(
        low.paths,
        _paint(heading: h, detail: RallyDetail.low).paths,
        reason: 'low path count at heading $i',
      );
    }
  });

  group('the wind-up key', () {
    // The key is brass: a stem and a two-lobed bow (2 fills at normal, 1 batched fill at low).
    const brass = 0xFFD9A441;
    final headings = [for (var i = 0; i < 8; i++) i * math.pi / 4, 0.3, 1.2, 2.1, 3.9, 5.0];

    List<int> keyAt(RecordingCanvas c) => [
      for (var i = 0; i < c.draws.length; i++)
        if (c.draws[i].kind == RecKind.path && c.draws[i].color == brass && c.draws[i].style == PaintingStyle.fill) i,
    ];

    List<String> keySigs(RecordingCanvas c) => [for (final i in keyAt(c)) c.draws[i].signature];

    test('is drawn at every heading, 2 brass fills at normal and 1 at low', () {
      for (final h in headings) {
        expect(keyAt(_paint(heading: h)).length, 2, reason: 'normal at $h');
        expect(
          keyAt(_paint(heading: h, detail: RallyDetail.low)).length,
          1,
          reason: 'low at $h',
        );
      }
    });

    test('spins at speed: the bow differs a quarter turn later; at rest it does not', () {
      // 1.5 turns a second, so a quarter turn is 1/6 of a second.
      const quarter = 1 / 6;
      for (final h in headings) {
        expect(
          keySigs(_paint(heading: h, time: quarter)),
          isNot(keySigs(_paint(heading: h))),
          reason: 'at $h',
        );
        expect(
          keySigs(_paint(heading: h, time: quarter, speed: 0)),
          keySigs(_paint(heading: h, speed: 0)),
          reason: 'rest at $h',
        );
        expect(
          keySigs(_paint(heading: h, time: quarter, speed: 0.5)),
          keySigs(_paint(heading: h, speed: 0.5)),
          reason: 'rest at 0.5 at $h',
        );
      }
    });

    test('facing the viewer it paints before the bodies, otherwise after them', () {
      final ink = argb(ToyColors.sunny.ink);
      final bodyHue = HSLColor.fromColor(_bodyColor).hue;
      bool isBody(RecDraw d) {
        final h = HSLColor.fromColor(Color(d.color));
        return d.kind == RecKind.path &&
            d.style == PaintingStyle.fill &&
            h.saturation > 0.3 &&
            (h.hue - bodyHue).abs() < 6;
      }

      for (final i in [for (var i = 0; i < 8; i++) i]) {
        for (final detail in RallyDetail.values) {
          final c = _paint(heading: i * math.pi / 4, detail: detail);
          final key = keyAt(c);
          expect(key, isNotEmpty, reason: 'no key at heading $i $detail');
          final first = c.draws.indexWhere(isBody);
          final last = c.draws.lastIndexWhere(isBody);
          if (_forwardHeadings.contains(i)) {
            expect(key.every((k) => k < first), isTrue, reason: 'heading $i $detail');
            // After the far wheels (ink fills) at normal detail.
            if (detail == RallyDetail.normal) {
              final farWheel = c.draws.indexWhere((d) => d.color == ink && d.style == PaintingStyle.fill);
              expect(key.every((k) => k > farWheel), isTrue, reason: 'after far wheel at $i');
            }
          } else {
            expect(key.every((k) => k > last), isTrue, reason: 'heading $i $detail');
          }
        }
      }
    });

    test('is outlined at normal detail only, within the path budgets, and scales with the car', () {
      final ink = argb(ToyColors.sunny.ink);
      int strokes(RecordingCanvas c) =>
          c.draws.where((d) => d.kind == RecKind.path && d.style == PaintingStyle.stroke && d.color == ink).length;
      // Five ink strokes without the key (box outlines and the face); the key adds one outline.
      expect(strokes(_paint()), 6);
      expect(strokes(_paint(detail: RallyDetail.low)), 1, reason: 'the key adds no outline at low');
      for (final h in headings) {
        for (final a in ToyAccessory.values) {
          expect(_paint(heading: h, accessory: a).paths, lessThanOrEqualTo(30));
          expect(_paint(heading: h, accessory: a, detail: RallyDetail.low).paths, lessThanOrEqualTo(18));
        }
      }
      Rect keyBox(double scale) {
        final c = RecordingCanvas();
        paintRallyCar(c, _stage, _car(), _look(), scale: scale);
        return keyAt(c).map((i) => c.draws[i].bounds).reduce((p, q) => p.expandToInclude(q));
      }

      expect(keyBox(0.5).width, closeTo(keyBox(1).width / 2, 1));
      expect(keyBox(0.5).height, closeTo(keyBox(1).height / 2, 1));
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
