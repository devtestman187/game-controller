import 'dart:math' as math;
import 'dart:ui' show Color, PaintingStyle, Rect, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

import 'rally_paint_recorder.dart';

/// S2a: the clay car body, drawn live at the true heading behind paintRallyCar's `clay` flag.
final _stage = RallyStage.fit(const Size(1920, 1080));

/// The clay ink and the raw road colors (before any tint) the car is read against.
const _ink = 0xFF1E1646;
const _roadDay = Color(0xFFFCF8D2);

RallyCarView _car({double heading = 0, double speed = 3}) => RallyCarView(
  id: 'a',
  x: 6.5,
  y: 3.5,
  heading: heading,
  speed: speed,
  driftTier: 0,
  boostRemaining: 0,
  progress: 3,
  lap: 0,
);

RallyCarLook _look([Color body = const Color(0xFFE0573F)]) => RallyCarLook(body: body);

RecordingCanvas _paint({
  double heading = 0,
  bool clay = true,
  RallyDetail detail = RallyDetail.normal,
  bool daylight = true,
  double speed = 3,
  double time = 0,
  Color body = const Color(0xFFE0573F),
  RallyStage? stage,
}) {
  final canvas = RecordingCanvas();
  paintRallyCar(
    canvas,
    stage ?? _stage,
    _car(heading: heading, speed: speed),
    _look(body),
    detail: detail,
    daylight: daylight,
    time: time,
    clay: clay,
  );
  return canvas;
}

/// The outline: the stroked path with the largest box in [color] (the smile is a small ink stroke too).
RecDraw _outline(RecordingCanvas c, [int color = _ink]) {
  final strokes = [
    for (final d in c.draws)
      if (d.kind == RecKind.path && d.style == PaintingStyle.stroke && d.color == color) d,
  ];
  strokes.sort((a, b) => (b.bounds.width * b.bounds.height).compareTo(a.bounds.width * a.bounds.height));
  return strokes.first;
}

/// The outline as finally painted, in any color: the stroked path with the largest box.
RecDraw _widestStroke(RecordingCanvas c) {
  // At night the ink band (G5) and the rim share one path; the rim is drawn last, so on equal boxes the last one wins.
  RecDraw? best;
  for (final d in c.draws) {
    if (d.kind != RecKind.path || d.style != PaintingStyle.stroke) continue;
    if (best == null || d.bounds.width * d.bounds.height >= best.bounds.width * best.bounds.height) best = d;
  }
  return best!;
}

