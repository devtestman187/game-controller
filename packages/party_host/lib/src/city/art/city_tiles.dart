/// The City Rush board's tiles and its Center Plaza, drawn on a [CityStage] (M17 map3 p1).
///
/// A tile is a slab: its top diamond and two side faces below it. A built tile is cream with a
/// dashed centre line and an optional stud in its owner's colour; an unbuilt tile sits in the tray
/// with a dashed inset diamond. The Plaza is nine cream tiles with a fountain on the middle one.
///
/// Nothing imports this file yet; the board painter moves onto it in a later job.
library;

import 'dart:math' as math;
import 'dart:ui' show Canvas, Color, Offset, Paint, PaintingStyle, Path, Rect, StrokeJoin;

import 'package:toy_look/toy_look.dart';

import 'city_grid.dart';
import 'city_road_theme.dart';
import 'city_v7_ground.dart';

/// The middle tile of the Center Plaza, where the fountain stands.
const cityPlazaFountainCell = (gx: 6, gy: 6);

/// The Plaza mosaic: each non-fountain tile's top is a 3 by 3 grid of small squares in the six slot road colours.
const _mosaicSide = 3;
const _mosaicSlots = 6;

/// The highest value any channel of a Plaza mosaic square may take (the pale-surface limit).
const _mosaicChannelCap = 235;

/// The slab's depth in tile heights: 0.07 of a tile's width, which is 8.4 units on the stage.
const _slabDepthShare = 0.07;

/// How much darker the slab's left and right faces are than its top, as a share toward black.
const _leftFaceDarken = 0.30;
const _rightFaceDarken = 0.46;

/// The ink outline in design units, and the least it may be in screen pixels so it stays visible.
const _outlineUnits = 1.4;
const _minOutlinePx = 1.0;

/// The stud's size in design units: an ellipse 20 wide and 10 tall.
const _studWidthUnits = 20.0;
const _studHeightUnits = 10.0;

/// How far the tray's inset diamond sits in from the tile, as a share of the tile's width along
/// each axis. Its corners scale about the tile's centre by 1 minus twice this share.
const _trayInsetShare = 0.09;

/// The fountain's pieces in design units: a tan ring, a sky pool inside it, a paper pillar
/// standing on the pool, and a gold four-point star on top of the pillar.
const _ringWidthUnits = 84.0;
const _ringHeightUnits = 42.0;
const _poolWidthUnits = 66.0;
const _poolHeightUnits = 33.0;
const _pillarWidthUnits = 12.0;
const _pillarHeightUnits = 36.0;
const _starOuterUnits = 16.0;

/// The star's inner corners sit at this share of its outer radius, and it has four points.
const _starInnerShare = 0.4;
const _starPoints = 4;

/// Draws one tile of the board at [cell]: its slab, then its top. A built tile is cream with a
/// dashed tan centre line along the gx direction and, when [stud] is given, a stud of that colour at
/// its centre. An unbuilt tile is in the tray with a dashed lavender inset diamond and no stud.
void paintCityTile(
  Canvas canvas,
  CityStage stage,
  CityCell cell,
  ToyLook look, {
  required bool built,
  Color? stud,
  bool daylight = false,
}) {
  if (!built) {
    _paintSlab(canvas, stage, cell, look, daylight ? CityDayPalette.road : CityPalette.tray);
    _paintTrayInset(canvas, stage, cell, look, daylight ? CityDayPalette.roadInset : CityPalette.lavender);
    return;
  }
  _paintSlab(canvas, stage, cell, look, CityPalette.cream);
  _paintCentreLine(canvas, stage, cell, look);
  if (stud != null) {
    _paintStud(canvas, stage, cell, look, stud);
  }
}

