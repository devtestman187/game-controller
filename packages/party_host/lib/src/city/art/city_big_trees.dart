/// The four big flowering trees of the city map (map redesign 3a, enlarged in 3f-b), painted in the static layer
/// (they change only with daylight). The colours are the art table's landmark palette, day and night.
///
/// Every tree is [_treeScale] times its first size: its painted canopy is more than 1.2 tiles wide. The trees stand on
/// open cells (no road, house, Plaza, open centre, seeded tree or lamp cell), at least three tiles apart, and no part of
/// a canopy reaches a road diamond, the Plaza, a house block, a name bar, a lamp or a HUD room (3f-b, tier 3 of the
/// placement search: no cell of the south and east gardens is clear of the roads at this size with a visible trunk).
/// The lamp spot list is not touched by them (it is built before, from the seeded trees only), and a test pins it.
///
/// Everything a tree draws above its trunk stays inside its canopy box ([cityBigTreeCanopy]); at night each flower
/// glows with a soft halo that reaches [cityBigHaloUnits] past the flower's edge and still stays inside that box.
library;

import 'dart:math' as math;
import 'dart:typed_data' show Float64List;
import 'dart:ui' show Canvas, Color, Offset, Paint, PaintingStyle, Path, Rect, StrokeCap, StrokeJoin;
import 'dart:ui' as ui show Gradient;

import 'package:toy_look/toy_look.dart';

import 'city_grid.dart';
import 'city_shadows.dart';

/// How many times its first size (a canopy 62 units across) a big tree is drawn. At 2.5 the painted canopy is 1.22 tiles
/// wide; never below 2.0.
const _treeScale = 2.5;

/// Half the width of a big tree's canopy box, in design units.
const cityBigTreeCanopyRadiusUnits = 34.0 * _treeScale;

/// A flower's radius and its night halo's reach beyond the flower's edge, in design units.
const cityBigFlowerRadiusUnits = 4.5 * _treeScale;
const cityBigHaloUnits = 8.0 * _treeScale;

/// The tree cells (3f-b, tier 3): open cells in the two northern gardens, at least three tiles apart, each with its
/// canopy clear of every road diamond, the Plaza, the houses, the name bars, the lamps and the HUD rooms.
const _cells = <CityCell>[(gx: 5, gy: 1), (gx: 9, gy: 0), (gx: 2, gy: 6), (gx: 0, gy: 9)];

/// The crown's height above the ground in tile widths (the trunk's height): high enough that the canopy hangs clear of
/// the ground with a trunk showing under it.
const _crownHeightTiles = 1.04;

/// The leaves' base circle, the mid lobe, the light lobe (radius and offset from the crown), in design units.
const _baseRadius = 31.0 * _treeScale;
const _midRadius = 24.0 * _treeScale;
const _lightRadius = 13.0 * _treeScale;
const _lightOffset = Offset(-10 * _treeScale, -11 * _treeScale);

/// The ink outline width and the trunk's ink and wood widths, in design units.
const _outlineUnits = 1.4 * _treeScale;
const _trunkInkUnits = 9.0 * _treeScale;
const _trunkWoodUnits = 6.0 * _treeScale;
const _trunkRimUnits = 1.6 * _treeScale;

/// The cast shadow's size, in design units.
const _shadowWidthUnits = 46.0 * _treeScale;
const _shadowHeightUnits = 18.0 * _treeScale;

/// The flowers: how many on each tree, and the two rings they sit on (distance from the crown). The outer ring's
/// distance plus the flower's radius plus the halo stays under [cityBigTreeCanopyRadiusUnits].
const _flowerCount = 8;
const _innerRing = 11.0 * _treeScale;
const _outerRing = 20.0 * _treeScale;
const _haloAlpha = 0.7;

/// The day leaves (dark, mid, light) and the night leaves.
const _leavesDay = (Color(0xFF1E8F4A), Color(0xFF3FBF3F), Color(0xFF8FE04A));
const _leavesNight = (Color(0xFF0B3D3A), Color(0xFF167A5E), Color(0xFF2FA37A));

/// The trunk (wood, sun-side rim) by day and at night.
const _trunkDay = Color(0xFF8A5A3A);
const _trunkRimDay = Color(0xFFC58A5A);
const _trunkNight = Color(0xFF3A2A3F);

/// The flower set by day (pink, yellow, coral, white) and the night glow (pink, cyan, gold, violet).
const _flowersDay = [Color(0xFFFF5FA2), Color(0xFFFFD23F), Color(0xFFFF6B4A), Color(0xFFFFFFFF)];
const _flowersNight = [Color(0xFFFF7AC8), Color(0xFF7DF9FF), Color(0xFFFFE66D), Color(0xFFB388FF)];

/// The day shadow leans right: its centre moves [_shadowShiftUnits] and its top-to-bottom shear is [_shadowShear], so it
/// stays inside the canopy box's width (57.5 + 14 + 7.7 units of the 85 the box allows, times the tree scale).
const _shadowShiftUnits = 14.0;
const _shadowShear = 0.35;

/// The night cast shadow: a deep navy at 55% (never black). The day one is the violet of city_shadows.dart.
const _shadowNight = Color(0x8C0B1030);

/// The four big tree cells, one per corner zone, the same on every call.
List<CityCell> cityBigTreeCells() => _cells;

Offset _crown(CityStage stage, CityCell cell) => stage.project(cell.gx + 0.5, cell.gy + 0.5, _crownHeightTiles);

