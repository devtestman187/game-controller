/// Paints the Wind-Up Rally items on the road: boost pads, bolts, shields, puddles and cones,
/// the rabbit's warning stripe and the rabbit itself. What to draw comes from a [RallyView]: the
/// track's item list, each car's `takenItems` and the rabbit fields. There are no words; every
/// item is a shape and a color.
///
/// Path budget at normal detail (low in brackets): pad 3 (2), bolt 2 (1) and a shadow oval, shield
/// 3 (1), puddle 2 (1), cone 4 (2), the warning stripe 2 (1) and the rabbit 2 (1). Loop A holds 14
/// items, about 37 paths, so the whole layer is at most about 42 with the rabbit.
///
/// Under the clay look (a [RallyClayScenery] passed as `clay`, new look only) the bolt, shield, cone and rabbit are one cached
/// picture each (the bolt and shield and the rabbit keep a shadow oval at normal detail), and the pad, puddle and warning
/// stripe are live flat clay shapes: pad 4-5 draws (2 at low), puddle 3 (1), stripe 2 (1). Loop A's layer is about 37 draws.
///
/// Draw order: the caller draws the track first, then this layer, then the cars. Inside the layer:
/// the warning stripe (flat on the road), the items back to front by `x + y`, then the rabbit.
library;

import 'dart:math' as math;
import 'dart:ui' show Canvas, Color, Offset, Paint, PaintingStyle, Path, Rect, StrokeJoin;

import 'package:toy_look/toy_look.dart';

import '../sim/rally_rules.dart';
import '../sim/rally_track.dart';
import '../sim/rally_view.dart';
import 'rally_art.dart' show RallySpriteSet;
import 'rally_clay_scenery.dart';
import 'rally_detail.dart';
import 'rally_item_sprites.dart';
import 'rally_lighting.dart' show rallyTreeShadowColor;
import 'rally_stage.dart';

/// World position (tile units) of [spec] on [track]: the centerline point at its progress,
/// moved [RallyItemSpec.lateral] tiles to the right of the heading.
RallyVec rallyItemPosition(RallyTrack track, RallyItemSpec spec) {
  final p = track.pointAt(spec.progress);
  final t = track.tangentAt(spec.progress);
  return RallyVec(p.dx - t.dy * spec.lateral, p.dy + t.dx * spec.lateral);
}

/// The indexes (track item order) of the items to draw: all of them, except a bolt, shield or
/// cone that every car in [view] has taken this lap. With no cars nothing counts as taken.
List<int> rallyVisibleItems(RallyView view) {
  final items = view.track.items;
  return [
    for (var i = 0; i < items.length; i++)
      if (!_takenByAll(view, i, items[i].kind)) i,
  ];
}

bool _takenByAll(RallyView view, int index, RallyItemKind kind) {
  if (kind == RallyItemKind.pad || kind == RallyItemKind.puddle) return false;
  if (view.cars.isEmpty) return false;
  return view.cars.every((c) => c.takenItems.contains(index));
}

const _outlineShare = 0.011;
const _minOutlinePx = 1.0;

/// How high a bolt or shield floats over the road in tiles, and how much it bobs.
const _floatHeight = 0.3;
const _bobTiles = 0.03;

/// The rabbit's warning stripe: half its length along the road and the road's half width.
const _stripeHalfLength = 0.3;

/// How far the dark bars slant sideways across the stripe, in tiles.
const _barSlant = 0.25;

