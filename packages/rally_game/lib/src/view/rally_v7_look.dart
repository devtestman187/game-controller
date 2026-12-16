/// The Toy Town v7 values of the new look's ground, board edge and track (Rally restyle A2). They are copies of City
/// Rush's new-look values (the host app's city_v7_palette.dart and city_v7_ground.dart), which this package cannot import.
/// Night values are the ones before the night tint, as City paints them: the tint still goes over the board.
/// Nothing here is read unless a [RallyArt] is present.
library;

import 'dart:math' as math;
import 'dart:ui' show Color;

/// Grass shades by day, levels -2..2.
const rallyV7GrassDay = <Color>[
  Color(0xFFA0EB86),
  Color(0xFFA3EF89),
  Color(0xFFA5F38B),
  Color(0xFFA8F78D),
  Color(0xFFAAFA8D),
];

/// Grass shades at night before the tint, levels -2..2.
const rallyV7GrassNight = <Color>[
  Color(0xFF223600),
  Color(0xFF243600),
  Color(0xFF243800),
  Color(0xFF243A00),
  Color(0xFF263A00),
];

/// The road surface, and the curb tops, by day and at night before the tint.
const rallyV7RoadDay = Color(0xFFFCF8D2);
const rallyV7RoadNight = Color(0xFF4C3A00);
const rallyV7CurbDay = Color(0xFFFFF7E4);
const rallyV7CurbNight = Color(0xFF4E3E14);

/// The racing stripes' four corner colours, one per quarter of the loop, in the order of the quarters (cog, candy,
/// pepper, lantern): City's house wall colours for those districts.
const rallyV7Stripes = <Color>[Color(0xFFFFA14C), Color(0xFFFF7DA1), Color(0xFF43D3B3), Color(0xFFF5CE33)];

/// The grass level, -2..2, of tile [gx], [gy]: the art's formula, no hash, so it is the same on every device.
int rallyV7GrassLevel(int gx, int gy) {
  final n = math.sin(0.55 * gx + 0.3) + math.sin(0.45 * gy + 1.1) + 0.6 * math.sin(0.3 * (gx + gy));
  return n.round().clamp(-2, 2);
}

/// The grass colour of [level] (-2..2).
Color rallyV7GrassColor(int level, {required bool daylight}) =>
    (daylight ? rallyV7GrassDay : rallyV7GrassNight)[level.clamp(-2, 2) + 2];
