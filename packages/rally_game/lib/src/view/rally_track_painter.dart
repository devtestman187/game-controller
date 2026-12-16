/// Paints the Wind-Up Rally board: grass checker, the road ribbon, curbs, skid marks and drift
/// sparks, on a [RallyStage]. The slab look is written here after City Rush's tiles; this
/// package keeps its own copy and imports nothing from the host app.
///
/// The road is one ribbon: the dense centerline offset by half the road width each way, drawn
/// through the stage's projection. Path budget: the whole scene, eight cars included, aims at
/// about 400 paths a frame. The ground is two paths, the road is five (two faces, top, outline,
/// dashes), the curbs are five, the skids one and the
/// sparks two.
library;

import 'dart:math' as math;
import 'dart:ui' show Canvas, Color, Offset, Paint, PaintingStyle, Path, PathFillType, Rect, StrokeCap, StrokeJoin;

import 'package:toy_look/toy_look.dart';

import '../sim/rally_rules.dart';
import '../sim/rally_track.dart';
import '../sim/rally_view.dart';
import 'rally_clay_ground.dart';
import 'rally_detail.dart';
import 'rally_stage.dart';
import 'rally_v7_look.dart';

/// The colors of the sparks behind a drifting car: tier 1 yellow-ish, tier 2 orange.
const rallySparkTier1 = CityPalette.gold;
const rallySparkTier2 = CityPalette.warn;

/// The dark of a skid mark: City's tree-shadow rule, the violet by day and the night navy by night.
Color rallySkidColor({bool daylight = false}) => daylight ? ToyLight.shadowViolet : ToyLight.nightTreeShadow;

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

/// The curb stripe's width in tiles, measured in from the road edge, and how many ribbon steps
/// (a quarter tile each) one stripe spans before the color flips from district to white.
const _curbWidth = 0.13;
const _curbStripeSteps = 2;

/// The center dashes: half width in tiles, and the ribbon steps one dash spans and one dash plus
/// its gap spans.
const _dashHalfWidth = 0.04;
const _dashSteps = 2;
const _dashPeriodSteps = 4;

/// The ribbon is sampled about this often along the loop, in tiles.
const _ribbonStep = 0.25;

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

/// The road ribbon's two edges in tile units, sampled at equal arc-length steps of about a
/// quarter tile. [left] and [right] are the points half the road width to the left and right of
/// the heading; [progress] is each sample's arc length. The loop is closed implicitly: the last
/// sample joins the first.
typedef RallyRoadEdges = ({List<Offset> left, List<Offset> right, List<double> progress});

/// The edges the painter draws for [track]; they sit exactly where the sim puts the road edge.
RallyRoadEdges rallyRoadEdgePoints(RallyTrack track) {
  final n = math.max(3, (track.length / _ribbonStep).ceil());
  final step = track.length / n;
  final half = track.roadWidth / 2;
  final left = <Offset>[];
  final right = <Offset>[];
  final progress = <double>[];
  for (var i = 0; i < n; i++) {
    final p = i * step;
    final c = track.pointAt(p);
    final t = track.tangentAt(p);
    // Right of the heading is (-ty, tx) with y growing down.
    left.add(Offset(c.dx + t.dy * half, c.dy - t.dx * half));
    right.add(Offset(c.dx - t.dy * half, c.dy + t.dx * half));
    progress.add(p);
  }
  return (left: left, right: right, progress: progress);
}

/// Draws the track on [canvas]. Order: grass, the road ribbon, curbs, skid marks (normal detail
/// only), then sparks for every car in [cars] with a drift tier.
void paintRallyTrack(
  Canvas canvas,
  RallyStage stage,
  RallyTrack track, {
  List<RallySkid> skids = const [],
  List<RallyCarView> cars = const [],
  RallyDetail detail = RallyDetail.normal,
  double time = 0,
  bool daylight = false,
  double carSize = 1,
  bool newLook = false,
  RallyClayGround? clay,
}) {
  if (clay != null) {
    // The clay look: the cached ground tiles (board rim, grass, road and curbs) in place of the per-frame paths.
    clay.paint(canvas, stage, track, daylight: daylight);
  } else {
    if (newLook) {
      _paintGrassV7(canvas, stage, daylight: daylight);
    } else {
      _paintGrass(canvas, stage, daylight: daylight);
    }
    final edges = rallyRoadEdgePoints(track);
    _paintRoad(canvas, stage, track, edges, detail, newLook: newLook, daylight: daylight);
    _paintCurbs(canvas, stage, track, edges, newLook: newLook, daylight: daylight);
  }
  if (detail == RallyDetail.normal && skids.isNotEmpty) {
    _paintSkids(canvas, stage, skids, rallySkidColor(daylight: daylight), carSize);
  }
  _paintSparks(canvas, stage, cars, detail, time, carSize);
}

