import 'package:flutter/rendering.dart';
import 'package:toy_look/toy_look.dart' show ToyLight;

import '../city/art/city_grid.dart';
import '../city/art/city_props.dart' show cityHouseHeightTiles;
import '../city/rules.dart';

/// The map's night scrim: navy-black at about 55% opacity.
const openingScrimColor = ToyLight.nightScrim;

/// The tiles one opening card describes, which the scrim leaves lit (polish C2). Built only from the board's own
/// tables in city_grid: no map data of its own.
///
/// [beat] is the card, 0 to 2: card 1 lights the four districts and the Plaza; card 2 the districts of the
/// [seatedRoadIds] (a corner id or a lane id, as the opening plan's player roadId names it); card 3 every road and the Plaza.
/// Any other beat lights nothing.
Set<CityCell> openingLitCells(int beat, Iterable<String> seatedRoadIds) {
  switch (beat) {
    case 0:
      return {for (final corner in cityDistrictBlocks.keys) ..._district(corner), ..._plaza()};
    case 1:
      final laneSuffix = CityRules.standard.laneSuffix;
      final corners = {
        for (final id in seatedRoadIds) id.endsWith(laneSuffix) ? id.substring(0, id.length - laneSuffix.length) : id,
      };
      return {
        for (final corner in corners)
          if (cityDistrictBlocks.containsKey(corner)) ..._district(corner),
      };
    case 2:
      return {for (final road in cityRoadCells.values) ...road, ..._plaza()};
    default:
      return const {};
  }
}

Iterable<CityCell> _district(String corner) sync* {
  final block = cityDistrictBlocks[corner]!;
  for (var dx = 0; dx < 2; dx++) {
    for (var dy = 0; dy < 2; dy++) {
      yield (gx: block.gx + dx, gy: block.gy + dy);
    }
  }
}

Iterable<CityCell> _plaza() sync* {
  for (var gx = 0; gx < cityGridSide; gx++) {
    for (var gy = 0; gy < cityGridSide; gy++) {
      if (isCityPlazaCell((gx: gx, gy: gy))) yield (gx: gx, gy: gy);
    }
  }
}

/// Dims the whole [stage] area except the [lit] tiles. A lit road or Plaza tile is its flat diamond; a lit district
/// tile is the column its own house rises through, cut at that house's height (polish C4, C5), so the houses stay as
/// bright as the ground and no bright band shows above a short one. Pass the
/// same [CityStage] the map is drawn with (`CityStage.fit(size)` of the map's own box) so the holes line up. The path
/// is built once per painter, so build a new painter per beat and not per frame.
class OpeningScrimPainter extends CustomPainter {
  OpeningScrimPainter({required this.stage, required this.lit, this.color = openingScrimColor});

  final CityStage stage;
  final Set<CityCell> lit;
  final Color color;

  /// The dimmed area: the stage's box minus the lit diamonds. Built on first use and kept.
  late final Path scrimPath = _build();

  Path _build() {
    final holes = Path();
    final blockOf = {
      for (final entry in cityDistrictBlocks.entries)
        for (final cell in _district(entry.key)) cell: entry.value,
    };
    for (final cell in lit) {
      final ground = stage.diamond(cell);
      final block = blockOf[cell];
      if (block == null) {
        holes.addPolygon(ground, true);
        continue;
      }
      // The diamond swept up to its own house: top, right and left raised; right, bottom, left on the ground.
      final top = stage.diamond(cell, cityHouseHeightTiles(block, cell));
      holes.addPolygon([top[0], top[1], ground[1], ground[2], ground[3], top[3]], true);
    }
    return Path.combine(PathOperation.difference, Path()..addRect(Offset.zero & stage.size), holes);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(scrimPath, Paint()..color = color);
  }

  @override
  bool shouldRepaint(OpeningScrimPainter oldDelegate) =>
      oldDelegate.stage.size != stage.size ||
      oldDelegate.stage.unit != stage.unit ||
      oldDelegate.stage.origin != stage.origin ||
      oldDelegate.color != color ||
      oldDelegate.lit.length != lit.length ||
      !oldDelegate.lit.containsAll(lit);
}