/// Draws the Center Plaza: the nine tiles of the 3x3 block back to front by gx + gy so each slab sits over
/// the ones behind it. The eight tiles round the fountain show a rainbow mosaic on their tops; the fountain
/// tile stays cream, and the fountain stands on it.
///
/// With [newLook] on, the tops are the v7 lavender stone ([daylight] picks the day or night stone, by the parity of
/// gx + gy) and the six-colour inlay sits inside a stone border; with it off, nothing here changes.
///
/// [fountain] false leaves the code fountain out (the New look's props draw it instead); the slab stays.
void paintCityPlaza(
  Canvas canvas,
  CityStage stage,
  ToyLook look, {
  bool newLook = false,
  bool daylight = true,
  bool fountain = true,
}) {
  for (var sum = 0; sum <= 2 * (cityGridSide - 1); sum++) {
    for (var gx = 0; gx < cityGridSide; gx++) {
      final gy = sum - gx;
      if (gy < 0 || gy >= cityGridSide) continue;
      final cell = (gx: gx, gy: gy);
      if (isCityPlazaCell(cell)) {
        if (newLook) {
          _paintV7Stone(canvas, stage, cell, look, daylight: daylight);
          continue;
        }
        _paintSlab(canvas, stage, cell, look, CityPalette.cream);
        if (cell != cityPlazaFountainCell) {
          _paintMosaic(canvas, stage, cell, look);
        }
      }
    }
  }
  if (fountain) _paintFountain(canvas, stage, look);
}

/// The outline of the Plaza's slab (its top block and the two front faces) as one path, for the batch that cuts the
/// plaza out of the night tint.
// batch 2: cut-out
Path cityPlazaSlabPath(CityStage stage) {
  const first = 5.0;
  const end = 8.0;
  final depth = -_slabDepthShare;
  return Path()
    ..addPolygon([
      stage.project(first, first),
      stage.project(end, first),
      stage.project(end, end),
      stage.project(first, end),
    ], true)
    ..addPolygon([
      stage.project(first, end),
      stage.project(end, end),
      stage.project(end, end, depth),
      stage.project(first, end, depth),
    ], true)
    ..addPolygon([
      stage.project(end, first),
      stage.project(end, end),
      stage.project(end, end, depth),
      stage.project(end, first, depth),
    ], true);
}

/// One v7 Plaza tile: its slab in the stone, front faces in the edge colour, and on the eight non-fountain tiles
/// the six-colour inlay inside a stone border.
void _paintV7Stone(Canvas canvas, CityStage stage, CityCell cell, ToyLook look, {required bool daylight}) {
  final stone = (daylight ? cityV7PlazaStoneDay : cityV7PlazaStoneNight)[(cell.gx + cell.gy) % 2];
  final edge = daylight ? cityV7PlazaEdgeDay : cityV7PlazaEdgeNight;
  final style = _style(stage, look);
  final upper = stage.diamond(cell);
  final lower = stage.diamond(cell, -_slabDepthShare);
  _paintFace(canvas, [upper[3], upper[2], lower[2], lower[3]], edge, style);
  _paintFace(canvas, [upper[2], upper[1], lower[1], lower[2]], cityDarken(edge, _v7RightFaceDarken), style);
  // Flat fill, no body shader: its highlight would lift the night stone past the 235 cap.
  canvas.drawPath(_polygon(upper), Paint()..color = stone);
  canvas.drawPath(_polygon(upper), _stroke(style.ink, style.outlineWidth));
  if (cell == cityPlazaFountainCell) return;
  const inset = cityV7PlazaInlayInset;
  const step = (1 - 2 * inset) / _mosaicSide;
  for (var i = 0; i < _mosaicSide; i++) {
    for (var j = 0; j < _mosaicSide; j++) {
      final slot = (cell.gx + cell.gy + i + 2 * j) % _mosaicSlots;
      final colour = _capped(CityRoadTheme(slot, RoadPattern.values[slot]).main);
      final x0 = cell.gx + inset + i * step;
      final y0 = cell.gy + inset + j * step;
      final square = _polygon([
        stage.project(x0, y0),
        stage.project(x0 + step, y0),
        stage.project(x0 + step, y0 + step),
        stage.project(x0, y0 + step),
      ]);
      canvas.drawPath(square, Paint()..color = colour);
    }
  }
}