/// Adds a closed four-point polygon to [path].
void _addQuad(Path path, Offset a, Offset b, Offset c, Offset d) {
  path
    ..moveTo(a.dx, a.dy)
    ..lineTo(b.dx, b.dy)
    ..lineTo(c.dx, c.dy)
    ..lineTo(d.dx, d.dy)
    ..close();
}

/// The four corners of tile ([x], [y]) on the screen, top, right, bottom, left, raised [height] tiles.
List<Offset> _diamond(RallyStage stage, int x, int y, [double height = 0]) => [
  stage.project(x.toDouble(), y.toDouble(), height),
  stage.project(x + 1.0, y.toDouble(), height),
  stage.project(x + 1.0, y + 1.0, height),
  stage.project(x.toDouble(), y + 1.0, height),
];

Paint _fill(Color color) => Paint()..color = color;

/// The board's ground: a checker in two paths, one per shade. At night the City board's deep indigo pair; by day
/// ([daylight]) City's day grass, light and dark.
void _paintGrass(Canvas canvas, RallyStage stage, {required bool daylight}) {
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
  canvas.drawPath(light, _fill(daylight ? CityDayPalette.grassLight : CityPalette.board));
  canvas.drawPath(dark, _fill(daylight ? CityDayPalette.grassDark : CityPalette.tray));
}

/// The new look's ground: every tile in its v7 shade ([rallyV7GrassLevel]), five paths, one per shade.
void _paintGrassV7(Canvas canvas, RallyStage stage, {required bool daylight}) {
  final shades = [for (var s = 0; s < 5; s++) Path()];
  for (var y = 0; y < RallyRules.boardTiles; y++) {
    for (var x = 0; x < RallyRules.boardTiles; x++) {
      final d = _diamond(stage, x, y);
      shades[rallyV7GrassLevel(x, y) + 2]
        ..moveTo(d[0].dx, d[0].dy)
        ..lineTo(d[1].dx, d[1].dy)
        ..lineTo(d[2].dx, d[2].dy)
        ..lineTo(d[3].dx, d[3].dy)
        ..close();
    }
  }
  for (var s = 0; s < 5; s++) {
    canvas.drawPath(shades[s], _fill(rallyV7GrassColor(s - 2, daylight: daylight)));
  }
}

/// The ribbon on the screen: faces below the top at normal detail (the two near edges, one path
/// per shade), the top as one ring path, its ink outline, and the center dashes. With [newLook] the surface is the v7
/// road, by day or at night before the tint.
void _paintRoad(
  Canvas canvas,
  RallyStage stage,
  RallyTrack track,
  RallyRoadEdges edges,
  RallyDetail detail, {
  bool newLook = false,
  bool daylight = false,
}) {
  final roadColour = newLook ? (daylight ? rallyV7RoadDay : rallyV7RoadNight) : CityDayPalette.road;
  final n = edges.progress.length;
  final step = track.length / n;
  Offset up(Offset p) => stage.project(p.dx, p.dy);
  Offset down(Offset p) => stage.project(p.dx, p.dy, -_slabDepth);

  if (detail == RallyDetail.normal) {
    final leftShade = Path();
    final rightShade = Path();
    for (final side in [edges.left, edges.right]) {
      for (var i = 0; i < n; i++) {
        final a = side[i];
        final b = side[(i + 1) % n];
        final c = track.pointAt(edges.progress[i] + step / 2);
        // The outward direction at this piece, from the centerline to the edge.
        final ox = (a.dx + b.dx) / 2 - c.dx;
        final oy = (a.dy + b.dy) / 2 - c.dy;
        // Only the pieces that face the viewer (down the screen) show a face.
        if (ox + oy <= 0) continue;
        _addQuad(oy >= ox ? leftShade : rightShade, up(a), up(b), down(b), down(a));
      }
    }
    canvas.drawPath(leftShade, _fill(cityDarken(roadColour, _leftFaceDarken)));
    canvas.drawPath(rightShade, _fill(cityDarken(roadColour, _rightFaceDarken)));
  }

  // The top is a ring: the left edge loop and the right edge loop, filled even-odd.
  final top = Path()..fillType = PathFillType.evenOdd;
  for (final side in [edges.left, edges.right]) {
    final first = up(side[0]);
    top.moveTo(first.dx, first.dy);
    for (var i = 1; i < n; i++) {
      final p = up(side[i]);
      top.lineTo(p.dx, p.dy);
    }
    top.close();
  }
  canvas.drawPath(top, _fill(roadColour));
  if (detail == RallyDetail.normal) {
    canvas.drawPath(
      top,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(_outlineUnits * stage.unit, _minOutlinePx)
        ..strokeJoin = StrokeJoin.round
        ..color = ToyColors.sunny.ink,
    );
  }

  // Center dashes: short quads along the centerline, one path.
  final dashes = Path();
  for (var i = 0; i < n; i += _dashPeriodSteps) {
    final pts = <Offset>[];
    final back = <Offset>[];
    for (var k = 0; k <= _dashSteps; k++) {
      final p = (i + k) * step;
      final c = track.pointAt(p);
      final t = track.tangentAt(p);
      pts.add(up(Offset(c.dx + t.dy * _dashHalfWidth, c.dy - t.dx * _dashHalfWidth)));
      back.add(up(Offset(c.dx - t.dy * _dashHalfWidth, c.dy + t.dx * _dashHalfWidth)));
    }
    final all = [...pts, ...back.reversed];
    dashes.moveTo(all.first.dx, all.first.dy);
    for (final p in all.skip(1)) {
      dashes.lineTo(p.dx, p.dy);
    }
    dashes.close();
  }
  canvas.drawPath(dashes, _fill(CityPalette.paper.withValues(alpha: 0.85)));
}

