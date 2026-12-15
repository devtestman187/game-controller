/// The living corners of the City Rush map: window lights that warm up and flicker, tiny people carrying
/// lanterns on a short path, chimney smoke, (city_life_lamps.dart) the street lamps beside the built road
/// tiles, (city_life_plants.dart) the swaying trees and bushes, and (city_life_critters.dart) the rabbits, cat and
/// birds. [lifeFrame] is a pure function of time; [CityLifePainter]
/// paints it on top of the static map and repaints from one [CityLifeClock].
///
/// Everything is small, warm and low in contrast, for a TV seen from the couch. The colors are the map's
/// [CityPalette] with only an alpha on top.
library;

import 'dart:math' as math;
import 'dart:ui' show Canvas, Offset, Paint, PaintingStyle, Path, Size;

import 'package:flutter/foundation.dart' show listEquals, mapEquals;
import 'package:flutter/rendering.dart' show CustomPainter;
import 'package:toy_look/toy_look.dart';

import 'city_big_trees.dart' show CityBigTreeSprites;
import 'city_blocker_bake.dart';
import 'city_glow_field.dart' show cityLanternHaloAlpha, cityPeakGlow;
import 'city_grid.dart';
import 'city_layout.dart';
import 'city_life_animals.dart';
import 'city_life_clock.dart';
import 'city_life_critters.dart';
import 'city_life_lamps.dart';
import 'city_life_plants.dart';
import 'city_life_sky.dart';
import 'city_pond.dart' show paintCityPondRipples;
import 'city_prop_sprites.dart' show CityPropSprites;
import 'city_road_theme.dart';
import 'city_sparkles.dart';
import 'city_structures_paint.dart';

export 'city_life_clock.dart';

/// The look the trees are drawn in when the painter is given none.
final ToyLook _fallbackLook = ToyLook.build(palette: ToyPalette.sunny, tv: true);

/// How long one puff of chimney smoke takes from the chimney to gone; the smoke repeats at this period.
const cityLifeSmokePeriod = 4.0;

/// One lit window slit: its four corners and middle on the screen, and how warm its light is, 0 (dark) to 1.
/// [alpha] is the slit's opacity, [warmth] times [cityLifeWindowMaxAlpha].
typedef CityLifeWindow = ({Offset center, Offset p0, Offset p1, Offset p2, Offset p3, double warmth, double alpha});

/// A tiny person on the ground, with the glow of their lantern from 0 to 1. [size] is the body's radius in px;
/// [gx] and [gy] are the place on the board grid (a tile is one unit), for checks that it is on a sidewalk.
typedef CityLifeWalker = ({Offset pos, double glow, double size, double gx, double gy});

/// A puff of smoke: where it is, its radius in px and its opacity from 0 to 1. [source] is the house (0 to 3) whose
/// chimney it comes from; a [ring] is the occasional smoke ring (drawn as an outline) rather than a plain puff.
typedef CityLifePuff = ({Offset pos, double radius, double alpha, bool ring, int source});

/// What lives in one corner district at one moment.
final class CityDistrictLife {
  /// Creates the life of a district.
  const CityDistrictLife({required this.windows, required this.walkers, required this.puffs});

  /// The lit windows on the district's houses.
  final List<CityLifeWindow> windows;

  /// One or two people with lanterns.
  final List<CityLifeWalker> walkers;

  /// The smoke over the chimney.
  final List<CityLifePuff> puffs;

  @override
  bool operator ==(Object other) =>
      other is CityDistrictLife &&
      _same(windows, other.windows) &&
      _same(walkers, other.walkers) &&
      _same(puffs, other.puffs);

  @override
  int get hashCode => Object.hash(Object.hashAll(windows), Object.hashAll(walkers), Object.hashAll(puffs));
}

bool _same<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// The life of the four corner districts at one moment, by corner id.
final class CityLifeFrame {
  /// Creates a frame.
  const CityLifeFrame(this.districts);

  /// Each corner's life.
  final Map<String, CityDistrictLife> districts;

  @override
  bool operator ==(Object other) =>
      other is CityLifeFrame &&
      districts.length == other.districts.length &&
      districts.entries.every((e) => other.districts[e.key] == e.value);

  @override
  int get hashCode => Object.hashAllUnordered(districts.entries.map((e) => Object.hash(e.key, e.value)));
}

