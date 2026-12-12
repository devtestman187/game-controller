/// The pond of the city map (map redesign 3b, an oval with a light rim in 3f-d): one pond on open cells in the bottom
/// corner zone, painted in the static layer (it changes only with daylight). The colours are the art table's pond
/// palette, day and night. A circle on the grid is an oval about twice as wide as high on the screen, with a light rim
/// just inside a dark ink edge.
///
/// The pond lies only on open cells: no road, house, Plaza, open centre, tree, bush, lamp or big tree cell. It draws no
/// lamp and moves none, so the lamp spot list is untouched, and a test pins it. By night the water is a deep blue and
/// the glints a bright cyan; nothing is near white.
library;

import 'dart:math' as math;
import 'dart:ui' show Canvas, Color, Offset, Paint, PaintingStyle, Path, Rect, StrokeJoin;

import 'package:toy_look/toy_look.dart';

import 'city_grid.dart';
import 'city_shadows.dart';

/// The cells the pond lies on: a short top row and a longer bottom row at the board's bottom edge.
const _cells = <CityCell>[
  (gx: 6, gy: 11),
  (gx: 7, gy: 11),
  (gx: 5, gy: 12),
  (gx: 6, gy: 12),
  (gx: 7, gy: 12),
  (gx: 8, gy: 12),
];

/// The pond is a circle on the grid, so on the iso screen an oval twice as wide as high (3f-d). Its centre is the corner
/// shared by four of the pond cells, and its radius in tiles leaves a margin to every cell edge for the ink.
const _centre = Offset(7.0, 12.0);
const _radiusTiles = 0.92;
const _outlinePoints = 36;

/// The outline in grid coordinates, inset from the cells' edges so the pond never touches a neighbouring cell.
final _shape = <Offset>[
  for (var i = 0; i < _outlinePoints; i++)
    _centre + Offset.fromDirection(i * 2 * math.pi / _outlinePoints, _radiusTiles),
];

/// The deep part: the outline shrunk about [_centre] and moved a little toward the viewer.
const _deepScale = 0.6;
const _deepShift = Offset(0.05, 0.1);

/// The shine (day) and glints (night): centres in grid coordinates and their half-width and half-height in design units.
const _sparks = <Offset>[Offset(6.55, 11.75), Offset(7.45, 12.3), Offset(6.6, 12.25)];
const _sparkHalfWidthUnits = 4.5;
const _sparkHalfHeightUnits = 2.2;

const _inkUnits = 1.4;

/// How far the day shadow of the rim moves along the sun's direction, in tiles.
const _rimShadowShiftTiles = 0.14;

/// The light rim just inside the ink edge: its width in design units, and the night colour's alpha (60%).
const _rimUnits = 4.0;
const _rimNightAlpha = 0.6;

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
///
/// By day the rim casts a violet shadow ([cityShadowColour]) on the ground to its lower right, under the water, unless
/// [shadows] is false (a switch for tests).
void paintCityPond(Canvas canvas, CityStage stage, ToyLook look, {required bool daylight, bool shadows = true}) {
  final unit = stage.unit;
  if (daylight && shadows) paintCityShadow(canvas, stage, cityRimShadow(stage, _shape, _rimShadowShiftTiles));
  final water = _outline(stage, _shape);
  canvas.drawPath(water, Paint()..color = daylight ? _waterDay : _waterNight);
  if (daylight) {
    final deep = [for (final p in _shape) _centre + (p - _centre) * _deepScale + _deepShift];
    canvas.drawPath(_outline(stage, deep), Paint()..color = _deepDay);
  }
  // The rim: a band along the inside of the outline (the stroke is clipped to the water).
  canvas
    ..save()
    ..clipPath(water)
    ..drawPath(
      water,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 * _rimUnits * unit
        ..strokeJoin = StrokeJoin.round
        ..color = daylight ? _shineDay : _glintNight.withValues(alpha: _rimNightAlpha),
    )
    ..restore();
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

/// One ripple: its radius in tiles about the pond's centre, and its opacity from 0 to 1.
typedef CityPondRipple = ({double radiusTiles, double alpha});

/// One ring starts every [_ripplePeriod] seconds and takes [_rippleGrow] seconds to grow out and fade.
const _ripplePeriod = 4.0;
const _rippleGrow = 2.4;

/// A clock at 0 shows no ring, like the still map: the period starts this lead early, so the first ring starts at 1 s.
const _rippleRestLead = 3.0;

/// The ring starts at [_rippleStartFraction] of its largest radius. The largest is 0.9 of the outline's radius: the
/// outline is a 36-gon, whose edge midpoints lie at about 0.996 of the radius, so the ring stays inside the water.
const _rippleStartFraction = 0.3;
const _rippleMaxTiles = _radiusTiles * 0.9;
const _rippleUnits = 0.9;
const _rippleAlpha = 0.7;

/// Day ripples are the shine colour, night ripples the glint colour.
const _rippleDay = _shineDay;
const _rippleNight = _glintNight;

/// The ripples at map-clock time [t] in seconds: at most one ring, which is empty for the part of each period after its
/// growth.
List<CityPondRipple> cityPondRipples(double t) {
  final phase = ((t + _rippleRestLead) % _ripplePeriod) / _rippleGrow;
  if (phase >= 1) return const [];
  return [
    (
      radiusTiles: _rippleMaxTiles * (_rippleStartFraction + (1 - _rippleStartFraction) * phase),
      alpha: _rippleAlpha * (1 - phase),
    ),
  ];
}

/// Paints the pond's ripples at map-clock time [t]: each a thin ring that grows and fades, clipped to the water.
void paintCityPondRipples(Canvas canvas, CityStage stage, double t, {required bool daylight}) {
  final water = _outline(stage, _shape);
  final colour = daylight ? _rippleDay : _rippleNight;
  for (final ripple in cityPondRipples(t)) {
    final ring = [
      for (var i = 0; i < _outlinePoints; i++)
        _centre + Offset.fromDirection(i * 2 * math.pi / _outlinePoints, ripple.radiusTiles),
    ];
    canvas
      ..save()
      ..clipPath(water)
      ..drawPath(
        _outline(stage, ring),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = _rippleUnits * stage.unit
          ..color = colour.withValues(alpha: ripple.alpha),
      )
      ..restore();
  }
}
