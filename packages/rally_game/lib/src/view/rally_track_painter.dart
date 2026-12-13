/// Paints the Wind-Up Rally board: grass checker, road slabs, curbs, skid marks and drift
/// sparks, on a [RallyStage]. The slab look is written here after City Rush's tiles; this
/// package keeps its own copy and imports nothing from the host app.
///
/// Path budget: the whole scene, eight cars included, aims at about 400 paths a frame. The
/// ground is two paths, each road tile is at most four (two faces, top, outline), the curbs are
/// five, the skids one and the sparks two.
library;

import 'dart:math' as math;
import 'dart:ui' show Canvas, Color, Offset, Paint, PaintingStyle, Path, Rect, StrokeCap, StrokeJoin;

import 'package:toy_look/toy_look.dart';

import '../sim/rally_rules.dart';
import '../sim/rally_track.dart';
import '../sim/rally_view.dart';
import 'rally_detail.dart';
import 'rally_stage.dart';

/// The colors of the sparks behind a drifting car: tier 1 yellow-ish, tier 2 orange.
const rallySparkTier1 = CityPalette.gold;
const rallySparkTier2 = CityPalette.warn;

/// The dark of a skid mark.
const rallySkidColor = Color(0x59201848);

/// The most skid marks painted; older ones (earlier in the list) are dropped.
const rallyMaxSkids = 120;

/// The four district ids whose colors stripe the curbs, one per quarter of the loop.
const _curbDistricts = ['cog-hill', 'candy-harbour', 'pepper-park', 'lantern-ridge'];

/// The slab's depth in tiles, and how much darker its faces are than its top.
const _slabDepth = 0.07;
const _leftFaceDarken = 0.30;
const _rightFaceDarken = 0.46;

/// The ink outline width in design units, and the least it may be in screen pixels.
const _outlineUnits = 1.4;
const _minOutlinePx = 1.0;

/// The curb stripe's width in tiles, measured in from the road edge.
const _curbWidth = 0.13;

/// A skid mark's length along its heading and the gap between its two wheels, in tiles.
const _skidLength = 0.3;
const _skidTrack = 0.16;

/// Sparks per drifting car at normal and low detail, and how long one spark lives in seconds.
const _sparksNormal = 4;
const _sparksLow = 2;
const _sparkLife = 0.45;

/// One skid mark: where the car was and which way it pointed, in tile units and radians.
class RallySkid {
  const RallySkid(this.x, this.y, this.heading);

  final double x;
  final double y;
  final double heading;
}

/// Draws the track on [canvas]. Order: grass, road tiles back to front by x + y, curbs, skid
/// marks (normal detail only), then sparks for every car in [cars] with a drift tier.
void paintRallyTrack(
  Canvas canvas,
  RallyStage stage,
  RallyTrack track, {
  List<RallySkid> skids = const [],
  List<RallyCarView> cars = const [],
  RallyDetail detail = RallyDetail.normal,
  double time = 0,
}) {
  _paintGrass(canvas, stage);
  _paintRoad(canvas, stage, track, detail);
  _paintCurbs(canvas, stage, track);
  if (detail == RallyDetail.normal && skids.isNotEmpty) {
    _paintSkids(canvas, stage, skids);
  }
  _paintSparks(canvas, stage, cars, detail, time);
}

Path _quad(List<Offset> points) {
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  for (final p in points.skip(1)) {
    path.lineTo(p.dx, p.dy);
  }
  return path..close();
}

/// The four corners of tile ([x], [y]) on the screen, top, right, bottom, left, raised [height] tiles.
List<Offset> _diamond(RallyStage stage, int x, int y, [double height = 0]) => [
  stage.project(x.toDouble(), y.toDouble(), height),
  stage.project(x + 1.0, y.toDouble(), height),
  stage.project(x + 1.0, y + 1.0, height),
  stage.project(x.toDouble(), y + 1.0, height),
];

Paint _fill(Color color) => Paint()..color = color;

/// The board's ground: a checker in two paths, one per shade, the City board's deep indigo pair.
void _paintGrass(Canvas canvas, RallyStage stage) {
  final light = Path();
  final dark = Path();
  for (var y = 0; y < RallyRules.boardTiles; y++) {
    for (var x = 0; x < RallyRules.boardTiles; x++) {
      final target = (x + y).isEven ? light : dark;
      final d = _diamond(stage, x, y);
      target
        ..moveTo(d[0].dx, d[0].dy)
        ..lineTo(d[1].dx, d[1].dy)
        ..lineTo(d[2].dx, d[2].dy)
        ..lineTo(d[3].dx, d[3].dy)
        ..close();
    }
  }
  canvas.drawPath(light, _fill(CityPalette.board));
  canvas.drawPath(dark, _fill(CityPalette.tray));
}

/// Each road tile back to front: two faces below the top at normal detail, the top, its outline.
void _paintRoad(Canvas canvas, RallyStage stage, RallyTrack track, RallyDetail detail) {
  final order = [...track.roadCells]..sort((a, b) => (a.x + a.y).compareTo(b.x + b.y));
  final outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = math.max(_outlineUnits * stage.unit, _minOutlinePx)
    ..strokeJoin = StrokeJoin.round
    ..color = ToyColors.sunny.ink;
  final left = _fill(cityDarken(CityDayPalette.road, _leftFaceDarken));
  final right = _fill(cityDarken(CityDayPalette.road, _rightFaceDarken));
  final top = _fill(CityDayPalette.road);
  for (final t in order) {
    final upper = _diamond(stage, t.x, t.y);
    if (detail == RallyDetail.normal) {
      final lower = _diamond(stage, t.x, t.y, -_slabDepth);
      canvas.drawPath(_quad([upper[3], upper[2], lower[2], lower[3]]), left);
      canvas.drawPath(_quad([upper[2], upper[1], lower[1], lower[2]]), right);
    }
    final path = _quad(upper);
    canvas.drawPath(path, top);
    if (detail == RallyDetail.normal) {
      canvas.drawPath(path, outline);
    }
  }
}

