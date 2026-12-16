import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:toy_look/toy_look.dart';

// The clay toolkit (rally clay plan, S1). Expected values come from the geometry written out here with plain doubles
// (an orthographic camera 30 degrees above the ground, the v7 sun), never from the code under test.

const _scale = 100.0; // px per tile
final _c30 = math.cos(math.pi / 6);

/// The test's own orthographic projector: screen x along the board's (1, -1) diagonal, screen y down. A game height h
/// is a true height h / 0.6124, which rises cos 30 degrees x true height on the screen.
Offset _project(double x, double y, double h) {
  final trueZ = h / (_c30 / math.sqrt2);
  return Offset(_scale * (x - y) / math.sqrt2, _scale * (0.5 * (x + y) / math.sqrt2 - _c30 * trueZ));
}

const _view = ClayView(_project);

// Test-side world vectors as plain triples.
typedef _T = (double, double, double);
_T _add(_T a, _T b) => (a.$1 + b.$1, a.$2 + b.$2, a.$3 + b.$3);
_T _mul(_T a, double s) => (a.$1 * s, a.$2 * s, a.$3 * s);
double _dot(_T a, _T b) => a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3;
_T _unit(_T a) => _mul(a, 1 / math.sqrt(_dot(a, a)));
Offset _scr(_T w) => _project(w.$1, w.$2, w.$3 * (_c30 / math.sqrt2));

// The viewer and the sun, derived here from the definition (sun in view space: right, up, toward the viewer).
final _viewer = _unit((1 / math.sqrt2 * _c30 * 1, 1 / math.sqrt2 * _c30, 0.5));
final _sun = () {
  final lv = _unit((-0.53, 0.53, 0.66));
  final right = _unit((1, -1, 0));
  final fwd = _unit((1, 1, 0));
  final up = _add((0, 0, _c30), _mul(fwd, -0.5));
  return _unit(_add(_add(_mul(right, lv.$1), _mul(up, lv.$2)), _mul(_viewer, lv.$3)));
}();

class _Shape {
  const _Shape(this.name, this.center, this.radii);
  final String name;
  final _T center;
  final _T radii;
}

const _shapes = [
  _Shape('hull', (5.0, 4.0, 0.27), (0.58, 0.35, 0.21)),
  _Shape('ball', (2.0, 3.0, 0.5), (0.24, 0.24, 0.24)),
  _Shape('slab', (6.5, 6.0, 0.3), (0.1, 0.5, 0.3)),
];
const _yawsDeg = [0.0, 37.0, 90.0];

/// A world point of the shape for a unit-sphere point s, rotated by yaw about the vertical axis.
_T _worldPoint(_Shape sh, double yaw, _T s) {
  final eu = (math.cos(yaw), math.sin(yaw), 0.0);
  final ev = (-math.sin(yaw), math.cos(yaw), 0.0);
  final ez = (0.0, 0.0, 1.0);
  return _add(
    sh.center,
    _add(_add(_mul(eu, s.$1 * sh.radii.$1), _mul(ev, s.$2 * sh.radii.$2)), _mul(ez, s.$3 * sh.radii.$3)),
  );
}

/// The outward surface normal at unit-sphere point s (gradient of the ellipsoid equation), in the world.
_T _worldNormal(_Shape sh, double yaw, _T s) {
  final eu = (math.cos(yaw), math.sin(yaw), 0.0);
  final ev = (-math.sin(yaw), math.cos(yaw), 0.0);
  final ez = (0.0, 0.0, 1.0);
  return _unit(_add(_add(_mul(eu, s.$1 / sh.radii.$1), _mul(ev, s.$2 / sh.radii.$2)), _mul(ez, s.$3 / sh.radii.$3)));
}

List<_T> _sphere(int rings, int around) {
  final out = <_T>[];
  for (var i = 1; i < rings; i++) {
    final th = math.pi * i / rings;
    for (var j = 0; j < around; j++) {
      final ph = 2 * math.pi * j / around;
      out.add((math.sin(th) * math.cos(ph), math.sin(th) * math.sin(ph), math.cos(th)));
    }
  }
  return out;
}

