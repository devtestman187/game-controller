/// The New look's v7 toy-town colours (City Rush look, batch 4F). Each value is the locked v7 colour, moved here unchanged
/// from the painter that uses it; the painters import these names instead of writing colour literals.
library;

import 'dart:ui' show Color;

/// Grass shades by day, levels -2..2 (city_v7_ground.dart).
const cityV7GrassDay = <Color>[
  Color(0xFFA0EB86),
  Color(0xFFA3EF89),
  Color(0xFFA5F38B),
  Color(0xFFA8F78D),
  Color(0xFFAAFA8D),
];

/// Grass shades at night before the night tint, levels -2..2 (city_v7_ground.dart).
const cityV7GrassNight = <Color>[
  Color(0xFF223600),
  Color(0xFF243600),
  Color(0xFF243800),
  Color(0xFF243A00),
  Color(0xFF263A00),
];

/// Plaza stone by day, even then odd tile (city_v7_ground.dart, city_tiles.dart).
const cityV7PlazaStoneDay = <Color>[Color(0xFFB5BDD3), Color(0xFFC0CADF)];

/// Plaza stone at night before the tint, even then odd tile (city_v7_ground.dart, city_tiles.dart).
const cityV7PlazaStoneNight = <Color>[Color(0xFFB99A76), Color(0xFFD1B086)];

/// Plaza slab front faces by day (city_v7_ground.dart, city_tiles.dart).
const cityV7PlazaEdgeDay = Color(0xFF9997A4);

/// Plaza slab front faces at night (city_v7_ground.dart, city_tiles.dart).
const cityV7PlazaEdgeNight = Color(0xFF18171C);

/// White the grass bevel lightens toward (city_v7_ground.dart).
const cityV7BevelWhite = Color(0xFFFFFFFF);

/// Road surface by day, and at night before the tint (city_v7_roads.dart).
const cityV7RoadDay = Color(0xFFFCF8D2);
const cityV7RoadNight = Color(0xFF4C3A00);

/// Curb top by day, and at night before the tint (city_v7_roads.dart).
const cityV7CurbDay = Color(0xFFFFF7E4);
const cityV7CurbNight = Color(0xFF4E3E14);

/// Curb, centre dashes and joints of an unbuilt road at night, drawn untinted so the path's outline stays lit
/// (city_v7_roads.dart).
const cityV7DashNight = Color(0xFFEBEBE4);

/// Unbuilt road paving: sunken grey stone by day, and at night (before the tint) the near-black of the sunken
/// patch it replaces (city_v7_roads.dart).
const cityV7PavingDay = Color(0xFF9AA19F);
const cityV7PavingNight = Color(0xFF050800);

/// Plaza glow colour (city_glow_field.dart).
const cityV7PlazaHue = Color(0xFFFFD696);

/// White of the plaza slab cut-out in the dusk layer (city_dusk_cutout.dart).
const cityV7DuskSlabWhite = Color(0xFFFFFFFF);

/// White of the sky's star dots (city_life_sky.dart).
const cityV7StarWhite = Color(0xFFFFFFFF);