// The houses as the static map draws them (city_props.dart): height in tile widths, back to front, and where
// each sits in the 2x2 block. Kept in step by eye: a window here is a glow over a gold slit there.
const _houseHeightsTw = [0.5, 0.38, 0.62, 0.5];
const _houseScale = 0.6;
const _houseOffsets = [(dx: 0, dy: 0), (dx: 1, dy: 0), (dx: 0, dy: 1), (dx: 1, dy: 1)];
const _slitCentres = [0.3, 0.7];
const _slitHalfWidth = 0.08;
const _slitBottomShare = 0.35;
const _slitTopShare = 0.65;

/// The brightest a window slit gets (its alpha at full warmth). Windows are warm from the first frame.
const cityLifeWindowMaxAlpha = 0.85;

/// The flicker: the light swings between 0.56 and 1 of its warmth, once every 5 to 8 s.
const _flickerDepth = 0.22;
const _flickerBase = 0.78;
const _flickerPeriodBase = 5.0;
const _flickerPeriodSpread = 3.0;

/// The walkers: two a district, a to-and-fro walk of this many seconds on the sidewalk beside the district's own
/// road (its first two tiles), on the side of the district. [_walkAlongFrom] and [_walkAlongTo] are the ends in
/// tiles from the road's first tile centre along the road; [_walkSidewalk] is the distance across, with the two
/// walkers a little to each side of it.
const _walkPeriod = 36.0;
const _walkAlongFrom = -0.3;
const _walkAlongTo = 1.3;
const _walkSidewalk = 1.0;
const _walkLane = 0.15;
const _walkersPerDistrict = 2;

/// A walker is twice what it was: body radius in tile widths (was 0.026), lantern dot and glow likewise.
const _walkerBodyTiles = 0.052;

/// Every house has a chimney, this far into its tile.
const _chimneyInset = 0.3;
const _puffCount = 3;
const _puffRiseTiles = 0.55;
const _puffMinRadiusTiles = 0.06;
const _puffGrowRadiusTiles = 0.105;
const _puffMaxAlpha = 0.3;

/// The wind pushes the smoke sideways, by up to this many tiles at the end of a puff's life, with the sign of the
/// shared [cityBreeze] of the chimney's seed.
const _puffDriftTiles = 0.18;

/// Each chimney blows a smoke ring once every [cityLifeSmokeRingPeriod] seconds; the ring lives as long as a puff.
const cityLifeSmokeRingPeriod = 12.0;
const _ringMinRadiusTiles = 0.05;
const _ringGrowRadiusTiles = 0.1;
const _ringOffsetSeconds = 2.9;
const _ringStrokeTiles = 0.012;

/// The seed of the breeze that drives chimney [source] of district number [districtIndex].
int cityLifeSmokeBreezeSeed(int districtIndex, int source) => 40 + districtIndex * _houseOffsets.length + source;

double _clamp01(double x) => x < 0 ? 0 : (x > 1 ? 1 : x);