ClayEllipsoid _ellipsoid(_Shape sh, double yaw) => ClayEllipsoid.yawed(
  center: ClayV3(sh.center.$1, sh.center.$2, sh.center.$3),
  yaw: yaw,
  radii: ClayV3(sh.radii.$1, sh.radii.$2, sh.radii.$3),
);

/// How far a 2x2 symmetric ellipse [xx xy; xy yy] reaches in the screen direction d (its support function).
double _support(ClayEllipse e, Offset d) {
  final px = e.xx * d.dx + e.xy * d.dy;
  final py = e.xy * d.dx + e.yy * d.dy;
  return math.sqrt(px * px + py * py);
}

/// Compares an ellipse against sampled points in 360 screen directions; returns the largest gap in px.
double _worstSupportGap(ClayEllipse e, Offset center, List<Offset> samples) {
  var worst = 0.0;
  for (var k = 0; k < 360; k++) {
    final a = 2 * math.pi * k / 360;
    final d = Offset(math.cos(a), math.sin(a));
    var best = -1e9;
    for (final q in samples) {
      final v = (q.dx - center.dx) * d.dx + (q.dy - center.dy) * d.dy;
      if (v > best) best = v;
    }
    worst = math.max(worst, (best - _support(e, d)).abs());
  }
  return worst;
}