/// Draws the items, the rabbit's warning and the rabbit for [view] on [canvas]. [time] is the
/// sim clock in seconds: the rabbit's warning blink and hop keep it. [lightTime] (default [time]) is the light clock
/// for the item bob. At [RallyDetail.low] each item is fewer paths and nothing bobs. [daylight] takes City's day
/// shadow (violet) instead of the night navy for every item and the rabbit. With an items group [sprites] the bolt, shield,
/// cone and rabbit draw from it (a kind whose sprites are missing stays code); the pad, puddle and warning stripe are
/// always code. [rabbitFacesLeft] mirrors the rabbit sprite, which faces screen-right; today's code rabbit always faces right.
void paintRallyItems(
  Canvas canvas,
  RallyStage stage,
  RallyView view, {
  RallyDetail detail = RallyDetail.normal,
  double time = 0,
  double? lightTime,
  bool daylight = false,
  double carSize = 1,
  RallySpriteSet? sprites,
  bool rabbitFacesLeft = false,
  RallyClayScenery? clay,
}) {
  final normal = detail == RallyDetail.normal;
  final light = lightTime ?? time;
  final track = view.track;
  final shadow = rallyTreeShadowColor(daylight: daylight);
  final shades = clay == null ? null : ClayShades(CityPalette.warn, day: daylight);
  if (view.rabbitWarning) {
    _paintWarning(canvas, stage, track, view.rabbitWarningRemaining, time, normal, carSize, shades);
  }
  final drawn = [
    for (final i in rallyVisibleItems(view))
      (index: i, spec: track.items[i], at: rallyItemPosition(track, track.items[i])),
  ]..sort((a, b) => (a.at.dx + a.at.dy).compareTo(b.at.dx + b.at.dy));
  for (final item in drawn) {
    final frame = _Frame(stage, track, item.spec, item.at, shadow, carSize);
    final bob = normal ? _bobTiles * math.sin(light * 3 + item.index) : 0.0;
    if (clay != null) {
      _paintClayItem(canvas, clay, frame, item.spec.kind, normal, bob, daylight);
      continue;
    }
    final key = rallyItemSpriteKey(item.spec.kind);
    if (sprites != null &&
        key != null &&
        paintRallyItemSprite(
          canvas,
          sprites,
          key,
          ground: frame.centre(),
          lift: item.spec.kind == RallyItemKind.cone ? 0 : bob * carSize * stage.tileWidth,
          tileWidth: stage.tileWidth,
          scale: carSize,
          daylight: daylight,
        )) {
      continue;
    }
    switch (item.spec.kind) {
      case RallyItemKind.pad:
        _paintPad(canvas, frame, normal);
      case RallyItemKind.bolt:
        _paintBolt(canvas, frame, normal, bob);
      case RallyItemKind.shield:
        _paintShield(canvas, frame, normal, bob);
      case RallyItemKind.puddle:
        _paintPuddle(canvas, frame, normal);
      case RallyItemKind.cone:
        _paintCone(canvas, frame, normal);
    }
  }
  if (view.rabbitActive) {
    final c = _crossing(track);
    if (clay != null) {
      final hop = (normal ? math.sin(time * 9).abs() * 0.12 : 0.0) * carSize * stage.tileWidth;
      final foot = stage.project(c.x, c.y);
      if (normal) _shadow(canvas, foot, stage.tileWidth * carSize, 0.15, shadow);
      _paintClayPicture(canvas, clay, 'rabbit', stage, foot, lift: hop, scale: carSize, daylight: daylight);
      return;
    }
    if (sprites != null &&
        paintRallyItemSprite(
          canvas,
          sprites,
          rallyRabbitSpriteKey,
          ground: stage.project(c.x, c.y),
          lift: (normal ? math.sin(time * 9).abs() * 0.12 : 0.0) * carSize * stage.tileWidth,
          tileWidth: stage.tileWidth,
          scale: carSize,
          daylight: daylight,
          mirror: rabbitFacesLeft,
        )) {
      return;
    }
    _paintRabbit(canvas, stage, track, time, normal, shadow, carSize);
  }
}

/// An item's place and the road's direction there, to turn road-frame points into screen points.
class _Frame {
  _Frame(this.stage, RallyTrack track, RallyItemSpec spec, this.at, this.shadow, this.scale)
    : tx = track.tangentAt(spec.progress).dx,
      ty = track.tangentAt(spec.progress).dy;

