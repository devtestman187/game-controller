/// The clay Rally car body (new look, S2a): a hull and a head of clay ellipsoids, four wheels with hubs, two lamps, a
/// face and a smooth wind-up key, drawn live at the car's true heading, so a turn has no baked steps and no wobble.
///
/// Every part is a [ClayEllipsoid] from the toy_look clay toolkit: its outline is closed form, its lit point too, and
/// the ink outline is one batched stroke of the parts' ellipses drawn behind the fills (no Path.combine). Proportions
/// come from the approved side-by-side mockup (hull radii 0.58, 0.35, 0.21 of a Blender unit, 1.125 tiles each).
///
/// Budget per car: normal 18 paths and 8 circles by day (shadow, occlusion, outline, 14 part fills, smile; 2 highlights,
/// 2 eyes with glints, 2 cheeks), 2 more paths at night (the lamp glow). Low is 12 paths and 2 circles: one hard shadow,
/// the outline, the hull, head, the two near wheels, both lamps and the key; no blur, no highlights, no far wheels.
///
/// The roof accessory (S2b) is drawn at normal detail only, over the head: up to 4 more paths (ears and crown), the ink
/// outline stays one stroke. So normal is at most 22 paths by day and 24 at night. Inner ear paper uses `dayLit` and
/// stays cream at night. Bob, sparks, skids and the CPU badge are today's code paths and are not drawn here.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show BlurStyle, Canvas, Color, MaskFilter, Offset, Paint, PaintingStyle, Path, StrokeCap, StrokeJoin;

import 'package:toy_look/toy_look.dart';

import '../sim/rally_view.dart';
import 'rally_car_painter.dart' show RallyCarLook;
import 'rally_detail.dart';
import 'rally_lighting.dart' show rallyTreeShadowColor;
import 'rally_stage.dart';

/// Tiles per Blender unit, as the sprites were drawn in the game (0.45 / 1.16 * 2.9).
const _unitTiles = 0.45 / 1.16 * 2.9;

const _tyre = Color(0xFF2E2A4A);
const _hub = Color(0xFFFFF0C8);
const _brass = Color(0xFFE3AE3E);
const _lampGlow = Color(0xFFFFD27A);
const _lampNight = Color(0xFFFFF4D0);
const _cheek = Color(0xFFFF7FA8);
const _paper = Color(0xFFFFF0DC);
const _paperShade = Color(0xFFF0D8B8);
const _navy = Color(0xFF2B2A5A);
const _gold = Color(0xFFFFE08A);
const _white = Color(0xFFFFFFFF);

/// The night outline: the paper cream mixed halfway toward the ink, the darkest mix that keeps at least 3:1 against
/// the night road (measured 3.045:1 against `rallyV7RoadNight`).
const _nightRim = Color(0xFF8F8391);

/// The night rim is half its stroke wide, so 4 logical px of stroke is a 2 px rim.
const _nightRimMinWidth = 4.0;

/// The ink band outside the night rim is at least 2 logical px wide (G5; the test floor is 1.5).
const _nightInkMinBand = 2.0;

const _cpuMix = 0.3;
const _cpuGrey = Color(0xFF9A9A9A);
const _shadowBlurShare = 0.04;

/// One part in the car's own frame: center (forward u, sideways v, up z) and radii, all in Blender units.
class _Part {
  const _Part(
    this.u,
    this.v,
    this.z,
    this.ru,
    this.rv,
    this.rz,
    this.base, {
    this.outline = true,
    this.lamp = false,
    this.dayLit = false,
  });
  final double u, v, z, ru, rv, rz;
  final Color base;
  final bool outline, lamp;

  /// Keeps the day color at night (the cream paper parts of the accessories).
  final bool dayLit;
}

