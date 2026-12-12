/// The street lamps of the City Rush map (maplife2 slice 1): one beside road tiles 0, 2 and 4 of every road, on the
/// tile's open side. A lamp is dark until the road tile beside it is built, then flares warm gold for about 0.8 s
/// and keeps a soft glow with a slight flicker.
///
/// [cityLampSpots] is a pure list, [cityLampGlow] and [cityLampFrame] are pure functions of time, layout and the
/// built counts, and [paintCityLamps] draws a frame. The life painter composes them with the other life.
library;

import 'dart:math' as math;
import 'dart:ui' show Canvas, Color, Gradient, Offset, Paint, Rect, StrokeCap;

import 'package:toy_look/toy_look.dart';

import 'city_grid.dart';
import 'city_layout.dart';
import 'city_props.dart';
import 'city_road_theme.dart';
import 'city_scene.dart';
import 'city_shadows.dart';
import 'city_sun_blockers.dart';

/// The road tiles that get a lamp: every other tile from the first, never the Plaza tile.
const cityLampTileIndices = [0, 2, 4];

/// How long a lamp's flare lasts after it turns lit, in seconds.
const cityLampFlareSeconds = 0.8;

/// The glow's width in tile widths at the top of the flare and at rest.
const cityLampPeakTiles = 0.35;
const cityLampSteadyTiles = 0.2;

/// The flare climbs from nothing to its peak in this many seconds, then falls to rest by [cityLampFlareSeconds].
const _attackSeconds = 0.1;

/// The resting glow flickers by this share of its width, on a seeded period of [_flickerBaseSeconds] plus up to
/// [_flickerSpreadSeconds]. The sine starts at zero, so the still frame at t = 0 has no flicker.
const _flickerShare = 0.05;
const _flickerBaseSeconds = 1.6;
const _flickerSpreadSeconds = 1.5;

/// The glow's centre opacity at rest and at the top of the flare.
const _steadyAlpha = 0.4;
const _peakAlpha = 0.75;

/// The lamp's pole height in tiles, the pole width and the head radius in tile widths.
const _poleHeightTiles = 0.4;
const _poleWidthTiles = 0.04;
const _headRadiusTiles = 0.085;
const _centreRadiusTiles = 0.045;

/// The by-day sun blocker's radius in tile widths.
const cityBlockerRadiusTiles = 0.17;

const _golden = 0.6180339887498949;

/// Which side of a road tile a lamp prefers, back sides first so the pole rises over open ground, not the road.
const _sides = [(dx: -1, dy: 0), (dx: 0, dy: -1), (dx: 1, dy: 0), (dx: 0, dy: 1)];

/// Where one lamp stands: the road and tile it lights beside, that tile's cell, the open cell it stands next to, and
/// its foot on the edge between the two, in tile coordinates.
typedef CityLampSpot = ({String roadId, int tileIndex, CityCell cell, CityCell open, double gx, double gy});

/// One lamp at one moment: its foot and head on the screen, whether it is lit, and its glow radius in px and the
/// opacity at the glow's centre (both 0 while dark). [theme] is its road's theme (null for an unseated road or when
/// the frame was given no themes) and [light] the lamp light colour: the theme's lamp hex, [cityWarmWhiteLamp] on an
/// unseated road, or null when the frame was given no themes (the lamp keeps its gold).
typedef CityLampShape = ({
  String roadId,
  int tileIndex,
  Offset base,
  Offset head,
  bool lit,
  double glowRadius,
  double glowAlpha,
  CityRoadTheme? theme,
  Color? light,
});

/// The glow of a lit lamp: its diameter in tile widths and its centre opacity.
typedef CityLampGlow = ({double diameterTiles, double alpha});

/// How lit the lamp beside tile [tileIndex] of road [roadId] is, from 0 (dark) to 1 (lit); a fraction is dim. It
/// replaces the built-count rule when the map is given one.
typedef CityLampLit = double Function(String roadId, int tileIndex);

/// The key of the lamp beside [roadId]'s tile [tileIndex], for maps from lamp to value.
String cityLampKey(String roadId, int tileIndex) => '$roadId:$tileIndex';

/// The built count of every road on [scene], as the overlay draws it: a road nobody stands on is all unbuilt, and
/// tile i is built when i is below the count. The lamps are lit by the same count.
Map<String, int> cityLampBuilt(CityScene scene) => {
  for (final road in scene.roads) road.roadId: road.isSeated ? road.builtTiles : 0,
};

bool _isOpen(CityCell cell, Set<CityCell> closed) =>
    cell.gx >= 0 && cell.gy >= 0 && cell.gx < cityGridSide && cell.gy < cityGridSide && !closed.contains(cell);

final List<CityLampSpot> _spots = _buildSpots();

