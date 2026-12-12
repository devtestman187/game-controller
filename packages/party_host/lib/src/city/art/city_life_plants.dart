/// The plants of the City Rush map life (maplife2 slice 2): the 18 trees, whose crowns sway while the trunks stay
/// put, and about 20 bushes on open ground that sway smaller and faster. All of them are sorted back to front by
/// gx + gy and drawn together by the life painter.
///
/// [cityBreeze] is the one shared seeded sine; the chimney smoke reuses it later. Everything here is a pure
/// function of time and layout. At t = 0 every sway is 0, so the still frame draws each tree where the static
/// layer drew it before. A tree whose crown could touch the Plaza stays in the static layer
/// ([cityStaticTreeCells]): the Plaza was painted over the trees there, and the life layer paints over the Plaza.
library;

import 'dart:math' as math;
import 'dart:ui' show Canvas, Color, Offset, Paint, PaintingStyle, Path, PathOperation, Rect, Size, StrokeJoin;

import 'package:toy_look/toy_look.dart';

import 'city_grid.dart';
import 'city_layout.dart';
import 'city_life_lamps.dart';
import 'city_props.dart';
import 'city_tiles.dart' show cityPlazaFountainCell;

/// What a plant is, in drawing order among equals: a bush sits under a tree of the same depth.
enum CityPlantKind {
  /// A seeded bush on open ground.
  bush,

  /// One of the 18 trees of [cityTreeCells].
  tree,
}

/// One plant: its kind, its index in its own list (the seed of its sway), its cell, and its foot on the ground in
/// tile coordinates.
typedef CityPlant = ({CityPlantKind kind, int index, CityCell cell, double gx, double gy});

/// One plant at one moment: its foot on the screen, its crown (or the top of the bush) and the shift of that crown
/// from its rest position, all in screen px.
typedef CityPlantShape = ({CityPlant plant, Offset base, Offset crown, Offset shift});

/// How many bushes there are, and the seed of their placement.
const cityBushCount = 20;
const _bushSeed = 20261208;

/// How far a crown sways at most, in design units, and a bush's top; the bush's period is shorter.
const cityTreeSwayUnits = 3.0;
const cityBushSwayUnits = 1.2;

/// A tree's sway period is 3 to 5 s, a bush's 1.2 to 2.0 s.
const _treePeriodMin = 3.0;
const _treePeriodSpread = 2.0;
const _bushPeriodMin = 1.2;
const _bushPeriodSpread = 0.8;

/// A tree's reach is 0.6 to 1 of the full sway, so the trees do not move in step; the same for bushes.
const _reachMin = 0.6;
const _reachSpread = 0.4;

/// A bush's seed is its index plus this, so its breeze differs from a tree's of the same index.
const _bushBreezeSeed = 100;

/// The bush's size in design units, its top's height above the ground in tile widths, and its outline width.
const _bushWidthUnits = 16.0;
const _bushHeightUnits = 11.0;
const _bushLiftTiles = 0.05;
const _bushOutlineUnits = 1.0;

/// The bush body by day and at night (art table, map redesign 3c).
const _bushBodyDay = Color(0xFF52C94A);
const _bushBodyNight = Color(0xFF14695A);

/// The berries: three to a bush, at these offsets from the bush's centre in design units, each of [_berryRadiusUnits].
/// By night each berry has a soft halo of [_berryGlowUnits] times its radius at [_berryGlowAlpha].
const _berryDay = Color(0xFFFF8FB8);
const _berryNight = Color(0xFFFFB3D9);
const _berryOffsets = <Offset>[Offset(-4, -1.5), Offset(3.5, -2.5), Offset(0.5, 2)];
const _berryRadiusUnits = 2.2;
const _berryGlowUnits = 1.5;
const _berryGlowAlpha = 0.25;

const _golden = 0.6180339887498949;

/// The generator of the bush placement: the same recurrence as the trees' (city_props.dart), a different seed.
const _lcgMultiplier = 1103515245;
const _lcgIncrement = 12345;
const _lcgMask = 0x7fffffff;
const _lcgColumnShift = 8;
const _lcgRowShift = 16;
const _lcgTwoShift = 24;

/// The open 5x5 centre the plants keep off, on tile indices [_centreFirst] to [_centreLast].
const _centreFirst = 4;
const _centreLast = 8;

double _fract(double x) => x - x.floorToDouble();

/// The shared breeze at clock time [t] for [seed]: a sine from -1 to 1 that is 0 at t = 0, with a period seeded
/// between [minPeriod] and [minPeriod] + [spreadPeriod] seconds (3 to 5 s by default). A pure function.
double cityBreeze(double t, int seed, {double minPeriod = _treePeriodMin, double spreadPeriod = _treePeriodSpread}) {
  final period = minPeriod + spreadPeriod * _fract((seed + 1) * _golden);
  return math.sin(2 * math.pi * t / period);
}