  final RallyStage stage;
  final RallyVec at;

  /// The car-size factor: items shrink in place about their spot.
  final double scale;

  /// The ground shadow's color: City's violet by day, the navy at night.
  final Color shadow;

  /// The heading (unit); the right of it is (-ty, tx).
  final double tx;
  final double ty;

  double get tile => stage.tileWidth * scale;

  /// The screen point [u] tiles ahead and [v] tiles right of the item, [h] tiles up (all scaled).
  Offset road(double u, double v, [double h = 0]) =>
      stage.project(at.dx + tx * u * scale - ty * v * scale, at.dy + ty * u * scale + tx * v * scale, h * scale);

  /// The screen point of the item's spot raised [h] tiles (scaled).
  Offset centre([double h = 0]) => stage.project(at.dx, at.dy, h * scale);
}

Path _polygon(Iterable<Offset> points) {
  final path = Path();
  var first = true;
  for (final p in points) {
    if (first) {
      path.moveTo(p.dx, p.dy);
      first = false;
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  return path..close();
}

Paint _fill(Color c) => Paint()..color = c;

Paint _line(Color c, double width) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeJoin = StrokeJoin.round
  ..strokeWidth = width;

double _ink(double tile) => math.max(_minOutlinePx, tile * _outlineShare);

void _shadow(Canvas canvas, Offset foot, double tile, double radius, Color color) {
  canvas.drawOval(Rect.fromCenter(center: foot, width: radius * tile * 2, height: radius * tile), _fill(color));
}

/// A boost pad: an orange plate on the road with a block arrow along the road, its wide head
/// ahead and its narrow shaft behind, pointing the way to drive.
void _paintPad(Canvas canvas, _Frame f, bool normal) {
  final plate = _polygon([f.road(-0.42, -0.6), f.road(0.42, -0.6), f.road(0.42, 0.6), f.road(-0.42, 0.6)]);
  canvas.drawPath(plate, _fill(CityPalette.warn));
  if (normal) canvas.drawPath(plate, _line(CityPalette.ink, _ink(f.tile)));
  final arrow = _polygon([
    f.road(-0.4, -0.12),
    f.road(0.05, -0.12),
    f.road(0.05, -0.32),
    f.road(0.4, 0),
    f.road(0.05, 0.32),
    f.road(0.05, 0.12),
    f.road(-0.4, 0.12),
  ]);
  canvas.drawPath(arrow, _fill(CityPalette.paper));
}

/// A bolt: a gold lightning shape floating above the road.
void _paintBolt(Canvas canvas, _Frame f, bool normal, double bob) {
  final c = f.centre(_floatHeight + bob);
  final t = f.tile;
  const pts = [
    Offset(0.0, 0.30),
    Offset(0.12, 0.30),
    Offset(0.04, 0.08),
    Offset(0.13, 0.08),
    Offset(-0.06, -0.30),
    Offset(-0.02, -0.02),
    Offset(-0.11, -0.02),
  ];
  final bolt = _polygon([for (final p in pts) c + Offset(p.dx * t, -p.dy * t)]);
  if (normal) _shadow(canvas, f.centre(), t, 0.12, f.shadow);
  canvas.drawPath(bolt, _fill(CityPalette.gold));
  if (normal) canvas.drawPath(bolt, _line(CityPalette.ink, _ink(t)));
}

/// A shield: a blue badge floating above the road, with a shine.
void _paintShield(Canvas canvas, _Frame f, bool normal, double bob) {
  final c = f.centre(_floatHeight + bob);
  final t = f.tile;
  Offset p(double x, double y) => c + Offset(x * t, -y * t);
  final shield = Path()
    ..moveTo(p(-0.12, 0.15).dx, p(-0.12, 0.15).dy)
    ..lineTo(p(0.12, 0.15).dx, p(0.12, 0.15).dy)
    ..lineTo(p(0.12, -0.02).dx, p(0.12, -0.02).dy)
    ..quadraticBezierTo(p(0.12, -0.13).dx, p(0.12, -0.13).dy, p(0, -0.2).dx, p(0, -0.2).dy)
    ..quadraticBezierTo(p(-0.12, -0.13).dx, p(-0.12, -0.13).dy, p(-0.12, -0.02).dx, p(-0.12, -0.02).dy)
    ..close();
  if (normal) _shadow(canvas, f.centre(), t, 0.12, f.shadow);
  canvas.drawPath(shield, _fill(CityPalette.sky));
  if (!normal) return;
  canvas.drawPath(shield, _line(CityPalette.ink, _ink(t)));
  canvas.drawPath(
    _polygon([p(-0.08, 0.11), p(-0.02, 0.11), p(-0.02, -0.04), p(-0.08, -0.04)]),
    _fill(CityPalette.paper),
  );
}

/// A puddle: a flat blue blob on the road with a small shine.
void _paintPuddle(Canvas canvas, _Frame f, bool normal) {
  const sides = 12;
  final blob = _polygon([
    for (var i = 0; i < sides; i++)
      f.road(
        math.cos(2 * math.pi * i / sides) * (0.5 + 0.08 * math.sin(i * 2.3)),
        math.sin(2 * math.pi * i / sides) * (0.42 + 0.07 * math.cos(i * 1.7)),
      ),
  ]);
  canvas.drawPath(blob, _fill(CityPalette.water));
  if (!normal) return;
  canvas.drawPath(
    _polygon([f.road(-0.2, -0.12), f.road(0.02, -0.18), f.road(0.1, -0.06), f.road(-0.12, -0.02)]),
    _fill(CityPalette.paper.withValues(alpha: 0.8)),
  );
}

/// A cone: an orange cone with a white stripe on a square foot.
void _paintCone(Canvas canvas, _Frame f, bool normal) {
  final t = f.tile;
  final base = f.centre();
  final apex = f.centre(0.34);
  final foot = _polygon([f.road(-0.15, -0.15), f.road(0.15, -0.15), f.road(0.15, 0.15), f.road(-0.15, 0.15)]);
  final body = _polygon([base + Offset(-0.12 * t, 0), apex, base + Offset(0.12 * t, 0)]);
  canvas.drawPath(foot, _fill(CityPalette.woodDark));
  canvas.drawPath(body, _fill(CityPalette.warn));
  if (!normal) return;
  final low = f.centre(0.1);
  final high = f.centre(0.2);
  canvas.drawPath(
    _polygon([
      low + Offset(-0.085 * t, 0),
      high + Offset(-0.055 * t, 0),
      high + Offset(0.055 * t, 0),
      low + Offset(0.085 * t, 0),
    ]),
    _fill(CityPalette.paper),
  );
  canvas.drawPath(body, _line(CityPalette.ink, _ink(t)));
}

/// How thick the clay pad slab is, in true tiles (a flat slab on the road).
const _clayPadThickness = 0.065;

/// One clay item (the new look). The bolt, shield and cone are one cached picture each (the bolt and shield float, so
/// they bob and keep a shadow oval at normal detail); the pad and the puddle lie flat on the road and are drawn live.
void _paintClayItem(
  Canvas canvas,
  RallyClayScenery clay,
  _Frame f,
  RallyItemKind kind,
  bool normal,
  double bob,
  bool daylight,
) {
  switch (kind) {
    case RallyItemKind.pad:
      _paintClayPad(canvas, f, normal, daylight);
    case RallyItemKind.puddle:
      _paintClayPuddle(canvas, f, normal, daylight);
    case RallyItemKind.bolt || RallyItemKind.shield:
      if (normal) _shadow(canvas, f.centre(), f.tile, 0.12, f.shadow);
      _paintClayPicture(
        canvas,
        clay,
        kind.name,
        f.stage,
        f.centre(),
        lift: bob * f.tile,
        scale: f.scale,
        daylight: daylight,
      );
    case RallyItemKind.cone:
      _paintClayPicture(canvas, clay, 'cone', f.stage, f.centre(), scale: f.scale, daylight: daylight);
  }
}

/// Draws the cached picture [key] with its foot at [foot], raised [lift] px and shrunk about the foot by [scale].
void _paintClayPicture(
  Canvas canvas,
  RallyClayScenery clay,
  String key,
  RallyStage stage,
  Offset foot, {
  double lift = 0,
  double scale = 1,
  required bool daylight,
}) {
  final at = foot.translate(0, -lift);
  if (scale == 1) {
    clay.paint(canvas, stage, key, at, daylight: daylight);
    return;
  }
  canvas
    ..save()
    ..translate(at.dx, at.dy)
    ..scale(scale, scale);
  clay.paint(canvas, stage, key, Offset.zero, daylight: daylight);
  canvas.restore();
}

/// A clay boost pad: a flat orange slab with lit top and shaded sides, and a dark block arrow on the top. Normal detail
/// adds the ink outline behind the slab; low detail is the top and the arrow.
void _paintClayPad(Canvas canvas, _Frame f, bool normal, bool daylight) {
  final shades = ClayShades(CityPalette.warn, day: daylight);
  final view = ClayView((x, y, h) => f.stage.project(x, y, h));
  Offset world(double u, double v) =>
      Offset(f.at.dx + f.tx * u * f.scale - f.ty * v * f.scale, f.at.dy + f.ty * u * f.scale + f.tx * v * f.scale);
  final slab = ClayPrism(
    footprint: [world(-0.42, -0.6), world(0.42, -0.6), world(0.42, 0.6), world(-0.42, 0.6)],
    z0: 0,
    z1: _clayPadThickness * f.scale,
  );
  final faces = slab.faces(view, shades);
  final top = faces.firstWhere((face) => face.normal.z > 0.5);
  if (normal) {
    final outline = Path();
    for (final face in faces) {
      outline.addPath(face.path, Offset.zero);
    }
    canvas.drawPath(outline, _line(CityPalette.ink, 2 * _ink(f.tile)));
    for (final face in faces) {
      if (!identical(face, top)) canvas.drawPath(face.path, _fill(face.color));
    }
  }
  canvas.drawPath(top.path, _fill(top.color));
  final h = _clayPadThickness * ClayView.heightFactor;
  final arrow = _polygon([
    f.road(-0.4, -0.12, h),
    f.road(0.05, -0.12, h),
    f.road(0.05, -0.32, h),
    f.road(0.4, 0, h),
    f.road(0.05, 0.32, h),
    f.road(0.05, 0.12, h),
    f.road(-0.4, 0.12, h),
  ]);
  canvas.drawPath(arrow, _fill(CityPalette.ink));
}

/// A clay puddle: a flat blue blob with a darker rim, a lit body and a small shine. Low detail is the body alone.
void _paintClayPuddle(Canvas canvas, _Frame f, bool normal, bool daylight) {
  const sides = 12;
  final shades = ClayShades(CityPalette.water, day: daylight);
  Path blob(double scale, double shift) => _polygon([
    for (var i = 0; i < sides; i++)
      f.road(
        shift + math.cos(2 * math.pi * i / sides) * (0.5 + 0.08 * math.sin(i * 2.3)) * scale,
        shift + math.sin(2 * math.pi * i / sides) * (0.42 + 0.07 * math.cos(i * 1.7)) * scale,
      ),
  ]);
  if (normal) canvas.drawPath(blob(1, 0), _fill(shades.dark));
  canvas.drawPath(blob(normal ? 0.86 : 1, normal ? -0.02 : 0), _fill(normal ? shades.lit : shades.mid));
  if (!normal) return;
  canvas.drawPath(
    _polygon([f.road(-0.2, -0.12), f.road(0.02, -0.18), f.road(0.1, -0.06), f.road(-0.12, -0.02)]),
    _fill(CityPalette.paper.withValues(alpha: 0.8)),
  );
}

/// Where the rabbit crosses: the road point at its progress and the road's direction there.
({double x, double y, double tx, double ty}) _crossing(RallyTrack track) {
  final p = track.pointAt(track.rabbitProgress);
  final t = track.tangentAt(track.rabbitProgress);
  return (x: p.dx, y: p.dy, tx: t.dx, ty: t.dy);
}

/// The warning: a stripe across the whole road where the rabbit will cross, with dark slanted
/// bars, blinking faster as the time runs out.
void _paintWarning(
  Canvas canvas,
  RallyStage stage,
  RallyTrack track,
  double remaining,
  double time,
  bool normal,
  double scale, [
  ClayShades? clayShades,
]) {
  final c = _crossing(track);
  final half = RallyRules.roadWidthTiles / 2;
  Offset at(double u, double v) =>
      stage.project(c.x + c.tx * u * scale - c.ty * v * scale, c.y + c.ty * u * scale + c.tx * v * scale);
  final blink = 0.5 + 0.5 * math.sin(time * (10 + 6 * (1 - remaining / RallyRules.rabbitWarnSeconds).clamp(0.0, 1.0)));
  final band = _polygon([
    at(-_stripeHalfLength, -half),
    at(_stripeHalfLength, -half),
    at(_stripeHalfLength, half),
    at(-_stripeHalfLength, half),
  ]);
  // Under the clay look the band is the clay orange's lit shade and the bars are the ink, a little stronger.
  final bandColor = clayShades?.lit ?? CityPalette.warn;
  canvas.drawPath(band, _fill(bandColor.withValues(alpha: normal ? 0.55 + 0.4 * blink : 0.9)));
  if (!normal) return;
  final bars = Path();
  const count = 4;
  for (var i = 0; i < count; i++) {
    final v0 = -half + (2 * half) * (i + 0.15) / count;
    final v1 = -half + (2 * half) * (i + 0.65) / count;
    bars.addPath(
      _polygon([
        at(-_stripeHalfLength, v0),
        at(-_stripeHalfLength, v1),
        at(_stripeHalfLength, v1 + _barSlant),
        at(_stripeHalfLength, v0 + _barSlant),
      ]),
      Offset.zero,
    );
  }
  canvas.drawPath(bars, _fill(CityPalette.ink.withValues(alpha: clayShades == null ? 0.7 : 0.85)));
}

/// The rabbit: a round white body with long ears, hopping on the crossing.
void _paintRabbit(
  Canvas canvas,
  RallyStage stage,
  RallyTrack track,
  double time,
  bool normal,
  Color shadow,
  double scale,
) {
  final c = _crossing(track);
  final t = stage.tileWidth * scale;
  final hop = normal ? math.sin(time * 9).abs() * 0.12 : 0.0;
  final foot = stage.project(c.x, c.y);
  final body = stage.project(c.x, c.y, (0.14 + hop) * scale);
  final r = 0.15 * t;
  if (normal) _shadow(canvas, foot, t, 0.15, shadow);
  final path = Path()
    ..addOval(Rect.fromCircle(center: body, radius: r))
    ..addOval(Rect.fromCenter(center: body + Offset(-r * 0.45, -r * 1.55), width: r * 0.5, height: r * 1.3))
    ..addOval(Rect.fromCenter(center: body + Offset(r * 0.45, -r * 1.55), width: r * 0.5, height: r * 1.3));
  canvas.drawPath(path, _fill(CityPalette.paper));
  if (!normal) return;
  canvas.drawPath(path, _line(CityPalette.ink, _ink(t)));
  canvas.drawCircle(body + Offset(r * 0.4, -r * 0.15), r * 0.14, _fill(CityPalette.ink));
}