/// The life of the four corner districts at [t] seconds on [layout]'s stage. A pure function: the same time
/// and layout always give the same frame, and the smoke repeats every [cityLifeSmokePeriod].
CityLifeFrame lifeFrame(double t, CityLayout layout) {
  final stage = layout.stage;
  final result = <String, CityDistrictLife>{};
  var index = 0;
  for (final entry in cityDistrictBlocks.entries) {
    final block = entry.value;
    final seed = index * 8;
    final windows = <CityLifeWindow>[];
    for (var h = 0; h < _houseOffsets.length; h++) {
      final gx = (block.gx + _houseOffsets[h].dx).toDouble();
      final gy = (block.gy + _houseOffsets[h].dy).toDouble();
      final height = _houseHeightsTw[h] * _houseScale;
      for (var s = 0; s < _slitCentres.length; s++) {
        final phase = toyFract((seed + h * 2 + s + 1) * toyGolden);
        Offset on(double u, double up) => stage.project(gx + 1, gy + u, height * up);
        final (u0, u1) = (_slitCentres[s] - _slitHalfWidth, _slitCentres[s] + _slitHalfWidth);
        final flicker = toyWindowPulse(t, phase, _flickerPeriodBase, _flickerPeriodSpread, _flickerBase, _flickerDepth);
        final warmth = _clamp01(flicker);
        windows.add((
          center: on(_slitCentres[s], (_slitBottomShare + _slitTopShare) / 2),
          p0: on(u0, _slitBottomShare),
          p1: on(u1, _slitBottomShare),
          p2: on(u1, _slitTopShare),
          p3: on(u0, _slitTopShare),
          warmth: warmth,
          alpha: cityLifeWindowMaxAlpha * warmth,
        ));
      }
    }
    // Two walkers on the sidewalk beside the district's own road: along its first two tiles, on the district's side.
    final tile = layout.tileSize;
    final road = cityRoadCells[entry.key]!;
    final from = (gx: road[0].gx + 0.5, gy: road[0].gy + 0.5);
    final along = (dx: (road[1].gx - road[0].gx).toDouble(), dy: (road[1].gy - road[0].gy).toDouble());
    final across = (dx: -along.dy, dy: along.dx);
    final toward = across.dx * (block.gx + 1 - from.gx) + across.dy * (block.gy + 1 - from.gy);
    final side = toward < 0 ? -1.0 : 1.0;
    final walkers = <CityLifeWalker>[];
    for (var w = 0; w < _walkersPerDistrict; w++) {
      final phase = toyFract((seed + 5 + w) * toyGolden);
      final s = toyFract(t / _walkPeriod + phase);
      final to = s < 0.5 ? 2 * s : 2 - 2 * s;
      final u = to * to * (3 - 2 * to);
      final run = _walkAlongFrom + (_walkAlongTo - _walkAlongFrom) * u;
      final lane = _walkSidewalk + (w == 0 ? -_walkLane : _walkLane);
      final gx = from.gx + along.dx * run + across.dx * side * lane;
      final gy = from.gy + along.dy * run + across.dy * side * lane;
      walkers.add((
        pos: stage.project(gx, gy),
        glow: cityPeakGlow(0.7 + 0.3 * math.sin(t * 2.1 + phase * 2 * math.pi)),
        size: _walkerBodyTiles * tile,
        gx: gx,
        gy: gy,
      ));
    }
    // Every house smokes: three puffs a chimney, and now and then a ring.
    final puffs = <CityLifePuff>[];
    for (var h = 0; h < _houseOffsets.length; h++) {
      final roof = _houseHeightsTw[h] * _houseScale;
      final chimney = stage.project(
        block.gx + _houseOffsets[h].dx + _chimneyInset,
        block.gy + _houseOffsets[h].dy + _chimneyInset,
        roof,
      );
      final breeze = cityBreeze(t, cityLifeSmokeBreezeSeed(index, h));
      Offset at(double age) => chimney + Offset(breeze * _puffDriftTiles * tile * age, -age * _puffRiseTiles * tile);
      final shift = toyFract((seed + h + 1) * toyGolden) * cityLifeSmokePeriod;
      for (var k = 0; k < _puffCount; k++) {
        final age = toyFract((t + shift) / cityLifeSmokePeriod + k / _puffCount);
        puffs.add((
          pos: at(age),
          radius: (_puffMinRadiusTiles + _puffGrowRadiusTiles * age) * tile,
          alpha: _puffMaxAlpha * (1 - age) * _clamp01(age * 8),
          ring: false,
          source: h,
        ));
      }
      final local = (t + _ringOffsetSeconds * (index * _houseOffsets.length + h)) % cityLifeSmokeRingPeriod;
      if (local < cityLifeSmokePeriod) {
        final age = local / cityLifeSmokePeriod;
        puffs.add((
          pos: at(age),
          radius: (_ringMinRadiusTiles + _ringGrowRadiusTiles * age) * tile,
          alpha: _puffMaxAlpha * (1 - age) * _clamp01(age * 8),
          ring: true,
          source: h,
        ));
      }
    }
    result[entry.key] = CityDistrictLife(windows: windows, walkers: walkers, puffs: puffs);
    index++;
  }
  return CityLifeFrame(result);
}

/// Paints the map's life at the time [clock] says, over the static map, on the same [layout]: the street lamps
/// ([cityLampFrame], lit by [built]) and [lifeFrame]. With no [clock] (the life switch off, or reduced motion) it
/// paints one still frame at t = 0: lamps lit from the built counts with no flare or flicker, nothing moving.
class CityLifePainter extends CustomPainter {
  /// Creates a painter that repaints each time [clock] notifies, or never when [clock] is null. [built] is each
  /// road's drawn built count ([cityLampBuilt]); [litSince] is the clock time each lamp turned lit, by [cityLampKey].
  CityLifePainter({
    required this.layout,
    this.clock,
    this.built = const {},
    this.litSince = const {},
    this.look,
    this.lampLit,
    this.daylight = false,
    this.structures = const [],
    this.themes,
    this.baked,
    this.bigTrees,
    this.lights = true,
    this.spritesLoaded = false,
    this.propsLoaded = false,
    this.props,
    this.nightMix,
  }) : super(repaint: clock);

