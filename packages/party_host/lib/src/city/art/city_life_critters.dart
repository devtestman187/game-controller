/// The critters of the City Rush map life (maplife2 slice 3): three rabbits that hop between grass cells and pause,
/// a flock of three birds that crosses the board in a loose V about every 20 s (about one crossing in three lands on
/// a grass cell for 3 s, then takes off), and one cat that strolls a short loop and sits.
///
/// Everything is a pure function of time. The rabbits and the cat walk a seeded line of adjacent open grass cells
/// out and back, so a straight line between two waypoints never leaves open ground; the birds fly high, and come
/// down only onto a seeded open cell. Open means: not a road, a district, the Plaza, a tree, or a lamp spot (bush
/// cells are fine). At t = 0 the rabbits and the cat rest at their first waypoint and no flock is over the board,
/// which is the still frame.
library;

import 'dart:math' as math;
import 'dart:ui' show Canvas, Offset, Paint, PaintingStyle, Path, Rect, StrokeCap, StrokeJoin;

import 'package:toy_look/toy_look.dart';

import 'city_grid.dart';
import 'city_layout.dart';
import 'city_life_lamps.dart';
import 'city_props.dart';

/// What a critter is, in the order they are listed: rabbits, the cat, then the birds.
enum CityCritterKind { rabbit, cat, bird }

/// One critter at one moment: its place on the ground in tile coordinates, its height above the ground in tile
/// widths, [face] (+1 looks to the right on the screen, -1 to the left), whether it is on the move, and [flap]
/// (-1 to 1) for a bird's wings.
typedef CityCritter = ({
  CityCritterKind kind,
  int index,
  double gx,
  double gy,
  double height,
  double face,
  bool moving,
  double flap,
});

/// One critter on the screen: the ground point under it and the point it is drawn at (lifted by its height).
typedef CityCritterShape = ({CityCritter critter, Offset base, Offset pos});

/// The rabbits, and how long one hop lasts; the pause between hops is 1 to 3 s.
const cityRabbitCount = 3;
const cityRabbitHopSeconds = 0.4;
const _rabbitPauseMin = 1.0;
const _rabbitPauseMax = 3.0;
const _rabbitPeakTiles = 0.25;
const _rabbitWalkCells = 5;

/// The cat's walking speed in tiles per second and its sit of 4 to 8 s.
const cityCatSpeedTilesPerSecond = 0.3;
const _catSitMin = 4.0;
const _catSitMax = 8.0;
const _catWalkCells = 4;

/// A flock leaves every [cityBirdPeriodSeconds], the first at [cityBirdFirstSeconds]; one crossing in three lands and
/// sits for [cityBirdLandSeconds]. A bird below [cityBirdLowTiles] is over the cell it lands on.
const cityBirdPeriodSeconds = 20.0;
const cityBirdFirstSeconds = 2.0;
const cityBirdLandSeconds = 3.0;
const cityBirdLowTiles = 0.15;
const _birdCount = 3;
const _birdCruiseTiles = 0.9;
const _birdBobTiles = 0.08;
const _birdLegTiles = 14.0;
const _birdCrossSeconds = 10.0;
const _birdLegSeconds = 7.0;
const _birdDescentTilesPerTile = 0.6;
const _groupSize = 3;

/// A flock bird's place in the V in tiles (back along its heading, then across), and its own spot on the landing
/// cell; the leader goes first.
const _vOffsets = [(back: 0.0, side: 0.0), (back: -0.7, side: 0.6), (back: -0.7, side: -0.6)];
const _landOffsets = [(0.0, 0.0), (-0.2, 0.12), (0.2, -0.12)];

const _seed = 20261209;
const _mask = 0x7fffffff;
const _jitterTiles = 0.2;

/// A seeded number from 0 up to (not including) 1 for the three keys.
double _rand(int a, [int b = 0, int c = 0]) {
  var s = (a * 7919 + b * 104729 + c * 1299709 + _seed) & _mask;
  for (var i = 0; i < 3; i++) {
    s = (s * 1103515245 + 12345) & _mask;
    s ^= s >> 13;
  }
  return (s >> 8) / (1 << 23);
}

List<CityCell> _buildOpenCells() {
  final closed = <CityCell>{
    for (final road in cityRoadCells.values) ...road,
    for (final block in cityDistrictBlocks.values)
      for (var dy = 0; dy < 2; dy++)
        for (var dx = 0; dx < 2; dx++) (gx: block.gx + dx, gy: block.gy + dy),
    for (var gx = 0; gx < cityGridSide; gx++)
      for (var gy = 0; gy < cityGridSide; gy++)
        if (isCityPlazaCell((gx: gx, gy: gy))) (gx: gx, gy: gy),
    ...cityTreeCells(),
    for (final spot in cityLampSpots()) ...[spot.cell, spot.open],
  };
  return List.unmodifiable([
    for (var gx = 0; gx < cityGridSide; gx++)
      for (var gy = 0; gy < cityGridSide; gy++)
        if (!closed.contains((gx: gx, gy: gy))) (gx: gx, gy: gy),
  ]);
}