/// The roof accessory as groups of parts, in the car's frame. A group is drawn as one: its parts in order, the groups
/// far to near. [first] groups come before the sorted ones. [facing] says the car's front turns toward the viewer.
({List<List<_Part>> first, List<List<_Part>> sorted}) _accessoryGroups(
  ToyAccessory accessory,
  Color body, {
  required bool facing,
}) {
  const none = <List<_Part>>[];
  switch (accessory) {
    case ToyAccessory.ears:
      return (
        first: none,
        sorted: [
          for (final sd in const [-1.0, 1.0])
            [
              _Part(-0.02, sd * 0.16, 0.70, 0.075, 0.085, 0.09, body),
              _Part(0.04, sd * 0.16, 0.69, 0.035, 0.05, 0.055, _paper, outline: false, dayLit: true),
            ],
        ],
      );
    case ToyAccessory.antenna:
      return (
        first: none,
        sorted: [
          [
            const _Part(0, 0, 0.84, 0.014, 0.014, 0.10, _navy, outline: false),
            const _Part(0, 0, 0.97, 0.05, 0.05, 0.05, _paper),
          ],
        ],
      );
    case ToyAccessory.bow:
      return (
        first: none,
        sorted: [
          [
            for (final sd in const [-1.0, 1.0]) _Part(-0.02, 0.13 + sd * 0.085, 0.72, 0.05, 0.07, 0.035, _paper),
            const _Part(-0.02, 0.13, 0.73, 0.03, 0.03, 0.03, _paperShade),
          ],
        ],
      );
    case ToyAccessory.cap:
      const dome = _Part(-0.02, 0, 0.66, 0.20, 0.20, 0.12, _paper);
      const brim = _Part(0.17, 0, 0.64, 0.12, 0.17, 0.025, _navy);
      return (
        first: none,
        sorted: [
          facing ? [dome, brim] : [brim, dome],
        ],
      );
    case ToyAccessory.crown:
      return (
        first: [
          [const _Part(0, 0, 0.71, 0.15, 0.15, 0.04, _gold)],
        ],
        sorted: [
          for (final pt in const [(0.10, 0.0), (-0.05, -0.09), (-0.05, 0.09)])
            [_Part(pt.$1, pt.$2, 0.79, 0.03, 0.03, 0.07, _gold)],
        ],
      );
    case ToyAccessory.tuft:
      return (
        first: none,
        sorted: [
          for (final v in const [(-0.07, 0.75, 0.06), (0.0, 0.79, 0.07), (0.07, 0.76, 0.06)])
            [_Part(0, v.$1, v.$2, 0.05, 0.045, v.$3, _navy, outline: false)],
        ],
      );
  }
}