  /// The New look's prop images: the fox and the hens are drawn from them above the tint (batch 3C), swaying and pecking
  /// with the clock; null draws none. Only used while [propsLoaded].
  final CityPropSprites? props;

  /// 0 for the day set of the fox and the hens, 1 for the night set, between them a crossfade; null follows [daylight].
  final double? nightMix;

  /// Whether the street lamps are drawn from images in the still layer (the New look's props): today's painted lamps, their
  /// glow and the day blockers they cast stay off. False while the props load, when they failed, and with the switch off.
  final bool propsLoaded;

  /// Whether the houses are drawn from images (their windows and chimneys are in the pictures): the window glows and
  /// the chimney smoke stay off. False while the sprites load, or when they failed, so the painted houses keep theirs.
  final bool spritesLoaded;

  /// Whether the night halos (berries, sparkles, lanterns) are drawn; the lamp heads stay.
  final bool lights;

  /// The four big canopies as images, drawn first (they lean about their trunk tops); null draws none, as when the
  /// static layer holds whole trees.
  final CityBigTreeSprites? bigTrees;

  /// The baked image of the settled day sun blockers, drawn before the live lamps; null paints every blocker live.
  final CityBakedBlockers? baked;

  /// The road theme of each seat (null for an unseated seat): lamps of a seated road take its colours and lamp hex,
  /// the rest warm white. Null keeps the gold lamps.
  final Map<int, CityRoadTheme?>? themes;

  /// The winner structures to draw, each with its color: they stand among the trees and bushes by depth, still.
  final List<CityStructureMark> structures;

  /// [structures] built once for this painter's layout and look, back to front.
  late final List<CityStructureDrawing> _structureDrawings = cityStructureDrawings(
    layout,
    look ?? _fallbackLook,
    structures,
  );

  /// The map sparkles over the big trees and the pond; their state is kept between frames.
  late final CitySparkleField _sparkles = CitySparkleField(layout.stage);

  /// Whether it is day: the window lights stay off.
  final bool daylight;

  /// How lit each lamp is (0 to 1), in place of the built-count rule; null keeps the rule.
  final CityLampLit? lampLit;

  /// The geometry the static map was drawn with.
  final CityLayout layout;

  /// The look the trees are drawn in (their ink); null draws them in the sunny TV look.
  final ToyLook? look;

  /// The map clock; its value is the time in seconds. Null paints the still frame at t = 0.
  final CityLifeClock? clock;

  /// The built tile count of each road: tile i is built, and its lamp lit, when i is below the count.
  final Map<String, int> built;

