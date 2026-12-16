/// The New look roads (City Rush look, slice D): the locked v7 toy-town road surface with cream curbs on both sides and
/// rounded corners where a road turns. Only used while the New look switch is on; the old tiles never read this file.
///
/// A built tile is the road surface with its curbs; the owner's stud goes over it, so the owner's colour still shows.
/// An unbuilt tile has the same joined shape (open sides, rounded turns, curbs) with a muted sunken paving, a faint
/// dashed centre line and a joint at each cell edge, so a road of empty slots reads as one path and is told apart
/// from a built tile at a glance.
///
/// The night values are the pre-tint paint of the ground values file. These tiles are drawn above the dusk tint, so at
/// night they are composited with the same tint here, which is the color the ground under the tint shows.
library;

import 'dart:math' as math;
import 'dart:ui' show Canvas, Color, Offset, Paint, PaintingStyle, Path, StrokeJoin;

import 'package:toy_look/toy_look.dart';

import 'city_grid.dart';
import 'city_v7_palette.dart';

// The road colours are defined in city_v7_palette.dart; cityV7RoadNight keeps its existing importers working.
export 'city_v7_palette.dart' show cityV7RoadNight;

/// How wide a curb is, as a share of a tile, and how round an outer corner is where a road turns.
const cityV7CurbShare = 0.11;
const cityV7CornerRadius = 0.32;

/// The curb's thin inner line (so the cream curb reads against the cream road): its darkening share and width.
const _curbLineDarken = 0.16;
const _lineUnits = 1.2;
const _minLinePx = 0.75;

/// An unbuilt tile's joints and centre dashes: how much darker than the paving by day, how opaque the dash colour is by
/// night, and the length of a dash and of its gap in line widths.
const _jointDarken = 0.14;
const _jointNightAlpha = 0.45;
const _dashLines = 3.0;

/// Points per rounded corner.
const _arcSteps = 7;

/// The color of [paint] (the pre-tint night value) as the board shows it: unchanged by day, under the night tint at night.
Color cityV7Lit(Color paint, {required bool daylight}) =>
    daylight ? paint : Color.alphaBlend(ToyLight.nightTint, paint);

/// Which sides of tile [index] of a road are open, as (gx low, gx high, gy low, gy high): a side is closed where the
/// next or the previous tile of the same road touches it, open (and curbed) everywhere else.
List<bool> cityV7OpenSides(List<CityCell> cells, int index) {
  final cell = cells[index];
  final open = [true, true, true, true];
  for (final other in [if (index > 0) cells[index - 1], if (index + 1 < cells.length) cells[index + 1]]) {
    if (other.gx == cell.gx - 1 && other.gy == cell.gy) open[0] = false;
    if (other.gx == cell.gx + 1 && other.gy == cell.gy) open[1] = false;
    if (other.gy == cell.gy - 1 && other.gx == cell.gx) open[2] = false;
    if (other.gy == cell.gy + 1 && other.gx == cell.gx) open[3] = false;
  }
  return open;
}

/// The outline of a tile on the screen. [inset] is how far each side (gx low, gx high, gy low, gy high) is drawn in
/// from the tile's edge; a corner is rounded by [radius] where both of its sides are in [round].
///
/// Each point also says whether the stretch to the next one lies on a side in [lined] (the curb's inner line is drawn
/// only there, never across the road where two tiles meet).
List<({Offset p, bool line})> _outline(
  CityStage stage,
  CityCell cell,
  List<double> inset,
  List<bool> round,
  double radius, {
  List<bool> lined = const [false, false, false, false],
}) {
  final xLo = cell.gx + inset[0];
  final xHi = cell.gx + 1 - inset[1];
  final yLo = cell.gy + inset[2];
  final yHi = cell.gy + 1 - inset[3];
  // Corners in travel order; each has its two sides, its inward direction and whether the side it arrives on is a gx side.
  final corners = <({double x, double y, int sideX, int sideY, double ix, double iy, bool xFirst})>[
    (x: xLo, y: yLo, sideX: 0, sideY: 2, ix: 1, iy: 1, xFirst: true),
    (x: xHi, y: yLo, sideX: 1, sideY: 2, ix: -1, iy: 1, xFirst: false),
    (x: xHi, y: yHi, sideX: 1, sideY: 3, ix: -1, iy: -1, xFirst: true),
    (x: xLo, y: yHi, sideX: 0, sideY: 3, ix: 1, iy: -1, xFirst: false),
  ];
  // The side each corner's last point runs along to the next corner.
  const sideAfter = [2, 1, 3, 0];
  final points = <({Offset p, bool line})>[];
  for (var k = 0; k < corners.length; k++) {
    final c = corners[k];
    final after = lined[sideAfter[k]];
    if (!(round[c.sideX] && round[c.sideY]) || radius <= 0) {
      points.add((p: stage.project(c.x, c.y), line: after));
      continue;
    }
    final centreX = c.x + c.ix * radius;
    final centreY = c.y + c.iy * radius;
    for (var s = 0; s <= _arcSteps; s++) {
      final t = (c.xFirst ? s : _arcSteps - s) / _arcSteps * math.pi / 2;
      points.add((
        p: stage.project(centreX - c.ix * radius * math.cos(t), centreY - c.iy * radius * math.sin(t)),
        line: s < _arcSteps || after,
      ));
    }
  }
  return points;
}