/// Draws the clay car body of [car] with [look] at [yaw] radians, [lift] height tiles up (the bob), scaled by [scale].
/// [keyAngle] turns the wind-up key about the car's long axis.
void paintRallyClayCar(
  Canvas canvas,
  RallyStage stage,
  RallyCarView car,
  RallyCarLook look, {
  required double yaw,
  required double lift,
  required double scale,
  required RallyDetail detail,
  required bool daylight,
  required double keyAngle,
}) {
  final normal = detail == RallyDetail.normal;
  final view = ClayView((x, y, h) => stage.project(x, y, h + lift));
  final k = _unitTiles * scale;
  final cosY = math.cos(yaw), sinY = math.sin(yaw);
  final base = look.cpu ? Color.lerp(look.body, _cpuGrey, _cpuMix)! : look.body;

  ClayEllipsoid ellipsoid(_Part p) => ClayEllipsoid.yawed(
    center: ClayV3(car.x + (p.u * cosY - p.v * sinY) * k, car.y + (p.u * sinY + p.v * cosY) * k, p.z * k),
    yaw: yaw,
    radii: ClayV3(p.ru * k, p.rv * k, p.rz * k),
  );

  // Which side's wheels are toward the viewer: +1 for the +v side.
  final nearSide = cosY - sinY > 0 ? 1.0 : -1.0;
  // The face and the lamps are on the front: they show when the front turns toward the viewer.
  final facing = cosY + sinY > 1e-6;

  final parts = <_Part>[
    _Part(0.10, 0, 0.27, 0.58, 0.35, 0.21, base),
    _Part(0, 0, 0.50, 0.24, 0.24, 0.24, base),
    for (final u in const [0.44, -0.26])
      for (final sd in const [-1.0, 1.0])
        if (normal || sd == nearSide) ...[
          _Part(u, sd * 0.27, 0.13, 0.13, 0.05, 0.13, _tyre),
          if (normal && sd == nearSide) _Part(u, sd * 0.32, 0.13, 0.06, 0.015, 0.06, _hub, outline: false),
        ],
    for (final sd in const [-1.0, 1.0])
      _Part(0.59, sd * 0.16, 0.30, 0.04, 0.06, 0.055, _hub, outline: false, lamp: true),
    // The wind-up key: a stem, a hub and two lobes turning about the long axis.
    const _Part(-0.49, 0, 0.34, 0.11, 0.03, 0.03, _brass),
    const _Part(-0.60, 0, 0.34, 0.03, 0.045, 0.045, _brass),
    for (var i = 0; i < 2; i++)
      _Part(
        -0.60,
        0.085 * math.cos(keyAngle + i * math.pi),
        0.34 + 0.085 * math.sin(keyAngle + i * math.pi),
        0.022,
        0.05,
        0.05,
        _brass,
      ),
  ];
  final bodies = [for (final p in parts) ellipsoid(p)];

  // The accessory (normal detail only; low draws none): its groups, far to near, drawn over the head.
  final groups = <List<_Part>>[];
  if (normal) {
    final acc = _accessoryGroups(look.accessory, base, facing: facing);
    final sorted = [...acc.sorted]
      ..sort((a, b) => _depth(ellipsoid(a.first).center).compareTo(_depth(ellipsoid(b.first).center)));
    groups
      ..addAll(acc.first)
      ..addAll(sorted);
  }
  final accessoryBodies = [
    for (final g in groups) [for (final p in g) ellipsoid(p)],
  ];

  final unit = (stage.project(car.x + cosY * k, car.y + sinY * k) - stage.project(car.x, car.y)).distance;
  final tw = stage.tileWidth;

  // Ground shadow of the hull along the sun: soft at normal, hard at low.
  bodies.first.paintShadow(
    canvas,
    view,
    color: rallyTreeShadowColor(daylight: daylight),
    blur: normal ? tw * _shadowBlurShare : 0,
  );

  // The ink outline: every outlined part's ellipse in one stroke, drawn behind all the fills.
  final silhouettes = Path();
  for (var i = 0; i < parts.length; i++) {
    if (parts[i].outline) silhouettes.addPath(bodies[i].outline(view).path, Offset.zero);
  }
  for (var g = 0; g < groups.length; g++) {
    for (var i = 0; i < groups[g].length; i++) {
      if (groups[g][i].outline) silhouettes.addPath(accessoryBodies[g][i].outline(view).path, Offset.zero);
    }
  }
  // Day: the dark ink. Night: a light warm rim, twice the minimum width (the rim is half the stroke), so the car
  // reads against the dark road.
  final width = math.max(daylight ? 2.0 : _nightRimMinWidth, unit * 0.06);
  if (daylight) {
    ClayInk.outline(canvas, [silhouettes], width: width);
  } else {
    // G5: first the same outline once more in the ink, wider by a band on each side, so a thin dark line shows outside
    // the light rim (the rim alone is under 3:1 on the road bevel band, the boost pad and the puddle). The band is
    // max(2.0, unit * 0.03) logical px, the same unit scaling as the rim; low detail keeps it.
    final band = math.max(_nightInkMinBand, unit * 0.03);
    canvas.drawPath(
      silhouettes,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width + 2 * band
        ..strokeJoin = StrokeJoin.round
        ..color = ClayInk.color,
    );
    canvas.drawPath(
      silhouettes,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeJoin = StrokeJoin.round
        ..color = _nightRim,
    );
  }

  // Parts far to near: the farther the viewer-side depth, the earlier.
  final order = List<int>.generate(parts.length, (i) => i)
    ..sort((a, b) => _depth(bodies[a].center).compareTo(_depth(bodies[b].center)));
  for (final i in order) {
    final p = parts[i], body = bodies[i];
    if (i == 1 && normal) {
      // Soft shade where the head sits on the hull.
      canvas.drawPath(
        body.outline(view).path.shift(Offset(0, unit * 0.035)),
        Paint()
          ..color = ClayInk.color.withValues(alpha: 0.28)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, unit * 0.03),
      );
    }
    if (p.lamp) {
      _paintLamp(canvas, view, body, daylight: daylight, normal: normal);
    } else {
      body.paint(canvas, view, ClayShades(p.base, day: daylight), highlight: normal && i < 2 ? 0.6 : 0);
    }
    if (i == 1 && facing) _paintFace(canvas, view, car, cosY, sinY, k, daylight: daylight, normal: normal);
  }
  for (var g = 0; g < groups.length; g++) {
    for (var i = 0; i < groups[g].length; i++) {
      final p = groups[g][i];
      accessoryBodies[g][i].paint(canvas, view, ClayShades(p.base, day: daylight, dayLit: p.dayLit), highlight: 0);
    }
  }
}