/// How far tree [index]'s crown has moved from its rest at [t], in design units (horizontal, up to
/// [cityTreeSwayUnits]); zero at t = 0.
Offset cityTreeSway(double t, int index) {
  final reach = _reachMin + _reachSpread * _fract((index + 3) * _golden);
  return Offset(cityTreeSwayUnits * reach * cityBreeze(t, index), 0);
}

/// How far bush [index]'s top has moved from its rest at [t], in design units (up to [cityBushSwayUnits], with a
/// period of 1.2 to 2.0 s); zero at t = 0.
Offset cityBushSway(double t, int index) {
  final reach = _reachMin + _reachSpread * _fract((index + 5) * _golden);
  final breeze = cityBreeze(t, index + _bushBreezeSeed, minPeriod: _bushPeriodMin, spreadPeriod: _bushPeriodSpread);
  return Offset(cityBushSwayUnits * reach * breeze, 0);
}

bool _inCentre(CityCell cell) =>
    cell.gx >= _centreFirst && cell.gx <= _centreLast && cell.gy >= _centreFirst && cell.gy <= _centreLast;

int _compareDepth(CityPlant a, CityPlant b) {
  final depth = (a.gx + a.gy).compareTo(b.gx + b.gy);
  if (depth != 0) return depth;
  final across = a.gx.compareTo(b.gx);
  return across != 0 ? across : a.kind.index.compareTo(b.kind.index);
}

final List<CityPlant> _bushes = _buildBushes();

List<CityPlant> _buildBushes() {
  final closed = <CityCell>{
    for (final road in cityRoadCells.values) ...road,
    for (final block in cityDistrictBlocks.values)
      for (var dy = 0; dy < 2; dy++)
        for (var dx = 0; dx < 2; dx++) (gx: block.gx + dx, gy: block.gy + dy),
    for (var gx = 0; gx < cityGridSide; gx++)
      for (var gy = 0; gy < cityGridSide; gy++)
        if (isCityPlazaCell((gx: gx, gy: gy)) || _inCentre((gx: gx, gy: gy))) (gx: gx, gy: gy),
    ...cityTreeCells(),
    for (final spot in cityLampSpots()) ...[spot.cell, spot.open],
  };
  final used = <CityCell>{};
  final bushes = <CityPlant>[];
  var state = _bushSeed;
  while (bushes.length < cityBushCount) {
    state = (state * _lcgMultiplier + _lcgIncrement) & _lcgMask;
    final cell = (gx: (state >> _lcgColumnShift) % cityGridSide, gy: (state >> _lcgRowShift) % cityGridSide);
    if (closed.contains(cell) || used.contains(cell)) continue;
    used.add(cell);
    final two = bushes.length < cityBushCount - 1 && (state >> _lcgTwoShift).isOdd;
    // One bush sits near the middle; two sit on opposite corners of the cell, a little off by a seeded jitter.
    final jitter = ((state >> _lcgRowShift) % 20) / 100;
    final spots = two ? [(0.25 + jitter / 2, 0.25 + jitter / 2), (0.75 - jitter / 2, 0.7)] : [(0.35 + jitter, 0.5)];
    for (final (ox, oy) in spots) {
      bushes.add((kind: CityPlantKind.bush, index: bushes.length, cell: cell, gx: cell.gx + ox, gy: cell.gy + oy));
    }
  }
  return List.unmodifiable(bushes);
}

/// The bushes, the same on every call: [cityBushCount] of them, one or two to an open cell, never on the open 5x5
/// centre, a road, the Plaza, a district, a tree cell or a lamp spot. Their [CityPlant.index] is their position in
/// this list.
List<CityPlant> cityBushes() => _bushes;

final List<CityPlant> _plants = _buildPlants();

List<CityPlant> _buildPlants() {
  final trees = cityTreeCells();
  final all = <CityPlant>[
    for (var i = 0; i < trees.length; i++)
      (kind: CityPlantKind.tree, index: i, cell: trees[i], gx: trees[i].gx + 0.5, gy: trees[i].gy + 0.5),
    ..._bushes,
  ]..sort(_compareDepth);
  return List.unmodifiable(all);
}

/// Every tree and bush, back to front by gx + gy: the order the life layer draws them in.
List<CityPlant> cityPlants() => _plants;

// The Plaza as the static layer draws it, in design units: its slab's depth, and the fountain's box around the
// middle tile's centre (the 84-unit ring, the 36-unit pillar and the 16-unit star on top).
const _plazaFirst = 5;
const _plazaLast = 8;
const _slabDepthShare = 0.07;
const _fountainHalfWidth = 42.0;
const _fountainUp = 52.0;
const _fountainDown = 21.0;
const _trunkSteps = 8;
const _trunkReachUnits = 3.0;
const _outlineMarginUnits = 1.0;

/// The design stage: one design unit is one px, so a decision made here holds at every size (the art scales as one).
final CityStage _designStage = CityStage.fit(const Size(cityStageWidth, cityStageHeight));