/// How much darker a v7 slab's right face is than its left, as a share toward black.
const _v7RightFaceDarken = 0.2;

/// Paints a Plaza tile's top as a mosaic: a 3 by 3 grid of squares, each in one of the six slot road colours
/// (main colour, held at [_mosaicChannelCap] per channel), then the top's ink outline drawn again over it.
void _paintMosaic(Canvas canvas, CityStage stage, CityCell cell, ToyLook look) {
  final step = 1 / _mosaicSide;
  // The squares' edges are anti-aliased, so the top is first filled in the capped cream: no bright cream shows
  // through a seam between two squares.
  canvas.drawPath(_polygon(stage.diamond(cell)), Paint()..color = _capped(CityPalette.cream));
  for (var i = 0; i < _mosaicSide; i++) {
    for (var j = 0; j < _mosaicSide; j++) {
      final slot = (cell.gx + cell.gy + i + 2 * j) % _mosaicSlots;
      final colour = _capped(CityRoadTheme(slot, RoadPattern.values[slot]).main);
      final x0 = cell.gx + i * step;
      final y0 = cell.gy + j * step;
      final square = _polygon([
        stage.project(x0, y0),
        stage.project(x0 + step, y0),
        stage.project(x0 + step, y0 + step),
        stage.project(x0, y0 + step),
      ]);
      canvas.drawPath(square, Paint()..color = colour);
    }
  }
  final style = _style(stage, look);
  canvas.drawPath(_polygon(stage.diamond(cell)), _stroke(style.ink, style.outlineWidth));
}

/// [colour] with each channel held at no more than [_mosaicChannelCap]; the hue stays, the brightest tints are held.
Color _capped(Color colour) {
  final argb = colour.toARGB32();
  int channel(int shift) => math.min((argb >> shift) & 0xFF, _mosaicChannelCap);
  return Color.fromARGB(0xFF, channel(16), channel(8), channel(0));
}

/// The ink outline of a tile or a fountain piece, in screen pixels at the stage's scale.
ToyShapeStyle _style(CityStage stage, ToyLook look) =>
    ToyShapeStyle(ink: look.colors.ink, outlineWidth: math.max(_outlineUnits * stage.unit, _minOutlinePx));

/// A stroke paint for outlines and dashes: [colour] at [width] screen pixels, round at the joins.
Paint _stroke(Color colour, double width) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeJoin = StrokeJoin.round
  ..color = colour;

/// A closed path through [points], in order.
Path _polygon(List<Offset> points) {
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  for (final point in points.skip(1)) {
    path.lineTo(point.dx, point.dy);
  }
  return path..close();
}

/// An ellipse of [widthUnits] by [heightUnits] design units centred on [centre].
Path _ellipse(CityStage stage, Offset centre, double widthUnits, double heightUnits) {
  final rect = Rect.fromCenter(center: centre, width: widthUnits * stage.unit, height: heightUnits * stage.unit);
  return Path()..addOval(rect);
}

/// A four-point star centred on [centre], with its outer points [outer] screen pixels out.
Path _star(Offset centre, double outer) {
  final path = Path();
  for (var i = 0; i < _starPoints * 2; i++) {
    final radius = i.isEven ? outer : outer * _starInnerShare;
    final angle = i * math.pi / _starPoints - math.pi / 2;
    final point = centre + Offset(math.cos(angle), math.sin(angle)) * radius;
    if (i == 0) {
      path.moveTo(point.dx, point.dy);
    } else {
      path.lineTo(point.dx, point.dy);
    }
  }
  return path..close();
}

/// Draws a body [path] in [colour] with the look's shader, its shadow and its ink outline.
void _body(Canvas canvas, ToyLook look, Path path, Color colour, ToyShapeStyle style) {
  toyShape(canvas, path, colour, style, shade: look.shade);
}