List<CityLampSpot> _buildSpots() {
  final closed = <CityCell>{
    for (final road in cityRoadCells.values) ...road,
    for (final block in cityDistrictBlocks.values)
      for (var dy = 0; dy < 2; dy++)
        for (var dx = 0; dx < 2; dx++) (gx: block.gx + dx, gy: block.gy + dy),
    for (var gx = 0; gx < cityGridSide; gx++)
      for (var gy = 0; gy < cityGridSide; gy++)
        if (isCityPlazaCell((gx: gx, gy: gy))) (gx: gx, gy: gy),
    ...cityTreeCells(),
  };
  final spots = <CityLampSpot>[];
  for (final entry in cityRoadCells.entries) {
    for (final index in cityLampTileIndices) {
      final tile = entry.value[index];
      for (final side in _sides) {
        final open = (gx: tile.gx + side.dx, gy: tile.gy + side.dy);
        if (!_isOpen(open, closed)) continue;
        spots.add((
          roadId: entry.key,
          tileIndex: index,
          cell: tile,
          open: open,
          gx: (tile.gx + open.gx + 1) / 2,
          gy: (tile.gy + open.gy + 1) / 2,
        ));
        break;
      }
    }
  }
  // Back to front, so a painter that draws the list in order stacks the lamps correctly.
  spots.sort((a, b) => (a.gx + a.gy).compareTo(b.gx + b.gy));
  return List.unmodifiable(spots);
}

/// Every lamp of the map, back to front: the same list on every call. A road tile with no open side has none.
List<CityLampSpot> cityLampSpots() => _spots;

double _fract(double x) => x - x.floorToDouble();

double _smooth(double u) => u * u * (3 - 2 * u);

/// The glow of a lit lamp at clock time [t] that turned lit at [litSince], or null for a lamp that was lit when the
/// map appeared (no flare). It climbs to [cityLampPeakTiles] in 0.1 s, falls to [cityLampSteadyTiles] by
/// [cityLampFlareSeconds], then flickers by 5 percent on a period seeded by [seed]. A pure function.
CityLampGlow cityLampGlow({required double t, required double? litSince, required int seed}) {
  final age = litSince == null ? double.infinity : math.max(t - litSince, 0.0);
  final period = _flickerBaseSeconds + _flickerSpreadSeconds * _fract((seed + 1) * _golden);
  final sway = math.sin(2 * math.pi * t / period);
  double diameter;
  if (age < _attackSeconds) {
    diameter = cityLampPeakTiles * (age / _attackSeconds);
  } else if (age < cityLampFlareSeconds) {
    final u = (age - _attackSeconds) / (cityLampFlareSeconds - _attackSeconds);
    final fall = cityLampPeakTiles + (cityLampSteadyTiles - cityLampPeakTiles) * _smooth(u);
    diameter = fall * (1 + _flickerShare * sway * u);
  } else {
    diameter = cityLampSteadyTiles * (1 + _flickerShare * sway);
  }
  final lift = (diameter - cityLampSteadyTiles) / (cityLampPeakTiles - cityLampSteadyTiles);
  final alpha = (_steadyAlpha + (_peakAlpha - _steadyAlpha) * lift).clamp(0.0, _peakAlpha);
  return (diameterTiles: diameter, alpha: alpha);
}

/// Every lamp at clock time [t] on [layout]: lit when its road's built count in [built] is above its tile, with the
/// flare started at its entry in [litSince] (by [cityLampKey]) if it has one. With [lampLit], that level (0 to 1) of each
/// lamp replaces the built-count rule: above 0 is lit, and a fraction scales the glow's opacity down. A pure function.
List<CityLampShape> cityLampFrame(
  double t,
  CityLayout layout,
  Map<String, int> built,
  Map<String, double> litSince, {
  CityLampLit? lampLit,
  Map<int, CityRoadTheme?>? themes,
}) {
  final stage = layout.stage;
  return [
    for (final spot in _spots)
      () {
        final level = lampLit == null
            ? ((built[spot.roadId] ?? 0) > spot.tileIndex ? 1.0 : 0.0)
            : lampLit(spot.roadId, spot.tileIndex).clamp(0.0, 1.0);
        final lit = level > 0;
        final glow = lit
            ? cityLampGlow(
                t: t,
                litSince: litSince[cityLampKey(spot.roadId, spot.tileIndex)],
                seed: citySeatOf(spot.roadId) * 3 + spot.tileIndex ~/ 2,
              )
            : null;
        final theme = themes?[citySeatOf(spot.roadId)];
        return (
          theme: theme,
          light: themes == null ? null : (theme?.lampHex ?? cityWarmWhiteLamp),
          roadId: spot.roadId,
          tileIndex: spot.tileIndex,
          base: stage.project(spot.gx, spot.gy),
          head: stage.project(spot.gx, spot.gy, _poleHeightTiles),
          lit: lit,
          glowRadius: glow == null ? 0.0 : glow.diameterTiles * layout.tileSize / 2,
          glowAlpha: (glow?.alpha ?? 0.0) * level,
        );
      }(),
  ];
}