final List<CityCell> _openCells = _buildOpenCells();
final Set<CityCell> _openSet = Set.unmodifiable(_openCells);

/// A seeded line of [length] adjacent open cells, none in [used] (which grows by the cells taken), or an empty list.
List<CityCell> _walk(int key, int length, Set<CityCell> used) {
  const sides = [(dx: 1, dy: 0), (dx: 0, dy: 1), (dx: -1, dy: 0), (dx: 0, dy: -1)];
  for (var attempt = 0; attempt < 200; attempt++) {
    final start = _openCells[(_rand(key, attempt) * _openCells.length).floor()];
    if (used.contains(start)) continue;
    final line = <CityCell>[start];
    while (line.length < length) {
      final last = line.last;
      final next = [
        for (final s in sides)
          if (_openSet.contains((gx: last.gx + s.dx, gy: last.gy + s.dy)) &&
              !used.contains((gx: last.gx + s.dx, gy: last.gy + s.dy)) &&
              !line.contains((gx: last.gx + s.dx, gy: last.gy + s.dy)))
            (gx: last.gx + s.dx, gy: last.gy + s.dy),
      ];
      if (next.isEmpty) break;
      line.add(next[(_rand(key, attempt, line.length) * next.length).floor()]);
    }
    if (line.length == length) {
      used.addAll(line);
      return line;
    }
  }
  return const [];
}

/// A critter that waits at a waypoint, moves to the next, waits, and so on along a seeded line out and back. Its
/// cycle is the sum of its steps, so its place at any time needs only the few steps of one cycle.
class _Route {
  _Route(this.points, {required this.pauseMin, required this.pauseMax, required this.key, required this.moveSeconds}) {
    final last = points.length - 1;
    final order = [for (var i = 0; i <= last; i++) i, for (var i = last - 1; i >= 1; i--) i];
    _from = order;
    _pauses = [for (var n = 0; n < order.length; n++) pauseMin + (pauseMax - pauseMin) * _rand(key, 900, n)];
    _moves = [
      for (var n = 0; n < order.length; n++) moveSeconds(points[order[n]], points[order[(n + 1) % order.length]]),
    ];
    cycle = [for (var n = 0; n < order.length; n++) _pauses[n] + _moves[n]].fold(0.0, (a, b) => a + b);
  }

  final List<Offset> points;
  final double pauseMin;
  final double pauseMax;
  final int key;
  final double Function(Offset from, Offset to) moveSeconds;
  late final List<int> _from;
  late final List<double> _pauses;
  late final List<double> _moves;
  late final double cycle;

  /// Where the critter is at [t]: its tile position, how far through its move it is (null while it waits), and
  /// which way it looks.
  ({Offset at, double? move, double face}) at(double t) {
    var left = t % cycle;
    for (var n = 0; n < _from.length; n++) {
      final from = points[_from[n]];
      final to = points[_from[(n + 1) % _from.length]];
      final d = to - from;
      final face = d.dx - d.dy >= 0 ? 1.0 : -1.0;
      if (left < _pauses[n]) return (at: from, move: null, face: face);
      left -= _pauses[n];
      if (left < _moves[n]) {
        final u = left / _moves[n];
        return (at: Offset.lerp(from, to, u)!, move: u, face: face);
      }
      left -= _moves[n];
    }
    final to = points[_from[0]];
    return (at: to, move: null, face: 1.0);
  }
}

Offset _spot(CityCell cell, int key, int i) => Offset(
  cell.gx + 0.5 + (_rand(key, 500, i) - 0.5) * 2 * _jitterTiles,
  cell.gy + 0.5 + (_rand(key, 600, i) - 0.5) * 2 * _jitterTiles,
);

final ({List<_Route> rabbits, _Route cat}) _routes = _buildRoutes();

({List<_Route> rabbits, _Route cat}) _buildRoutes() {
  final used = <CityCell>{};
  _Route build(int key, int cells, double pauseMin, double pauseMax, double Function(Offset, Offset) moveSeconds) {
    final line = _walk(key, cells, used);
    return _Route(
      [for (var i = 0; i < line.length; i++) _spot(line[i], key, i)],
      pauseMin: pauseMin,
      pauseMax: pauseMax,
      key: key,
      moveSeconds: moveSeconds,
    );
  }

  final rabbits = [
    for (var r = 0; r < cityRabbitCount; r++)
      build(10 + r, _rabbitWalkCells, _rabbitPauseMin, _rabbitPauseMax, (a, b) => cityRabbitHopSeconds),
  ];
  final cat = build(20, _catWalkCells, _catSitMin, _catSitMax, (a, b) => (b - a).distance / cityCatSpeedTilesPerSecond);
  return (rabbits: rabbits, cat: cat);
}