/// Draws a tile's slab: its two side faces below the top diamond, then the top in [top].
///
/// The diamond's corners run clockwise from the top: top, right, bottom, left. The faces hang from
/// the bottom-left and bottom-right edges, the two the viewer sees.
void _paintSlab(Canvas canvas, CityStage stage, CityCell cell, ToyLook look, Color top) {
  final style = _style(stage, look);
  final upper = stage.diamond(cell);
  final lower = stage.diamond(cell, -_slabDepthShare);
  _paintFace(canvas, [upper[3], upper[2], lower[2], lower[3]], cityDarken(top, _leftFaceDarken), style);
  _paintFace(canvas, [upper[2], upper[1], lower[1], lower[2]], cityDarken(top, _rightFaceDarken), style);
  _body(canvas, look, _polygon(upper), top, style);
}

/// Fills one side face of a slab in [colour] and outlines it in the style's ink.
void _paintFace(Canvas canvas, List<Offset> points, Color colour, ToyShapeStyle style) {
  final path = _polygon(points);
  canvas.drawPath(path, Paint()..color = colour);
  canvas.drawPath(path, _stroke(style.ink, style.outlineWidth));
}

/// Draws the dashed tan line along the gx direction through a built tile's centre.
void _paintCentreLine(Canvas canvas, CityStage stage, CityCell cell, ToyLook look) {
  final start = stage.project(cell.gx.toDouble(), cell.gy + 0.5);
  final end = stage.project(cell.gx + 1.0, cell.gy + 0.5);
  final line = Path()
    ..moveTo(start.dx, start.dy)
    ..lineTo(end.dx, end.dy);
  paintDashedEdge(canvas, line, _stroke(CityPalette.tan, _style(stage, look).outlineWidth));
}

/// Draws the dashed lavender inset diamond on an unbuilt tile.
void _paintTrayInset(Canvas canvas, CityStage stage, CityCell cell, ToyLook look, Color dash) {
  final centre = stage.centreOf(cell);
  final scale = 1 - 2 * _trayInsetShare;
  final corners = [for (final corner in stage.diamond(cell)) centre + (corner - centre) * scale];
  paintDashedEdge(canvas, _polygon(corners), _stroke(dash, _style(stage, look).outlineWidth));
}

/// Draws a stud of [colour] on a built tile's centre.
void _paintStud(Canvas canvas, CityStage stage, CityCell cell, ToyLook look, Color colour) {
  final centre = stage.centreOf(cell);
  final rect = Rect.fromCenter(
    center: centre,
    width: _studWidthUnits * stage.unit,
    height: _studHeightUnits * stage.unit,
  );
  _body(canvas, look, Path()..addOval(rect), colour, _style(stage, look));
}

/// Draws the Plaza fountain on [cityPlazaFountainCell], back to front: ring, pool, pillar, star.
void _paintFountain(Canvas canvas, CityStage stage, ToyLook look) {
  final centre = stage.centreOf(cityPlazaFountainCell);
  final style = _style(stage, look);
  final pillarTop = centre - Offset(0, _pillarHeightUnits * stage.unit);
  final pillar = Rect.fromLTRB(
    centre.dx - _pillarWidthUnits * stage.unit / 2,
    pillarTop.dy,
    centre.dx + _pillarWidthUnits * stage.unit / 2,
    centre.dy,
  );
  _body(canvas, look, _ellipse(stage, centre, _ringWidthUnits, _ringHeightUnits), CityPalette.tan, style);
  _body(canvas, look, _ellipse(stage, centre, _poolWidthUnits, _poolHeightUnits), CityPalette.sky, style);
  _body(canvas, look, Path()..addRect(pillar), CityPalette.paper, style);
  _body(canvas, look, _star(pillarTop, _starOuterUnits * stage.unit), CityPalette.gold, style);
}