/// Curb stripes along every road edge that borders grass: the first half of each edge in the
/// color of that quarter's district, the second half paper white. Five paths in all.
void _paintCurbs(Canvas canvas, RallyStage stage, RallyTrack track) {
  // Temporary: the cell adapter stays until the ribbon painter replaces it.
  final cells = track.roadCells;
  final road = {for (final t in cells) (t.x, t.y)};
  final district = [for (var q = 0; q < _curbDistricts.length; q++) Path()];
  final white = Path();
  // Per edge: the edge's two tile-space ends and the tile offset of the grass beyond it.
  const edges = [
    (ax: 0.0, ay: 0.0, bx: 1.0, by: 0.0, nx: 0, ny: -1),
    (ax: 1.0, ay: 0.0, bx: 1.0, by: 1.0, nx: 1, ny: 0),
    (ax: 1.0, ay: 1.0, bx: 0.0, by: 1.0, nx: 0, ny: 1),
    (ax: 0.0, ay: 1.0, bx: 0.0, by: 0.0, nx: -1, ny: 0),
  ];
  void addQuad(Path path, double ax, double ay, double bx, double by, double ix, double iy) {
    final a = stage.project(ax, ay);
    final b = stage.project(bx, by);
    final c = stage.project(bx + ix, by + iy);
    final d = stage.project(ax + ix, ay + iy);
    path
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx, b.dy)
      ..lineTo(c.dx, c.dy)
      ..lineTo(d.dx, d.dy)
      ..close();
  }

  for (final t in cells) {
    final at = track.nearestProgress(t.x + 0.5, t.y + 0.5);
    final quarter = math.min(at * _curbDistricts.length ~/ track.length, _curbDistricts.length - 1);
    for (final e in edges) {
      if (road.contains((t.x + e.nx, t.y + e.ny))) continue;
      final ix = -e.nx * _curbWidth;
      final iy = -e.ny * _curbWidth;
      final ax = t.x + e.ax;
      final ay = t.y + e.ay;
      final bx = t.x + e.bx;
      final by = t.y + e.by;
      final mx = (ax + bx) / 2;
      final my = (ay + by) / 2;
      addQuad(district[quarter], ax, ay, mx, my, ix, iy);
      addQuad(white, mx, my, bx, by, ix, iy);
    }
  }
  for (var q = 0; q < district.length; q++) {
    canvas.drawPath(district[q], _fill(CityPalette.districtColour(_curbDistricts[q])));
  }
  canvas.drawPath(white, _fill(CityPalette.paper));
}

/// The newest [rallyMaxSkids] skid marks as two short wheel lines each, in one stroked path.
void _paintSkids(Canvas canvas, RallyStage stage, List<RallySkid> skids) {
  final path = Path();
  final from = math.max(0, skids.length - rallyMaxSkids);
  for (var i = from; i < skids.length; i++) {
    final s = skids[i];
    final dx = math.cos(s.heading);
    final dy = math.sin(s.heading);
    for (final side in const [-1.0, 1.0]) {
      final ox = -dy * _skidTrack / 2 * side;
      final oy = dx * _skidTrack / 2 * side;
      final a = stage.project(s.x + ox - dx * _skidLength / 2, s.y + oy - dy * _skidLength / 2);
      final b = stage.project(s.x + ox + dx * _skidLength / 2, s.y + oy + dy * _skidLength / 2);
      path
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy);
    }
  }
  canvas.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(5 * stage.unit, 1.5)
      ..color = rallySkidColor,
  );
}

/// Small dots behind each drifting car, drifting back and up as they fade; one path per tier color.
void _paintSparks(Canvas canvas, RallyStage stage, List<RallyCarView> cars, RallyDetail detail, double time) {
  final count = detail == RallyDetail.normal ? _sparksNormal : _sparksLow;
  final tier1 = Path();
  final tier2 = Path();
  var any1 = false;
  var any2 = false;
  for (final car in cars) {
    if (car.driftTier <= 0) continue;
    final target = car.driftTier >= 2 ? tier2 : tier1;
    if (car.driftTier >= 2) {
      any2 = true;
    } else {
      any1 = true;
    }
    final dx = math.cos(car.heading);
    final dy = math.sin(car.heading);
    for (var k = 0; k < count; k++) {
      final age = ((time / _sparkLife) + k / count) % 1.0;
      final back = 0.3 + age * 0.45;
      final side = (k.isEven ? -1 : 1) * (0.08 + 0.04 * k);
      final tx = car.x - dx * back - dy * side;
      final ty = car.y - dy * back + dx * side;
      final centre = stage.project(tx, ty, 0.02 + age * 0.12);
      final radius = (6 - 4 * age) * stage.unit;
      target.addOval(Rect.fromCircle(center: centre, radius: radius));
    }
  }
  if (any1) canvas.drawPath(tier1, _fill(rallySparkTier1));
  if (any2) canvas.drawPath(tier2, _fill(rallySparkTier2));
}