bool _landsAt(int crossing) {
  final group = crossing ~/ _groupSize;
  return crossing % _groupSize == (_rand(group, 77) * _groupSize).floor();
}

List<CityCritter> _birds(double t) {
  final since = t - cityBirdFirstSeconds;
  if (since < 0) return const [];
  final k = (since / cityBirdPeriodSeconds).floor();
  final s = since - k * cityBirdPeriodSeconds;
  final lands = _landsAt(k);
  final length = lands ? 2 * _birdLegSeconds + cityBirdLandSeconds : _birdCrossSeconds;
  if (s >= length) return const [];
  // The heading is across the screen, left to right or right to left, turned a little by a seeded angle.
  final turn = (_rand(k, 2) - 0.5) * 0.7;
  final sign = _rand(k, 1) < 0.5 ? 1.0 : -1.0;
  final base = const Offset(math.sqrt1_2, -math.sqrt1_2) * sign;
  final dir = Offset(
    base.dx * math.cos(turn) - base.dy * math.sin(turn),
    base.dx * math.sin(turn) + base.dy * math.cos(turn),
  );
  final across = Offset(-dir.dy, dir.dx);
  final face = dir.dx - dir.dy >= 0 ? 1.0 : -1.0;
  final cell = _openCells[(_rand(k, 3) * _openCells.length).floor()];
  final centre = Offset(4 + 5 * _rand(k, 4), 4 + 5 * _rand(k, 5));
  return [
    for (var i = 0; i < _birdCount; i++)
      () {
        final v = dir * _vOffsets[i].back + across * _vOffsets[i].side;
        final bob = _birdBobTiles * math.sin(2 * math.pi * t / 1.3 + i * 1.7);
        final cruise = _birdCruiseTiles + bob;
        final flap = math.sin(t * 14 + i * 2.1);
        Offset pos;
        var height = cruise;
        var moving = true;
        if (!lands) {
          final start = centre - dir * _birdLegTiles + v;
          pos = start + dir * (2 * _birdLegTiles * s / _birdCrossSeconds);
        } else {
          final land = Offset(cell.gx + 0.5 + _landOffsets[i].$1, cell.gy + 0.5 + _landOffsets[i].$2);
          if (s < _birdLegSeconds) {
            final u = s / _birdLegSeconds;
            final start = land - dir * _birdLegTiles + v;
            pos = start + (land - start) * (1 - (1 - u) * (1 - u));
          } else if (s < _birdLegSeconds + cityBirdLandSeconds) {
            pos = land;
          } else {
            final u = (s - _birdLegSeconds - cityBirdLandSeconds) / _birdLegSeconds;
            final end = land + dir * _birdLegTiles + v;
            pos = land + (end - land) * (u * u);
          }
          height = math.min(cruise, _birdDescentTilesPerTile * (pos - land).distance);
          moving = height > 0;
        }
        return (
          kind: CityCritterKind.bird,
          index: i,
          gx: pos.dx,
          gy: pos.dy,
          height: height,
          face: face,
          moving: moving,
          flap: moving ? flap : 0.0,
        );
      }(),
  ];
}

/// Every critter at clock time [t], in tile coordinates: the three rabbits, the cat, and the three birds while a flock
/// is over the board. A pure function: the same [t] always gives the same list.
List<CityCritter> cityCritters(double t) {
  final result = <CityCritter>[];
  for (var r = 0; r < cityRabbitCount; r++) {
    final s = _routes.rabbits[r].at(t);
    final u = s.move;
    var height = u == null ? 0.0 : _rabbitPeakTiles * 4 * u * (1 - u);
    if (height < 1e-6) height = 0.0;
    result.add((
      kind: CityCritterKind.rabbit,
      index: r,
      gx: s.at.dx,
      gy: s.at.dy,
      height: height,
      face: s.face,
      moving: u != null,
      flap: 0.0,
    ));
  }
  final cat = _routes.cat.at(t);
  result.add((
    kind: CityCritterKind.cat,
    index: 0,
    gx: cat.at.dx,
    gy: cat.at.dy,
    height: 0.0,
    face: cat.face,
    moving: cat.move != null,
    flap: 0.0,
  ));
  result.addAll(_birds(t));
  return result;
}

/// Whether [c] is a bird in the air (it draws above the plants); a landed bird, a rabbit and the cat are on the ground.
bool cityCritterFlies(CityCritter c) => c.kind == CityCritterKind.bird && c.height > 0;

/// The depth a ground critter sorts by with the plants: gx + gy.
double cityCritterDepth(CityCritter c) => c.gx + c.gy;