/// Curb stripes along both ribbon edges, inside the road edge: stripes alternate between the
/// district color of that quarter of the loop (by arc length) and paper white. Five paths. With [newLook] the four
/// colors are the v7 corner colours and the white is the cream curb top.
void _paintCurbs(
  Canvas canvas,
  RallyStage stage,
  RallyTrack track,
  RallyRoadEdges edges, {
  bool newLook = false,
  bool daylight = false,
}) {
  final n = edges.progress.length;
  final half = track.roadWidth / 2;
  final district = [for (var q = 0; q < _curbDistricts.length; q++) Path()];
  final white = Path();
  final inset = _curbWidth / half;
  Offset at(Offset p) => stage.project(p.dx, p.dy);
  Offset inner(Offset edge, Offset centre) =>
      Offset(edge.dx + (centre.dx - edge.dx) * inset, edge.dy + (centre.dy - edge.dy) * inset);

  final centres = [
    for (var i = 0; i < n; i++)
      Offset((edges.left[i].dx + edges.right[i].dx) / 2, (edges.left[i].dy + edges.right[i].dy) / 2),
  ];
  for (var i = 0; i < n; i++) {
    final j = (i + 1) % n;
    final quarter = math.min(
      (edges.progress[i] / track.length * _curbDistricts.length).floor(),
      _curbDistricts.length - 1,
    );
    final target = (i ~/ _curbStripeSteps).isEven ? district[quarter] : white;
    for (final side in [edges.left, edges.right]) {
      _addQuad(target, at(side[i]), at(side[j]), at(inner(side[j], centres[j])), at(inner(side[i], centres[i])));
    }
  }
  for (var q = 0; q < district.length; q++) {
    canvas.drawPath(district[q], _fill(newLook ? rallyV7Stripes[q] : CityPalette.districtColour(_curbDistricts[q])));
  }
  canvas.drawPath(white, _fill(newLook ? (daylight ? rallyV7CurbDay : rallyV7CurbNight) : CityPalette.paper));
}

/// The newest [rallyMaxSkids] skid marks as two short wheel lines each, in one stroked path.
void _paintSkids(Canvas canvas, RallyStage stage, List<RallySkid> skids, Color color, double carSize) {
  final length = _skidLength * carSize;
  final track = _skidTrack * carSize;
  final path = Path();
  final from = math.max(0, skids.length - rallyMaxSkids);
  for (var i = from; i < skids.length; i++) {
    final s = skids[i];
    final dx = math.cos(s.heading);
    final dy = math.sin(s.heading);
    for (final side in const [-1.0, 1.0]) {
      final ox = -dy * track / 2 * side;
      final oy = dx * track / 2 * side;
      final a = stage.project(s.x + ox - dx * length / 2, s.y + oy - dy * length / 2);
      final b = stage.project(s.x + ox + dx * length / 2, s.y + oy + dy * length / 2);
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
      ..color = color,
  );
}

/// Small dots behind each drifting car, drifting back and up as they fade; one path per tier color.
void _paintSparks(
  Canvas canvas,
  RallyStage stage,
  List<RallyCarView> cars,
  RallyDetail detail,
  double time,
  double carSize,
) {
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
      final back = (0.3 + age * 0.45) * carSize;
      final side = (k.isEven ? -1 : 1) * (0.08 + 0.04 * k) * carSize;
      final tx = car.x - dx * back - dy * side;
      final ty = car.y - dy * back + dx * side;
      final centre = stage.project(tx, ty, (0.02 + age * 0.12) * carSize);
      final radius = (6 - 4 * age) * stage.unit;
      target.addOval(Rect.fromCircle(center: centre, radius: radius));
    }
  }
  if (any1) canvas.drawPath(tier1, _fill(rallySparkTier1));
  if (any2) canvas.drawPath(tier2, _fill(rallySparkTier2));
}
