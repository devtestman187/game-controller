/// The New look ground and plaza stone (City Rush look, slice C): the locked v7 toy-town grass and Center Plaza
/// colours, and the grass painter. Only used while the New look switch is on; the old ground never reads this file.
///
/// The ground is plain code, so it does not wait for the house sprites: with the switch on and the sprites not
/// loaded yet the board still shows the v7 grass.
library;

import 'dart:math' as math;
import 'dart:ui' show Canvas, Color, Paint, PaintingStyle, Path, StrokeJoin;

import 'package:toy_look/toy_look.dart' show cityDarken;

import 'city_grid.dart';

/// The five grass shades for levels -2..2, by day (albedo) as in the locked v7 frames.
const cityV7GrassDay = <Color>[
  Color(0xFFA0EB86),
  Color(0xFFA3EF89),
  Color(0xFFA5F38B),
  Color(0xFFA8F78D),
  Color(0xFFAAFA8D),
];

/// The five grass shades at night, as painted before today's night tint goes over them (the tint stays one system
/// for the whole ground, so these are the pre-tint values).
const cityV7GrassNight = <Color>[
  Color(0xFF223600),
  Color(0xFF243600),
  Color(0xFF243800),
  Color(0xFF243A00),
  Color(0xFF263A00),
];

/// The plaza stone by day: (gx + gy) even, then odd.
const cityV7PlazaStoneDay = <Color>[Color(0xFFB5BDD3), Color(0xFFC0CADF)];

/// The plaza stone at night, with the plaza glow baked in (batch 2 cuts the plaza out of the night tint). The
/// brightest channel is 225, under the 235 cap.
const cityV7PlazaStoneNight = <Color>[Color(0xFFB99A76), Color(0xFFE1BE90)];

/// The plaza slab's front faces, day and night.
const cityV7PlazaEdgeDay = Color(0xFF9997A4);
const cityV7PlazaEdgeNight = Color(0xFF18171C);

/// How far the six-colour inlay sits in from the tile's edge, as a share of the tile; the stone shows around it.
const cityV7PlazaInlayInset = 0.18;

/// The grass level, -2..2, of tile [gx], [gy]: the art's formula, no hash, so it is the same on every device.
int cityV7GrassLevel(int gx, int gy) {
  final n = math.sin(0.55 * gx + 0.3) + math.sin(0.45 * gy + 1.1) + 0.6 * math.sin(0.3 * (gx + gy));
  return n.round().clamp(-2, 2);
}

/// The grass colour of [level] (-2..2).
Color cityV7GrassColor(int level, {required bool daylight}) =>
    (daylight ? cityV7GrassDay : cityV7GrassNight)[level.clamp(-2, 2) + 2];

/// The seam between two grass tiles, in design units, and its darkening share.
const _seamUnits = 0.7;
const _seamDarken = 0.10;

/// The bevel highlight along a tile's two upper edges: its width in design units and its share toward white.
const _bevelUnits = 0.9;
const _bevelLighten = 0.22;

const _minLinePx = 0.5;

/// Paints every board tile as a beveled rhombus in its v7 grass shade with a thin seam.
void paintCityV7Ground(Canvas canvas, CityStage stage, {required bool daylight}) {
  final seamWidth = math.max(_seamUnits * stage.unit, _minLinePx);
  final bevelWidth = math.max(_bevelUnits * stage.unit, _minLinePx);
  for (var gx = 0; gx < cityGridSide; gx++) {
    for (var gy = 0; gy < cityGridSide; gy++) {
      final cell = (gx: gx, gy: gy);
      final colour = cityV7GrassColor(cityV7GrassLevel(gx, gy), daylight: daylight);
      final corners = stage.diamond(cell);
      final top = Path()..addPolygon(corners, true);
      canvas.drawPath(top, Paint()..color = colour);
      final upperEdges = Path()
        ..moveTo(corners[3].dx, corners[3].dy)
        ..lineTo(corners[0].dx, corners[0].dy)
        ..lineTo(corners[1].dx, corners[1].dy);
      canvas.drawPath(upperEdges, _line(Color.lerp(colour, const Color(0xFFFFFFFF), _bevelLighten)!, bevelWidth));
      canvas.drawPath(top, _line(cityDarken(colour, _seamDarken), seamWidth));
    }
  }
}

Paint _line(Color colour, double width) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeJoin = StrokeJoin.round
  ..color = colour;

/// The grass colour the board's side faces hang from: level 0.
Color cityV7BoardEdgeBase({required bool daylight}) => cityV7GrassColor(0, daylight: daylight);