double _lum(Color c) {
  double lin(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
}

double _ratio(Color a, Color b) {
  final hi = math.max(_lum(a), _lum(b));
  final lo = math.min(_lum(a), _lum(b));
  return (hi + 0.05) / (lo + 0.05);
}

int _blurred(RecordingCanvas c) => c.draws.where((d) => d.blurred).length;

void main() {
  group('smooth turning', () {
    test(
      'the outline box changes by under 3 percent per degree over 0-360, with no jump at the 11.25 degree steps',
      () {
        Rect box(double deg) => _outline(_paint(heading: deg * math.pi / 180)).bounds;
        var prev = box(0);
        final stepFractions = <double>[];
        for (var d = 1; d <= 360; d++) {
          final b = box(d.toDouble());
          final wRel = (b.width - prev.width).abs() / prev.width;
          final hRel = (b.height - prev.height).abs() / prev.height;
          final aRel = ((b.width * b.height) - (prev.width * prev.height)).abs() / (prev.width * prev.height);
          expect(wRel, lessThan(0.03), reason: 'width at $d deg');
          expect(hRel, lessThan(0.03), reason: 'height at $d deg');
          expect(aRel, lessThan(0.03), reason: 'area at $d deg');
          stepFractions.add(aRel);
          prev = b;
        }
        // The old sprites changed every 11.25 degrees: a degree across each old step must not stand out.
        final mean = stepFractions.reduce((a, b) => a + b) / stepFractions.length;
        for (var k = 0; k < 32; k++) {
          final edge = k * 11.25;
          final a = box(edge - 0.5), b = box(edge + 0.5);
          final rel = ((b.width * b.height) - (a.width * a.height)).abs() / (a.width * a.height);
          expect(rel, lessThan(math.max(0.02, 4 * mean)), reason: 'across $edge deg');
        }
      },
    );

    test('is drawn at the true heading: 37 degrees differs from both neighbours of the old 11.25 degree steps', () {
      final at37 = _outline(_paint(heading: 37 * math.pi / 180)).bounds;
      final at33 = _outline(_paint(heading: 33.75 * math.pi / 180)).bounds;
      final at45 = _outline(_paint(heading: 45 * math.pi / 180)).bounds;
      expect(at37, isNot(at33));
      expect(at37, isNot(at45));
    });
  });

  group('per-car budget', () {
    final headings = [for (var i = 0; i < 16; i++) i * math.pi / 8 + 0.2];

    test('normal day: at most 22 paths and 30 draws at every heading (S2b: ears add 4)', () {
      for (final h in headings) {
        final c = _paint(heading: h);
        expect(c.paths, lessThanOrEqualTo(22), reason: 'paths at $h');
        expect(c.draws.length, lessThanOrEqualTo(30), reason: 'draws at $h');
      }
    });

    // G5: the night ink band outside the rim is one more path (24 to 25, 32 to 33).
    test('normal night: at most 25 paths and 33 draws (the lamp glow adds two, the ears four, the ink band one)', () {
      for (final h in headings) {
        final c = _paint(heading: h, daylight: false);
        expect(c.paths, lessThanOrEqualTo(25), reason: 'paths at $h');
        expect(c.draws.length, lessThanOrEqualTo(33), reason: 'draws at $h');
      }
    });

    // G5: low keeps the night ink band, so low night is one path and one draw more (13 and 17); low day stays 12 and 16.
    test(
      'low: at most 12 paths and 16 draws by day (13 and 17 at night), nothing blurred, fewer draws than normal',
      () {
        for (final h in headings) {
          for (final day in [true, false]) {
            final low = _paint(heading: h, detail: RallyDetail.low, daylight: day);
            expect(low.paths, lessThanOrEqualTo(day ? 12 : 13), reason: 'paths at $h day=$day');
            expect(low.draws.length, lessThanOrEqualTo(day ? 16 : 17), reason: 'draws at $h day=$day');
            expect(_blurred(low), 0, reason: 'blur at $h day=$day');
            expect(
              low.draws.length,
              lessThan(_paint(heading: h, daylight: day).draws.length),
              reason: 'vs normal',
            );
          }
        }
      },
    );

    test('normal blurs the shadow and the highlights; night adds the lamp glow blur', () {
      expect(_blurred(_paint()), greaterThanOrEqualTo(3));
      expect(_blurred(_paint(daylight: false)), greaterThan(_blurred(_paint())));
    });
  });

  group('face and parts', () {
    test('the face (eyes, glints, cheeks) shows only when the car faces the viewer', () {
      final toward = _paint(heading: 0.3).count(RecKind.circle);
      final away = _paint(heading: 0.3 + math.pi).count(RecKind.circle);
      expect(toward - away, greaterThanOrEqualTo(6), reason: '2 eyes, 2 glints, 2 cheeks');
    });

    test('low detail has no far wheels: fewer fills than normal by at least the two far wheels', () {
      final normal = _paint(heading: 0.3);
      final low = _paint(heading: 0.3, detail: RallyDetail.low);
      expect(normal.paths - low.paths, greaterThanOrEqualTo(2));
    });
  });

  group('reused paths', () {
    test('the bob lifts the car while it runs and holds it still when stopped', () {
      final t0 = _outline(_paint()).bounds;
      // sin(time * 14) = 1 at time = pi / 28.
      final t1 = _outline(_paint(time: math.pi / 28)).bounds;
      expect(t1.top, lessThan(t0.top));
      final s0 = _outline(_paint(speed: 0)).bounds;
      final s1 = _outline(_paint(speed: 0, time: math.pi / 28)).bounds;
      expect(s1, s0);
    });

    test('clay off is today\'s car, draw for draw', () {
      final off = _paint(clay: false);
      final def = RecordingCanvas();
      paintRallyCar(def, _stage, _car(), _look(), daylight: true);
      expect([for (final d in off.draws) d.signature], [for (final d in def.draws) d.signature]);
      expect([for (final d in _paint().draws) d.signature], isNot([for (final d in def.draws) d.signature]));
    });
  });

  group('body colors read against the road', () {
    // The outline (the grown silhouette drawn behind the fills) carries readability for weak bodies, the orange slot
    // most. The bare body edge measured: night 1.215, 1.160, 1.095, 1.419, 1.024, 1.489 for slots 1-6; day slot 6 2.864.
    for (var slot = 1; slot <= 6; slot++) {
      for (final daylight in [true, false]) {
        test('slot $slot ${daylight ? 'day' : 'night'}: the painted outline is at least 3:1 against the road', () {
          final body = ToyColors.sunny.player(slot);
          final outline = _widestStroke(_paint(body: body, daylight: daylight));
          final ratio = _ratio(Color(outline.color), daylight ? _roadDay : rallyV7RoadNight);
          expect(
            ratio,
            greaterThanOrEqualTo(3),
            reason: '${daylight ? 'day' : 'night'} outline ${ratio.toStringAsFixed(3)}:1 against the road',
          );
        });
      }
    }

    test('day keeps the dark ink outline; night paints a light rim instead', () {
      expect(_widestStroke(_paint()).color, _ink);
      final night = _widestStroke(_paint(daylight: false)).color;
      expect(night, isNot(_ink));
      expect(_lum(Color(night)), greaterThan(_lum(const Color(_ink))));
    });

    test('night rim is at least 2 logical px wide on the 960x540 TV board', () {
      final tv = RallyStage.fit(const Size(960, 540));
      final night = _paint(daylight: false, stage: tv);
      final rim = _widestStroke(night);
      // The stroke is centered on the silhouette edge and the fills cover the inner half: the rim is half the width.
      final boxes = [
        for (final d in night.draws.skip(night.draws.indexOf(rim) + 1))
          if (d.kind == RecKind.path && d.style == PaintingStyle.fill && !d.blurred) d.bounds,
      ];
      final fills = boxes.reduce((a, b) => a.expandToInclude(b));
      final grown = rim.bounds.inflate(rim.strokeWidth / 2);
      expect(fills.left - grown.left, greaterThanOrEqualTo(2));
      expect(fills.top - grown.top, greaterThanOrEqualTo(2));
      expect(grown.right - fills.right, greaterThanOrEqualTo(2));
      expect(grown.bottom - fills.bottom, greaterThanOrEqualTo(2));
      expect(rim.strokeWidth / 2, greaterThanOrEqualTo(2));
    });
  });
}