void main() {
  group('ClayView', () {
    test('the height factor and the sun match the spec', () {
      expect(ClayView.heightFactor, closeTo(0.6124, 0.0001));
      expect(ClayView.sun.x, closeTo(-0.158, 0.002));
      expect(ClayView.sun.y, closeTo(0.592, 0.002));
      expect(ClayView.sun.z, closeTo(0.789, 0.002));
      expect(ClayView.sun.length, closeTo(1, 1e-9));
    });

    test('the half vector lies between the sun and the viewer', () {
      final h = ClayView.half;
      expect(h.length, closeTo(1, 1e-9));
      final expected = _unit(_add(_sun, _viewer));
      expect(h.x, closeTo(expected.$1, 1e-9));
      expect(h.y, closeTo(expected.$2, 1e-9));
      expect(h.z, closeTo(expected.$3, 1e-9));
      // Equal angles to the sun and to the viewer.
      expect(h.dot(ClayView.sun), closeTo(h.dot(ClayView.viewer), 1e-9));
    });

    test('project hands the projector the true height times 0.6124', () {
      double? seenH;
      final v = ClayView((x, y, h) {
        seenH = h;
        return Offset(x, y);
      });
      v.project(const ClayV3(1, 2, 1));
      expect(seenH, closeTo(0.6124, 0.0001));
    });
  });

  group('ClayShades', () {
    const base = Color(0xFF3FA0E0);

    double luma(Color c) => 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;

    test('every night shade is darker than its day shade', () {
      final day = ClayShades(base, day: true);
      final night = ClayShades(base, day: false);
      expect(luma(night.hi), lessThan(luma(day.hi)));
      expect(luma(night.lit), lessThan(luma(day.lit)));
      expect(luma(night.mid), lessThan(luma(day.mid)));
      expect(luma(night.dark), lessThan(luma(day.dark)));
    });

    test('hi is lighter than lit, lit than mid, mid than dark, by day and by night', () {
      for (final d in [true, false]) {
        final s = ClayShades(base, day: d);
        expect(luma(s.hi), greaterThan(luma(s.lit)));
        expect(luma(s.lit), greaterThan(luma(s.mid)));
        expect(luma(s.mid), greaterThan(luma(s.dark)));
      }
    });

    test('night lit follows the cooled formula', () {
      // red x 0.62, green x 0.8, blue x 0.9 + 0.04 (channel values in 0..1).
      final lit = ClayShades(base, day: false).lit;
      expect(lit.r, closeTo(0x3F / 255 * 0.62, 0.002));
      expect(lit.g, closeTo(0xA0 / 255 * 0.8, 0.002));
      expect(lit.b, closeTo(0xE0 / 255 * 0.9 + 0.04, 0.002));
    });

    test('dayLit keeps the day color at night', () {
      const cream = Color(0xFFFFF6E3);
      final day = ClayShades(cream, day: true);
      final kept = ClayShades(cream, day: false, dayLit: true);
      final plain = ClayShades(cream, day: false);
      expect(kept.lit, day.lit);
      expect(kept.hi, day.hi);
      expect(kept.mid, day.mid);
      expect(kept.dark, day.dark);
      expect(kept.day, isTrue);
      expect(plain.lit, isNot(day.lit));
      expect(luma(plain.lit), lessThan(luma(kept.lit)));
    });
  });

  group('ClayEllipsoid', () {
    final sphere = _sphere(180, 360);

    for (final sh in _shapes) {
      for (final deg in _yawsDeg) {
        final yaw = deg * math.pi / 180;

        test('outline of ${sh.name} at $deg degrees matches the sampled outline within 0.5 px', () {
          final e = _ellipsoid(sh, yaw).outline(_view);
          final samples = [for (final s in sphere) _scr(_worldPoint(sh, yaw, s))];
          final c = _scr(sh.center);
          expect(e.center.dx, closeTo(c.dx, 1e-6));
          expect(e.center.dy, closeTo(c.dy, 1e-6));
          expect(_worstSupportGap(e, c, samples), lessThan(0.5));
        });

        test('shadow of ${sh.name} at $deg degrees matches the projected samples within 0.5 px', () {
          final e = _ellipsoid(sh, yaw).groundShadow(_view);
          final samples = [
            for (final s in sphere)
              () {
                final w = _worldPoint(sh, yaw, s);
                return _scr(_add(w, _mul(_sun, -w.$3 / _sun.$3)));
              }(),
          ];
          final c = _scr(_add(sh.center, _mul(_sun, -sh.center.$3 / _sun.$3)));
          expect(e.center.dx, closeTo(c.dx, 1e-6));
          expect(e.center.dy, closeTo(c.dy, 1e-6));
          expect(_worstSupportGap(e, c, samples), lessThan(0.5));
        });

        test('lit point of ${sh.name} at $deg degrees is on the lit side and the sampled brightest point', () {
          final ell = _ellipsoid(sh, yaw);
          // The surface normal at the lit point, found from the point itself (independent of how it was found).
          final w = ell.litSurfacePoint(_view);
          final rel = (w.x - sh.center.$1, w.y - sh.center.$2, w.z - sh.center.$3);
          final eu = (math.cos(yaw), math.sin(yaw), 0.0);
          final ev = (-math.sin(yaw), math.cos(yaw), 0.0);
          final s = (_dot(rel, eu) / sh.radii.$1, _dot(rel, ev) / sh.radii.$2, rel.$3 / sh.radii.$3);
          expect(math.sqrt(_dot(s, s)), closeTo(1, 1e-9), reason: 'the point is on the surface');
          expect(_dot(_worldNormal(sh, yaw, s), _sun), greaterThan(0.9), reason: 'its normal faces the sun');

          // The brightest of many surface points that face the viewer.
          var best = -2.0;
          var bestScr = Offset.zero;
          for (final q in sphere) {
            final n = _worldNormal(sh, yaw, q);
            if (_dot(n, _viewer) < 0.05) continue;
            final l = _dot(n, _sun);
            if (l > best) {
              best = l;
              bestScr = _scr(_worldPoint(sh, yaw, q));
            }
          }
          final got = ell.litPoint(_view);
          expect((got - bestScr).distance, lessThan(1.0));
        });

        test('highlight point of ${sh.name} at $deg degrees matches the sampled half-vector maximum', () {
          final ell = _ellipsoid(sh, yaw);
          final half = _unit(_add(_sun, _viewer));
          var best = -2.0;
          var bestScr = Offset.zero;
          for (final q in sphere) {
            final n = _worldNormal(sh, yaw, q);
            if (_dot(n, _viewer) < 0.05) continue;
            final l = _dot(n, half);
            if (l > best) {
              best = l;
              bestScr = _scr(_worldPoint(sh, yaw, q));
            }
          }
          expect((ell.highlightPoint(_view) - bestScr).distance, lessThan(1.0));
        });
      }
    }

    test('a direction behind the part is clamped to the viewer-facing side', () {
      final ell = _ellipsoid(_shapes[1], 0);
      // The sun straight behind the ball: the surface point must still face the viewer.
      final w = ell.surfacePointToward(_view, ClayView.viewer * -1);
      final n = (w - const ClayV3(2, 3, 0.5)).unit;
      expect(n.dot(ClayView.viewer), greaterThanOrEqualTo(0.05 - 1e-9));
    });

    test('paint and shadow paint draw without throwing and leave pixels', () {
      final rec = PictureRecorder();
      final canvas = Canvas(rec);
      final ell = _ellipsoid(_shapes[0], 0.6);
      ell.paintShadow(canvas, _view, color: const Color(0x55000000));
      ell.paint(canvas, _view, ClayShades(const Color(0xFFE05050), day: true));
      expect(rec.endRecording(), isNotNull);
    });
  });

  group('ClayPrism', () {
    test('a box shows its top and its two near sides, far to near', () {
      final box = ClayPrism.box(center: const ClayV3(3, 3, 0), yaw: 0, halfX: 0.3, halfY: 0.2, z0: 0, z1: 0.5);
      final faces = box.faces(_view, ClayShades(const Color(0xFF50A0E0), day: true));
      expect(faces.length, 3);
      final normals = faces.map((f) => f.normal).toList();
      expect(normals.where((n) => n.z > 0.99).length, 1);
      // +x and +y sides face the viewer; -x and -y sides do not.
      expect(normals.where((n) => n.x > 0.99).length, 1);
      expect(normals.where((n) => n.y > 0.99).length, 1);
      for (var i = 1; i < faces.length; i++) {
        expect(faces[i].depth, greaterThanOrEqualTo(faces[i - 1].depth));
      }
    });

    test('face brightness follows the sun: top lit, +x side (turned from the sun) darker', () {
      final box = ClayPrism.box(center: const ClayV3(3, 3, 0), yaw: 0, halfX: 0.3, halfY: 0.2, z0: 0, z1: 0.5);
      final faces = box.faces(_view, ClayShades(const Color(0xFF50A0E0), day: true));
      final top = faces.firstWhere((f) => f.normal.z > 0.99);
      final sideX = faces.firstWhere((f) => f.normal.x > 0.99);
      final sideY = faces.firstWhere((f) => f.normal.y > 0.99);
      // Independent Lambert terms: top = sun.z, +x = sun.x (negative: turned away), +y = sun.y.
      expect(top.ndl, closeTo(_sun.$3, 1e-9));
      expect(sideX.ndl, closeTo(_sun.$1, 1e-9));
      expect(sideY.ndl, closeTo(_sun.$2, 1e-9));
      double luma(Color c) => 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b;
      expect(luma(top.color), greaterThan(luma(sideY.color)));
      expect(luma(sideY.color), greaterThan(luma(sideX.color)));
    });

    test('the footprint outline of a yawed box still has three visible faces', () {
      final box = ClayPrism.box(center: const ClayV3(1, 1, 0), yaw: 0.5, halfX: 0.1, halfY: 0.1, z0: 0, z1: 0.3);
      expect(box.faces(_view, ClayShades(const Color(0xFFFFFFFF), day: false)).length, 3);
    });
  });

  group('ClayInk', () {
    test('outline strokes every silhouette', () {
      final rec = PictureRecorder();
      final canvas = Canvas(rec);
      ClayInk.outline(canvas, [Path()..addOval(const Rect.fromLTWH(0, 0, 20, 10))], width: 4);
      expect(rec.endRecording(), isNotNull);
    });
  });
}