bool _touchesPlaza(CityCell cell, Path plaza) {
  final base = _designStage.centreOf(cell);
  final crown = _designStage.project(cell.gx + 0.5, cell.gy + 0.5, cityTreeCrownHeightTiles);
  final crownReach = cityTreeCrownRadiusUnits + cityTreeSwayUnits + _outlineMarginUnits;
  const samples = 16;
  for (var k = 0; k <= _trunkSteps; k++) {
    final centre = Offset.lerp(base, crown, k / _trunkSteps)!;
    final radius = k == _trunkSteps ? crownReach : _trunkReachUnits;
    if (plaza.contains(centre)) return true;
    for (var a = 0; a < samples; a++) {
      if (plaza.contains(centre + Offset.fromDirection(a * 2 * math.pi / samples, radius))) return true;
    }
  }
  return false;
}

final List<CityCell> _staticTrees = _buildStaticTrees();

List<CityCell> _buildStaticTrees() {
  final stage = _designStage;
  final slab = _slabDepthShare * cityTileUnits;
  final top = stage.project(_plazaFirst.toDouble(), _plazaFirst.toDouble());
  final right = stage.project(_plazaLast.toDouble(), _plazaFirst.toDouble());
  final bottom = stage.project(_plazaLast.toDouble(), _plazaLast.toDouble());
  final left = stage.project(_plazaFirst.toDouble(), _plazaLast.toDouble());
  final down = Offset(0, slab);
  final hull = Path()..addPolygon([top, right, right + down, bottom + down, left + down, left], true);
  final c = stage.centreOf(cityPlazaFountainCell);
  final fountain = Path()
    ..addRect(
      Rect.fromLTRB(c.dx - _fountainHalfWidth, c.dy - _fountainUp, c.dx + _fountainHalfWidth, c.dy + _fountainDown),
    );
  final plaza = Path.combine(PathOperation.union, hull, fountain);
  return List.unmodifiable([
    for (final cell in cityTreeCells())
      if (_touchesPlaza(cell, plaza)) cell,
  ]);
}

/// The trees the static layer still draws: those whose swaying crown or trunk could touch the Plaza, which the
/// static layer paints over them. Usually none.
List<CityCell> cityStaticTreeCells() => _staticTrees;

/// The trees the life layer draws and sways: every tree of [cityTreeCells] that is not in [cityStaticTreeCells].
List<CityCell> cityLifeTreeCells() => List.unmodifiable([
  for (final cell in cityTreeCells())
    if (!_staticTrees.contains(cell)) cell,
]);

/// The plants of the life layer at clock time [t] on [layout], back to front: every bush and every tree that is not
/// kept static. The sway is in screen px (the design units times the stage's scale). A pure function.
List<CityPlantShape> cityPlantFrame(double t, CityLayout layout) {
  final stage = layout.stage;
  return [
    for (final plant in _plants)
      if (plant.kind == CityPlantKind.bush || !_staticTrees.contains(plant.cell))
        () {
          final isTree = plant.kind == CityPlantKind.tree;
          final sway = isTree ? cityTreeSway(t, plant.index) : cityBushSway(t, plant.index);
          final shift = sway * stage.unit;
          final lift = isTree ? cityTreeCrownHeightTiles : _bushLiftTiles;
          return (
            plant: plant,
            base: stage.project(plant.gx, plant.gy),
            crown: stage.project(plant.gx, plant.gy, lift) + shift,
            shift: shift,
          );
        }(),
  ];
}

/// Draws [shapes] on [canvas] in order with the ink of [look]: a tree as the static layer draws it (trunk, crown,
/// glint) with the crown shifted, a bush as a green mound with an ink outline and three berries. By night the berries
/// carry a soft halo; [daylight] picks the day or the night colours.
void paintCityPlants(
  Canvas canvas,
  CityLayout layout,
  ToyLook look,
  List<CityPlantShape> shapes, {
  required bool daylight,
}) {
  final stage = layout.stage;
  final outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = _bushOutlineUnits * stage.unit
    ..strokeJoin = StrokeJoin.round
    ..color = look.colors.ink;
  final fill = Paint()..color = daylight ? _bushBodyDay : _bushBodyNight;
  final berry = Paint()..color = daylight ? _berryDay : _berryNight;
  final halo = Paint()..color = _berryNight.withValues(alpha: _berryGlowAlpha);
  for (final shape in shapes) {
    if (shape.plant.kind == CityPlantKind.tree) {
      paintCityTree(canvas, stage, shape.plant.cell, look, crownShift: shape.shift);
      continue;
    }
    final mound = Path()
      ..addOval(
        Rect.fromCenter(
          center: shape.crown,
          width: _bushWidthUnits * stage.unit,
          height: _bushHeightUnits * stage.unit,
        ),
      );
    canvas.drawPath(mound, fill);
    canvas.drawPath(mound, outline);
    final berries = [for (final dot in _berryOffsets) shape.crown + dot * stage.unit];
    if (!daylight) {
      for (final centre in berries) {
        canvas.drawCircle(centre, _berryRadiusUnits * _berryGlowUnits * stage.unit, halo);
      }
    }
    for (final centre in berries) {
      canvas.drawCircle(centre, _berryRadiusUnits * stage.unit, berry);
    }
  }
}