double _depth(ClayV3 c) => c.dot(ClayView.viewer);

void _paintLamp(Canvas canvas, ClayView view, ClayEllipsoid body, {required bool daylight, required bool normal}) {
  if (daylight) {
    body.paint(canvas, view, ClayShades(_hub, day: true), highlight: 0);
    return;
  }
  // Night: the glow is on the lamp heads only.
  final path = body.outline(view).path;
  if (normal) {
    canvas.drawPath(
      path,
      Paint()
        ..color = _lampGlow.withValues(alpha: 0.9)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
  }
  canvas.drawPath(path, Paint()..color = _lampNight);
}

/// Eyes with glints, a smile and cheeks on the head's front; low draws the two eye dots only.
void _paintFace(
  Canvas canvas,
  ClayView view,
  RallyCarView car,
  double cosY,
  double sinY,
  double k, {
  required bool daylight,
  required bool normal,
}) {
  const rh = 0.24;
  // A point on the head's front, side and up in Blender units from the head's center.
  ClayV3 onHead(double side, double up) {
    final fwd = math.sqrt(math.max(0, rh * rh - side * side - up * up));
    return ClayV3(car.x + (fwd * cosY - side * sinY) * k, car.y + (fwd * sinY + side * cosY) * k, (0.50 + up) * k);
  }

  final ev = ClayV3(-sinY, cosY, 0);
  const upV = ClayV3(0, 0, 1);
  const ink = ClayInk.color;
  for (final sd in const [-1.0, 1.0]) {
    final p = onHead(sd * 0.11, 0.055);
    final c = view.project(p);
    if (!normal) {
      canvas.drawCircle(c, math.max(1.0, (view.project(p + upV * (0.049 * k)) - c).distance), Paint()..color = ink);
      continue;
    }
    final a = view.project(p + ev * (0.035 * k)) - c;
    final b = view.project(p + upV * (0.049 * k)) - c;
    canvas.save();
    canvas.transform(Float64List.fromList([a.dx, a.dy, 0, 0, b.dx, b.dy, 0, 0, 0, 0, 1, 0, c.dx, c.dy, 0, 1]));
    canvas.drawCircle(Offset.zero, 1, Paint()..color = ink);
    canvas.drawCircle(Offset(-0.32 * sd, 0.38), 0.34, Paint()..color = _white);
    canvas.restore();
  }
  if (!normal) return;
  final smile = Path();
  for (var i = 0; i <= 12; i++) {
    final t = -1 + 2 * i / 12;
    final q = view.project(onHead(0.075 * t, -0.03 - 0.035 * (1 - t * t)));
    i == 0 ? smile.moveTo(q.dx, q.dy) : smile.lineTo(q.dx, q.dy);
  }
  final unit = (view.project(ClayV3(car.x + k, car.y, 0)) - view.project(ClayV3(car.x, car.y, 0))).distance;
  canvas.drawPath(
    smile,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, unit * 0.024)
      ..strokeCap = StrokeCap.round
      ..color = ink,
  );
  for (final sd in const [-1.0, 1.0]) {
    canvas.drawCircle(
      view.project(onHead(sd * 0.15, -0.02)),
      math.max(1.0, unit * 0.03),
      Paint()..color = _cheek.withValues(alpha: daylight ? 0.45 : 0.3),
    );
  }
}