  /// The clock time at which each lamp turned lit after the map appeared, by [cityLampKey]; a lamp with no entry
  /// shows no flare.
  final Map<String, double> litSince;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock?.value ?? 0.0;
    // Batch 3D: the sky (clouds, the night moon with its glow, the stars) lies under everything else the life layer draws.
    final sky = propsLoaded ? props : null;
    if (sky != null) {
      paintCitySky(
        canvas,
        layout.stage,
        sky,
        t: t,
        nightMix: nightMix ?? (daylight ? 0.0 : 1.0),
        moving: clock != null,
      );
    }
    // The pond ripples come just before the big canopies, and only with a clock: no clock, no ripples.
    // Batch 3A: with the props loaded, the pond ripples, the big canopies, the trees, the bushes and the critters are off.
    if (clock != null && !propsLoaded) paintCityPondRipples(canvas, layout.stage, t, daylight: daylight);
    // The big canopies lie under everything else the life layer draws.
    if (!propsLoaded) bigTrees?.paint(canvas, t);
    // The trees and bushes first, back to front, with the ground critters sorted in among them by gx + gy, so the
    // lamps and the rest of the life stay above them. The flying birds come last of all.
    final plants = propsLoaded ? const <CityPlantShape>[] : cityPlantFrame(t, layout);
    final critters = propsLoaded ? const <CityCritterShape>[] : cityCritterFrame(t, layout);
    final ground = [
      for (final c in critters)
        if (!cityCritterFlies(c.critter)) c,
    ]..sort((a, b) => cityCritterDepth(a.critter).compareTo(cityCritterDepth(b.critter)));
    final plantLook = look ?? _fallbackLook;
    var next = 0;
    var nextStructure = 0;
    for (final plant in plants) {
      final depth = plant.plant.gx + plant.plant.gy;
      while (next < ground.length && cityCritterDepth(ground[next].critter) < depth) {
        paintCityCritters(canvas, layout, [ground[next++]]);
      }
      while (nextStructure < _structureDrawings.length && _structureDrawings[nextStructure].depth < depth) {
        _structureDrawings[nextStructure++].paint(canvas);
      }
      paintCityPlants(canvas, layout, plantLook, [plant], daylight: daylight, halo: lights);
    }
    paintCityCritters(canvas, layout, ground.sublist(next));
    final animals = propsLoaded ? props : null;
    if (animals != null) {
      paintCityFoxAndHens(
        canvas,
        layout.stage,
        animals,
        t: t,
        nightMix: nightMix ?? (daylight ? 0.0 : 1.0),
        moving: clock != null,
      );
    }
    for (var i = nextStructure; i < _structureDrawings.length; i++) {
      _structureDrawings[i].paint(canvas);
    }
    paintCitySparkles(canvas, _sparkles, t, daylight: daylight, tile: layout.tileSize, halo: lights);
    final bake = daylight && !propsLoaded ? baked : null;
    if (bake != null) paintCityBakedBlockers(canvas, bake);
    if (!propsLoaded) {
      paintCityLamps(
        canvas,
        layout,
        cityLampFrame(t, layout, built, litSince, lampLit: lampLit, themes: themes),
        daylight: daylight,
        bakedLamps: bake?.covered,
      );
    }
    final frame = lifeFrame(t, layout);
    final tile = layout.tileSize;
    for (final life in frame.districts.values) {
      for (final window in daylight || spritesLoaded ? const <CityLifeWindow>[] : life.windows) {
        final light = cityMix(CityPalette.warn, CityPalette.paper, window.warmth * 0.5);
        canvas.drawCircle(window.center, tile * 0.06, Paint()..color = light.withValues(alpha: 0.1 * window.warmth));
        final path = Path()..addPolygon([window.p0, window.p1, window.p2, window.p3], true);
        canvas.drawPath(path, Paint()..color = light.withValues(alpha: window.alpha));
      }
      for (final walker in life.walkers) {
        final lantern = walker.pos + Offset(tile * 0.07, -tile * 0.1);
        if (lights) {
          final halo = toyLightClamp(CityPalette.gold).withValues(alpha: cityLanternHaloAlpha * walker.glow);
          canvas.drawCircle(lantern, tile * 0.14, Paint()..color = halo);
        }
        canvas.drawCircle(lantern, tile * 0.04, Paint()..color = CityPalette.gold.withValues(alpha: 0.8 * walker.glow));
        canvas.drawCircle(
          walker.pos + Offset(0, -tile * 0.07),
          walker.size,
          Paint()..color = CityPalette.ink.withValues(alpha: 0.75),
        );
      }
      for (final puff in spritesLoaded ? const <CityLifePuff>[] : life.puffs) {
        final paint = Paint()..color = CityPalette.paper.withValues(alpha: puff.alpha);
        if (puff.ring) {
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = tile * _ringStrokeTiles;
        }
        canvas.drawCircle(puff.pos, puff.radius, paint);
      }
    }
    paintCityCritters(canvas, layout, [
      for (final c in critters)
        if (cityCritterFlies(c.critter)) c,
    ]);
  }

  @override
  bool shouldRepaint(CityLifePainter oldDelegate) =>
      oldDelegate.layout != layout ||
      oldDelegate.look != look ||
      oldDelegate.clock != clock ||
      oldDelegate.lampLit != lampLit ||
      oldDelegate.daylight != daylight ||
      oldDelegate.lights != lights ||
      oldDelegate.spritesLoaded != spritesLoaded ||
      oldDelegate.propsLoaded != propsLoaded ||
      !identical(oldDelegate.props, props) ||
      oldDelegate.nightMix != nightMix ||
      !identical(oldDelegate.baked, baked) ||
      !identical(oldDelegate.bigTrees, bigTrees) ||
      !listEquals(oldDelegate.structures, structures) ||
      !mapEquals(oldDelegate.themes, themes) ||
      !mapEquals(oldDelegate.built, built) ||
      !mapEquals(oldDelegate.litSince, litSince);
}
