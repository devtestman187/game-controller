/// The winner structures on the City Rush map (polish B2b): a small trophy kiosk for any game but Shape Race, and for
/// Shape Race a small building shaped like the piece the winner built, each in the winner's color. Cosmetic and still:
/// nothing here moves. The shapes are built once into [CityStructureDrawing]s (paths and paints), so a repaint of the
/// life layer only draws them; the life painter draws each one among the trees by depth.
library;

import 'dart:math' as math;
import 'dart:ui' show Canvas, Color, Offset, Paint, PaintingStyle, Path, Rect, StrokeJoin;

import 'package:toy_look/toy_look.dart';

import '../structures.dart';
import 'city_grid.dart';
import 'city_layout.dart';

/// A structure and the color it is drawn in: the winner's chosen color, else the color of their seat.
typedef CityStructureMark = ({CityStructure structure, Color color});

/// How far a round building's corners are from its tile centre, in tiles, and how tall it is.
const _shapeRadiusTiles = 0.3;
const _shapeHeightTiles = 0.3;

/// The plain block of an unnamed shape: its half sides in tiles.
const _blockHalfLongTiles = 0.32;
const _blockHalfShortTiles = 0.2;

/// The kiosk: half side of its body, its height, the awning's half side and thickness, in tiles.
const _kioskHalfTiles = 0.2;
const _kioskHeightTiles = 0.2;
const _awningHalfTiles = 0.27;
const _awningThicknessTiles = 0.04;

/// The trophy on the awning: stem height, cup height and cup half width, in tiles.
const _stemHeightTiles = 0.06;
const _cupHeightTiles = 0.12;
const _cupHalfTiles = 0.07;

/// The corners a circle building is cut with.
const _circleCorners = 16;

/// The share of a face color mixed to black for the darker sides (left to right), and to white for a top.
const _sideDarkenLow = 0.28;
const _sideDarkenHigh = 0.48;
const _topLightenShare = 0.18;

/// The ink outline of a building, in design units.
const _outlineUnits = 1.2;

/// One filled and outlined piece of a structure, ready to draw.
typedef _Piece = ({Path path, Paint fill, Paint? outline});

/// A structure built into the pieces it is drawn with, back to front.
final class CityStructureDrawing {
  const CityStructureDrawing._(this.depth, this._pieces);

  /// Where it stands in the draw order: the sum of its tile's column and row plus one, as a tree's gx + gy is.
  final double depth;

  final List<_Piece> _pieces;

  /// Draws every piece.
  void paint(Canvas canvas) {
    for (final piece in _pieces) {
      canvas.drawPath(piece.path, piece.fill);
      final outline = piece.outline;
      if (outline != null) canvas.drawPath(piece.path, outline);
    }
  }
}

/// [marks] built for [layout]'s stage in [look]'s ink, back to front (by [CityStructureDrawing.depth]).
List<CityStructureDrawing> cityStructureDrawings(CityLayout layout, ToyLook look, List<CityStructureMark> marks) {
  final stage = layout.stage;
  final ink = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = _outlineUnits * stage.unit
    ..strokeJoin = StrokeJoin.round
    ..color = look.colors.ink;
  final drawings = [
    for (final mark in marks)
      CityStructureDrawing._(
        mark.structure.cell.gx + mark.structure.cell.gy + 1.0,
        _piecesOf(stage, ink, mark.structure, mark.color),
      ),
  ]..sort((a, b) => a.depth.compareTo(b.depth));
  return List.unmodifiable(drawings);
}