Path _path(List<({Offset p, bool line})> points) => Path()..addPolygon([for (final q in points) q.p], true);

/// The stretches of [points] marked as lined, as separate strokes.
Path _lines(List<({Offset p, bool line})> points) {
  final path = Path();
  for (var i = 0; i < points.length; i++) {
    if (!points[i].line) continue;
    final a = points[i].p;
    final b = points[(i + 1) % points.length].p;
    path
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx, b.dy);
  }
  return path;
}

Paint _line(Color colour, double width) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeJoin = StrokeJoin.round
  ..color = colour;

/// Draws one road tile of [cell] in the New look. [open] is [cityV7OpenSides]; [built] picks the road with its curbs or
/// the dashed patch. The stud is the caller's. At night a built road is filled with its owner's [fill] (lit by the
/// tint like the night road surface); by day, and when [fill] is null, the road surface is the v7 road.
void paintCityV7RoadTile(
  Canvas canvas,
  CityStage stage,
  CityCell cell, {
  required bool built,
  required bool daylight,
  required List<bool> open,
  Color? fill,
}) {
  final lineWidth = math.max(_lineUnits * stage.unit, _minLinePx);
  final curbInset = [for (final side in open) side ? cityV7CurbShare : 0.0];
  if (!built) {
    // The same joined shape as a built tile; by night the curb is the untinted dash colour so the path's outline is lit.
    final edge = daylight ? cityV7CurbDay : cityV7DashNight;
    final paving = cityV7Lit(daylight ? cityV7PavingDay : cityV7PavingNight, daylight: daylight);
    canvas.drawPath(_path(_outline(stage, cell, const [0, 0, 0, 0], open, cityV7CornerRadius)), Paint()..color = edge);
    canvas.drawPath(
      _path(_outline(stage, cell, curbInset, open, cityV7CornerRadius - cityV7CurbShare)),
      Paint()..color = paving,
    );
    final faint = daylight ? cityDarken(paving, _jointDarken) : edge.withValues(alpha: _jointNightAlpha);
    // Where a neighbour of the same road touches a side: a joint across the cell edge, and half a centre dash running
    // to its middle, so a run of cells reads as one path whose slots can still be counted.
    final joints = Path();
    final centre = Path();
    for (var side = 0; side < 4; side++) {
      if (open[side]) continue;
      final onX = side < 2;
      final fixed = onX ? cell.gx + (side == 0 ? 0 : 1) : cell.gy + (side == 2 ? 0 : 1);
      final lo = (onX ? cell.gy : cell.gx) + curbInset[onX ? 2 : 0];
      final hi = (onX ? cell.gy : cell.gx) + 1 - curbInset[onX ? 3 : 1];
      final a = onX ? stage.project(fixed.toDouble(), lo) : stage.project(lo, fixed.toDouble());
      final b = onX ? stage.project(fixed.toDouble(), hi) : stage.project(hi, fixed.toDouble());
      joints
        ..moveTo(a.dx, a.dy)
        ..lineTo(b.dx, b.dy);
      final mid = onX ? stage.project(fixed.toDouble(), cell.gy + 0.5) : stage.project(cell.gx + 0.5, fixed.toDouble());
      final c = stage.project(cell.gx + 0.5, cell.gy + 0.5);
      centre
        ..moveTo(c.dx, c.dy)
        ..lineTo(mid.dx, mid.dy);
    }
    canvas.drawPath(joints, _line(faint, lineWidth));
    paintDashedEdge(canvas, centre, _line(faint, lineWidth), on: _dashLines * lineWidth, off: _dashLines * lineWidth);
    return;
  }
  final curb = cityV7Lit(daylight ? cityV7CurbDay : cityV7CurbNight, daylight: daylight);
  final road = !daylight && fill != null
      ? cityV7Lit(fill, daylight: false)
      : cityV7Lit(daylight ? cityV7RoadDay : cityV7RoadNight, daylight: daylight);
  final outer = _path(_outline(stage, cell, const [0, 0, 0, 0], open, cityV7CornerRadius));
  canvas.drawPath(outer, Paint()..color = curb);
  final innerPoints = _outline(stage, cell, curbInset, open, cityV7CornerRadius - cityV7CurbShare, lined: open);
  canvas.drawPath(_path(innerPoints), Paint()..color = road);
  canvas.drawPath(_lines(innerPoints), _line(cityDarken(curb, _curbLineDarken), lineWidth));
}