/// Every critter at [t] on [layout]'s stage. A pure function.
List<CityCritterShape> cityCritterFrame(double t, CityLayout layout) {
  final stage = layout.stage;
  return [
    for (final c in cityCritters(t))
      (critter: c, base: stage.project(c.gx, c.gy), pos: stage.project(c.gx, c.gy, c.height)),
  ];
}

const _outlineTiles = 0.012;

Paint _stroke(double width) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round
  ..color = CityPalette.ink;

/// Draws [shapes] on [canvas] in order, as small flat toys in the map's palette: a rabbit is a pale mound with a
/// head, two ears and a tail, the cat a warm gold body with pointed ears and a tail, a bird two ink wings over a
/// small body. Two or three shapes each.
void paintCityCritters(Canvas canvas, CityLayout layout, List<CityCritterShape> shapes) {
  final tile = layout.tileSize;
  final line = _stroke(_outlineTiles * tile);
  final rabbitFill = Paint()..color = cityMix(CityPalette.paper, CityPalette.ink, 0.1);
  final catFill = Paint()..color = cityDarken(CityPalette.gold, 0.1);
  final birdFill = Paint()..color = cityMix(CityPalette.ink, CityPalette.paper, 0.2);
  final tailFill = Paint()..color = CityPalette.paper;
  for (final shape in shapes) {
    final c = shape.critter;
    final p = shape.pos;
    final f = c.face;
    switch (c.kind) {
      case CityCritterKind.rabbit:
        final stretch = c.height > 0 ? 1.12 : 1.0;
        final body = Path()
          ..addOval(
            Rect.fromCenter(center: p + Offset(0, -0.07 * tile), width: 0.2 * tile * stretch, height: 0.13 * tile),
          )
          ..addOval(
            Rect.fromCenter(center: p + Offset(f * 0.1 * tile, -0.125 * tile), width: 0.1 * tile, height: 0.09 * tile),
          )
          ..addOval(
            Rect.fromCenter(center: p + Offset(f * 0.085 * tile, -0.2 * tile), width: 0.03 * tile, height: 0.1 * tile),
          )
          ..addOval(
            Rect.fromCenter(center: p + Offset(f * 0.12 * tile, -0.195 * tile), width: 0.03 * tile, height: 0.1 * tile),
          );
        canvas.drawPath(body, rabbitFill);
        canvas.drawPath(body, line);
        canvas.drawCircle(p + Offset(-f * 0.1 * tile, -0.085 * tile), 0.032 * tile, tailFill);
      case CityCritterKind.cat:
        final sitting = !c.moving;
        final body = Path()
          ..addOval(
            Rect.fromCenter(
              center: p + Offset(0, sitting ? -0.085 * tile : -0.075 * tile),
              width: (sitting ? 0.16 : 0.28) * tile,
              height: (sitting ? 0.17 : 0.13) * tile,
            ),
          )
          ..addOval(
            Rect.fromCenter(
              center: p + Offset(f * (sitting ? 0.03 : 0.15) * tile, -0.17 * tile),
              width: 0.11 * tile,
              height: 0.09 * tile,
            ),
          );
        final headX = f * (sitting ? 0.03 : 0.15) * tile;
        for (final side in const [-1.0, 1.0]) {
          final ear = p + Offset(headX + side * 0.035 * tile, -0.2 * tile);
          body.addPolygon([
            ear,
            ear + Offset(side * 0.02 * tile, -0.06 * tile),
            ear + Offset(-side * 0.02 * tile, -0.025 * tile),
          ], true);
        }
        canvas.drawPath(body, catFill);
        canvas.drawPath(body, line);
        final tailBase = p + Offset(-f * (sitting ? 0.08 : 0.14) * tile, -0.07 * tile);
        final tail = Path()
          ..moveTo(tailBase.dx, tailBase.dy)
          ..quadraticBezierTo(
            tailBase.dx - f * 0.08 * tile,
            tailBase.dy - 0.02 * tile,
            tailBase.dx - f * 0.1 * tile,
            tailBase.dy - 0.11 * tile,
          );
        canvas.drawPath(tail, _stroke(0.03 * tile)..color = cityDarken(CityPalette.gold, 0.1));
      case CityCritterKind.bird:
        final wing = c.flap * 0.07 * tile;
        final folded = !c.moving;
        final span = (folded ? 0.07 : 0.15) * tile;
        final wings = Path()
          ..moveTo(p.dx - span, p.dy + (folded ? -0.01 * tile : wing))
          ..lineTo(p.dx, p.dy)
          ..lineTo(p.dx + span, p.dy + (folded ? -0.01 * tile : wing));
        canvas.drawPath(wings, _stroke(0.026 * tile));
        canvas.drawCircle(p + Offset(0, -0.015 * tile), 0.035 * tile, birdFill);
    }
  }
}