List<_Piece> _piecesOf(CityStage stage, Paint ink, CityStructure structure, Color color) {
  final cx = structure.cell.gx + 0.5;
  final cy = structure.cell.gy + 0.5;
  final pieces = <_Piece>[];
  void prism(List<(double, double)> corners, double z, double height, Color face) =>
      _addPrism(pieces, stage, ink, corners, z, height, face);
  if (structure.kind == StructureKind.trophyKiosk) {
    prism(_square(cx, cy, _kioskHalfTiles), 0, _kioskHeightTiles, color);
    prism(
      _square(cx, cy, _awningHalfTiles),
      _kioskHeightTiles,
      _awningThicknessTiles,
      cityMix(color, CityPalette.paper, 0.55),
    );
    _addTrophy(pieces, stage, ink, cx, cy, _kioskHeightTiles + _awningThicknessTiles);
    return pieces;
  }
  final corners = switch (structure.kind) {
    StructureKind.shapeCircle => _polygon(cx, cy, _circleCorners),
    StructureKind.shapeTriangle => _polygon(cx, cy, 3),
    StructureKind.shapeQuad => _square(cx, cy, _shapeRadiusTiles * math.sqrt1_2),
    StructureKind.shapePentagon => _polygon(cx, cy, 5),
    StructureKind.shapeHexagon => _polygon(cx, cy, 6),
    _ => [
      (cx - _blockHalfLongTiles, cy - _blockHalfShortTiles),
      (cx + _blockHalfLongTiles, cy - _blockHalfShortTiles),
      (cx + _blockHalfLongTiles, cy + _blockHalfShortTiles),
      (cx - _blockHalfLongTiles, cy + _blockHalfShortTiles),
    ],
  };
  prism(corners, 0, _shapeHeightTiles, color);
  return pieces;
}

List<(double, double)> _square(double cx, double cy, double half) => [
  (cx - half, cy - half),
  (cx + half, cy - half),
  (cx + half, cy + half),
  (cx - half, cy + half),
];

/// A regular polygon of [count] corners around ([cx], [cy]), first corner towards the top of the screen.
List<(double, double)> _polygon(double cx, double cy, int count) => [
  for (var i = 0; i < count; i++)
    (
      cx + _shapeRadiusTiles * math.cos(2 * math.pi * i / count - math.pi / 2 + math.pi / 4),
      cy + _shapeRadiusTiles * math.sin(2 * math.pi * i / count - math.pi / 2 + math.pi / 4),
    ),
];

/// Adds a convex prism standing on [corners] (tile coordinates), from height [z] up by [height] tiles: the faces that
/// look toward the viewer (darker to the right), then the top.
void _addPrism(
  List<_Piece> pieces,
  CityStage stage,
  Paint ink,
  List<(double, double)> corners,
  double z,
  double height,
  Color face,
) {
  var mx = 0.0;
  var my = 0.0;
  for (final (x, y) in corners) {
    mx += x / corners.length;
    my += y / corners.length;
  }
  for (var i = 0; i < corners.length; i++) {
    final a = corners[i];
    final b = corners[(i + 1) % corners.length];
    final nx = (a.$1 + b.$1) / 2 - mx;
    final ny = (a.$2 + b.$2) / 2 - my;
    if (nx + ny <= 0) continue;
    final length = math.sqrt(nx * nx + ny * ny);
    final lean = (nx - ny) / length / 2 + 0.5;
    final shade = _sideDarkenLow + (_sideDarkenHigh - _sideDarkenLow) * lean;
    pieces.add((
      path: Path()
        ..addPolygon([
          stage.project(a.$1, a.$2, z),
          stage.project(b.$1, b.$2, z),
          stage.project(b.$1, b.$2, z + height),
          stage.project(a.$1, a.$2, z + height),
        ], true),
      fill: Paint()..color = cityDarken(face, shade),
      outline: ink,
    ));
  }
  pieces.add((
    path: Path()..addPolygon([for (final (x, y) in corners) stage.project(x, y, z + height)], true),
    fill: Paint()..color = cityMix(face, const Color(0xFFFFFFFF), _topLightenShare),
    outline: ink,
  ));
}

/// A small gold trophy standing on the tile centre at height [z]: a stem and a cup.
void _addTrophy(List<_Piece> pieces, CityStage stage, Paint ink, double cx, double cy, double z) {
  final gold = Paint()..color = CityPalette.gold;
  final tile = stage.tileWidth;
  final foot = stage.project(cx, cy, z);
  final cupBase = stage.project(cx, cy, z + _stemHeightTiles);
  final cupTop = stage.project(cx, cy, z + _stemHeightTiles + _cupHeightTiles);
  final half = _cupHalfTiles * tile;
  final stem = Path()..addPolygon([foot + Offset(-half / 4, 0), foot + Offset(half / 4, 0), cupBase], true);
  pieces.add((path: stem, fill: gold, outline: ink));
  final cup = Path()
    ..addPolygon([cupBase, cupTop + Offset(-half, 0), cupTop + Offset(half, 0)], true)
    ..addOval(Rect.fromCenter(center: cupTop, width: half * 2, height: half * 0.7));
  pieces.add((path: cup, fill: gold, outline: ink));
}
