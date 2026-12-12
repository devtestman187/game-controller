/// The pond of the city map (map redesign 3b): one pond on open cells in the bottom corner zone, painted in the static
/// layer (it changes only with daylight). The colours are the art table's pond palette, day and night.
///
/// The pond lies only on open cells: no road, house, Plaza, open centre, tree, bush, lamp or big tree cell. It draws no
/// lamp and moves none, so the lamp spot list is untouched, and a test pins it. By night the water is a deep blue and
/// the glints a bright cyan; nothing is near white.
library;

import 'dart:ui' show Canvas, Color, Offset, Paint, PaintingStyle, Path, Rect, StrokeJoin;

import 'package:toy_look/toy_look.dart';

import 'city_grid.dart';

/// The cells the pond lies on: a short top row and a longer bottom row at the board's bottom edge.
const _cells = <CityCell>[
  (gx: 6, gy: 11),
  (gx: 7, gy: 11),
  (gx: 5, gy: 12),
  (gx: 6, gy: 12),
  (gx: 7, gy: 12),
  (gx: 8, gy: 12),
];

/// The outline in grid coordinates, inset from the cells' edges so the pond never touches a neighbouring cell.
const _shape = <Offset>[
  Offset(6.2, 11.2),
  Offset(7.8, 11.2),
  Offset(7.9, 12.0),
  Offset(8.8, 12.3),
  Offset(8.8, 12.8),
  Offset(5.2, 12.8),
  Offset(5.2, 12.3),
  Offset(6.1, 12.0),
];

/// The deep part: the outline shrunk about [_deepCentre] and moved a little toward the viewer.
const _deepCentre = Offset(6.9, 12.4);
const _deepScale = 0.6;
const _deepShift = Offset(0.05, 0.1);

/// The shine (day) and glints (night): centres in grid coordinates and their half-width and half-height in design units.
const _sparks = <Offset>[Offset(6.5, 11.55), Offset(7.6, 12.5), Offset(5.8, 12.55)];
const _sparkHalfWidthUnits = 4.5;
const _sparkHalfHeightUnits = 2.2;

const _inkUnits = 1.4;

const _waterDay = Color(0xFF35C4F0);
const _deepDay = Color(0xFF1B8FD0);
const _shineDay = Color(0xFFBFF3FF);
const _waterNight = Color(0xFF1B6FB8);
const _glintNight = Color(0xFF3CE0FF);

/// The cells the pond lies on, the same on every call.
List<CityCell> cityPondCells() => _cells;

/// The pond's outline in grid coordinates (x across, y down), the same on every call.
List<Offset> cityPondShape() => _shape;

Path _outline(CityStage stage, List<Offset> shape) {
  final path = Path();
  for (var i = 0; i < shape.length; i++) {
    final p = stage.project(shape[i].dx, shape[i].dy);
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  return path..close();
}

/// Paints the pond on [canvas]: water with an ink edge, by day a deeper middle and shine marks, at night glints.
void paintCityPond(Canvas canvas, CityStage stage, ToyLook look, {required bool daylight}) {
  final unit = stage.unit;
  final water = _outline(stage, _shape);
  canvas.drawPath(water, Paint()..color = daylight ? _waterDay : _waterNight);
  if (daylight) {
    final deep = [for (final p in _shape) _deepCentre + (p - _deepCentre) * _deepScale + _deepShift];
    canvas.drawPath(_outline(stage, deep), Paint()..color = _deepDay);
  }
  canvas.drawPath(
    water,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _inkUnits * unit
      ..strokeJoin = StrokeJoin.round
      ..color = look.colors.ink,
  );
  for (final spark in _sparks) {
    canvas.drawOval(
      Rect.fromCenter(
        center: stage.project(spark.dx, spark.dy),
        width: 2 * _sparkHalfWidthUnits * unit,
        height: 2 * _sparkHalfHeightUnits * unit,
      ),
      Paint()..color = daylight ? _shineDay : _glintNight,
    );
  }
}