/// Whether [lamp] is, by day, its player's sun blocker: lit, on a seated road.
bool cityLampIsBlocker(CityLampShape lamp) => lamp.lit && lamp.theme != null;

/// Draws one lit lamp of a seated road as its sun blocker: a plain violet shadow, the pole, then the blocker.
void paintCityBlockerLamp(Canvas canvas, CityLayout layout, CityLampShape lamp) {
  final theme = lamp.theme!;
  final tile = layout.tileSize;
  final pole = Paint()
    ..color = theme.dark
    ..strokeWidth = _poleWidthTiles * tile
    ..strokeCap = StrokeCap.round;
  final radius = cityBlockerRadiusTiles * tile;
  final parts = citySunBlockerParts(theme.blocker, lamp.head, radius);
  paintCityShadow(canvas, layout.stage, citySunBlockerShadow(parts.main, lamp.head, lamp.base, radius));
  canvas.drawLine(lamp.base, lamp.head, pole);
  paintCitySunBlocker(canvas, theme.blocker, lamp.head, radius, theme);
}

/// The box that holds the shadows, poles and blockers of [lamps] (blocker lamps only), with a 2 px margin; null for none.
Rect? cityBlockerBounds(CityLayout layout, Iterable<CityLampShape> lamps) {
  final tile = layout.tileSize;
  final radius = cityBlockerRadiusTiles * tile;
  Rect? box;
  // An empty path (a blocker with no dark or accent part) has bounds at the origin: it adds nothing.
  void add(Rect r) {
    if (r == Rect.zero) return;
    box = box == null ? r : box!.expandToInclude(r);
  }

  for (final lamp in lamps) {
    if (!cityLampIsBlocker(lamp)) continue;
    final parts = citySunBlockerParts(lamp.theme!.blocker, lamp.head, radius);
    // The cream rim is half of 0.36 radii outside the body's edge.
    final rim = radius * 0.18;
    add(parts.main.getBounds().inflate(rim));
    add(parts.dark.getBounds());
    add(parts.accent.getBounds());
    add(citySunBlockerShadow(parts.main, lamp.head, lamp.base, radius).getBounds());
    add(Rect.fromPoints(lamp.base, lamp.head).inflate(_poleWidthTiles * tile));
  }
  return box?.inflate(2);
}

/// Draws [lamps] on [canvas] in order: for each, its head glow if lit, the pole, the head, and a head centre that
/// is the lamp light when lit and dim when dark. Four shapes at most per lamp. The ground pools are not drawn here:
/// they come from the baked glow field. A lamp of a seated road has the theme's dark pole, cream head and lamp hex;
/// an unseated road keeps the ink pole and paper head with warm white light; a lamp with no light colour is gold.
/// By [daylight] a lit lamp of a seated road is its sun blocker (with a violet shadow) instead, and no lamp has a
/// head glow.
///
/// By day, a lamp whose [cityLampKey] is in [bakedLamps] is skipped: it is already in the baked blocker image.
void paintCityLamps(
  Canvas canvas,
  CityLayout layout,
  List<CityLampShape> lamps, {
  bool daylight = false,
  Set<String>? bakedLamps,
}) {
  final tile = layout.tileSize;
  final dim = cityMix(CityPalette.ink, CityPalette.paper, 0.35);
  for (final lamp in lamps) {
    final theme = lamp.theme;
    if (daylight && cityLampIsBlocker(lamp)) {
      if (bakedLamps != null && bakedLamps.contains(cityLampKey(lamp.roadId, lamp.tileIndex))) continue;
      paintCityBlockerLamp(canvas, layout, lamp);
      continue;
    }
    final pole = Paint()
      ..color = theme?.dark ?? CityPalette.ink
      ..strokeWidth = _poleWidthTiles * tile
      ..strokeCap = StrokeCap.round;
    final head = Paint()..color = theme?.cream ?? CityPalette.paper;
    if (!daylight && lamp.lit && lamp.glowRadius > 0) {
      final Color gold = lamp.light ?? CityPalette.gold;
      canvas.drawCircle(
        lamp.head,
        lamp.glowRadius,
        Paint()
          ..shader = Gradient.radial(lamp.head, lamp.glowRadius, [
            gold.withValues(alpha: lamp.glowAlpha),
            gold.withValues(alpha: 0),
          ]),
      );
    }
    canvas.drawLine(lamp.base, lamp.head, pole);
    canvas.drawCircle(lamp.head, _headRadiusTiles * tile, head);
    canvas.drawCircle(
      lamp.head,
      _centreRadiusTiles * tile,
      Paint()..color = lamp.lit ? (lamp.light ?? CityPalette.gold) : dim,
    );
  }
}