/// The canopy box of the big tree on [cell] on [stage], in screen px: everything the tree draws above its trunk,
/// halos included, stays inside it.
Rect cityBigTreeCanopy(CityStage stage, CityCell cell) => Rect.fromCenter(
  center: _crown(stage, cell),
  width: 2 * cityBigTreeCanopyRadiusUnits * stage.unit,
  height: 2 * cityBigTreeCanopyRadiusUnits * stage.unit,
);

/// The centres of the flowers of the big tree on [cell] on [stage], in screen px: eight, alternating between an inner
/// and an outer ring, turned a little differently on each tree.
List<Offset> cityBigTreeFlowerCentres(CityStage stage, CityCell cell) {
  final crown = _crown(stage, cell);
  final turn = _cells.indexOf(cell) * 0.5;
  return [
    for (var k = 0; k < _flowerCount; k++)
      crown +
          Offset.fromDirection(
            turn + k * 2 * math.pi / _flowerCount,
            (k.isEven ? _outerRing : _innerRing) * stage.unit,
          ),
  ];
}

/// Paints the big trees on [canvas], back to front. By day the flowers are the art table's pink, yellow, coral and white;
/// at night they are the glow colours with a halo of [cityBigHaloUnits] around each, unless [glow] is false (a switch
/// for tests: it changes nothing by day).
/// By day each tree casts a skewed violet shadow ([cityShadowColour]) unless [shadows] is false (a switch for tests).
void paintCityBigTrees(
  Canvas canvas,
  CityStage stage,
  ToyLook look, {
  required bool daylight,
  bool glow = true,
  bool shadows = true,
}) {
  final cells = [..._cells]..sort((a, b) => (a.gx + a.gy).compareTo(b.gx + b.gy));
  for (final cell in cells) {
    _paintTree(canvas, stage, look, cell, daylight: daylight, glow: glow, shadows: shadows);
  }
}

/// The day shadow of the tree on [cell]: the old flat oval, pushed along the sun's direction and sheared, so it leans
/// to the right. It stays inside the canopy box's width.
Path _daySilhouette(CityStage stage, CityCell cell) {
  final unit = stage.unit;
  final base = stage.centreOf(cell);
  final oval = Path()
    ..addOval(Rect.fromCenter(center: base, width: _shadowWidthUnits * unit, height: _shadowHeightUnits * unit));
  final shear = _shadowShear;
  final shift = _shadowShiftUnits * unit;
  final matrix = Float64List.fromList([1, 0, 0, 0, shear, 1, 0, 0, 0, 0, 1, 0, shift - shear * base.dy, 0, 0, 1]);
  return oval.transform(matrix);
}

void _paintTree(
  Canvas canvas,
  CityStage stage,
  ToyLook look,
  CityCell cell, {
  required bool daylight,
  required bool glow,
  required bool shadows,
}) {
  final unit = stage.unit;
  final base = stage.centreOf(cell);
  final crown = _crown(stage, cell);
  final leaves = daylight ? _leavesDay : _leavesNight;
  final ink = look.colors.ink;

  if (daylight) {
    if (shadows) paintCityShadow(canvas, stage, _daySilhouette(stage, cell));
  } else {
    canvas.drawOval(
      Rect.fromCenter(center: base, width: _shadowWidthUnits * unit, height: _shadowHeightUnits * unit),
      Paint()..color = _shadowNight,
    );
  }
  canvas.drawLine(
    base,
    crown,
    Paint()
      ..color = ink
      ..strokeWidth = _trunkInkUnits * unit
      ..strokeCap = StrokeCap.round,
  );
  canvas.drawLine(
    base,
    crown,
    Paint()
      ..color = daylight ? _trunkDay : _trunkNight
      ..strokeWidth = _trunkWoodUnits * unit
      ..strokeCap = StrokeCap.round,
  );
  if (daylight) {
    final rim = Offset(-2 * _treeScale * unit, 0);
    canvas.drawLine(
      base + rim,
      crown + rim,
      Paint()
        ..color = _trunkRimDay
        ..strokeWidth = _trunkRimUnits * unit,
    );
  }

  final base0 = Path()..addOval(Rect.fromCircle(center: crown, radius: _baseRadius * unit));
  canvas.drawPath(base0, Paint()..color = leaves.$1);
  canvas.drawPath(
    base0,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _outlineUnits * unit
      ..strokeJoin = StrokeJoin.round
      ..color = ink,
  );
  canvas.drawCircle(crown, _midRadius * unit, Paint()..color = leaves.$2);
  canvas.drawCircle(crown + _lightOffset * unit, _lightRadius * unit, Paint()..color = leaves.$3);

  final flowers = cityBigTreeFlowerCentres(stage, cell);
  final palette = daylight ? _flowersDay : _flowersNight;
  final haloReach = (cityBigFlowerRadiusUnits + cityBigHaloUnits) * unit;
  final tree = _cells.indexOf(cell);
  if (!daylight && glow) {
    for (var k = 0; k < flowers.length; k++) {
      final colour = palette[(k + tree) % palette.length];
      final shader = ui.Gradient.radial(
        flowers[k],
        haloReach,
        [colour.withValues(alpha: _haloAlpha), colour.withValues(alpha: 0)],
        [cityBigFlowerRadiusUnits / (cityBigFlowerRadiusUnits + cityBigHaloUnits), 1],
      );
      canvas.drawCircle(flowers[k], haloReach, Paint()..shader = shader);
    }
  }
  for (var k = 0; k < flowers.length; k++) {
    canvas.drawCircle(
      flowers[k],
      cityBigFlowerRadiusUnits * unit,
      Paint()..color = palette[(k + tree) % palette.length],
    );
  }
}
