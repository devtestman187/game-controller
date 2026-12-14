/// The night ground light of the City Rush map: the City adapter over the shared toy_look glow field.
///
/// The pool maths lives in toy_look ([ToyGlowLamp], [buildToyGlowField], [ToyGlowFieldImage]). This file keeps the
/// City names: a [GlowLamp] sits on a road seat and tile index, and the grid is 13 tiles wide.
library;

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:toy_look/toy_look.dart';

import 'city_grid.dart';

/// One lit lamp: its foot in tile units (a tile's centre is at +0.5), the pool hue, the seat that owns the road and
/// the lamp's tile index on that road.
class GlowLamp {
  const GlowLamp({required this.gx, required this.gy, required this.hue, required this.seat, required this.tileIndex});

  final double gx;
  final double gy;
  final ui.Color hue;
  final int seat;
  final int tileIndex;

  /// The same lamp in the shared field: the seat ranks first, then the tile index. The hue is kept to 232 a channel
  /// ([toyLightClamp]), so the byte rounding of a pool over a pixel at 235 never carries it past 235.
  ToyGlowLamp get _lamp => ToyGlowLamp(gx: gx, gy: gy, hue: toyLightClamp(hue), rankMajor: seat, rankMinor: tileIndex);
}

/// Whether the tile at ([tx], [ty]) is pale (cream or plaza), so its pool alpha is lowered.
typedef GlowPaleTile = ToyGlowPaleTile;

/// Decodes RGBA bytes of size [w] by [h] into an image.
typedef GlowDecode = ToyGlowDecode;

/// Lamps closer than this (centre distance in tiles) to a higher-ranked lit lamp get a thin pool.
const glowThinDistanceTiles = toyGlowThinDistanceTiles;

/// Pool scale of a thinned lamp.
const glowThinScale = toyGlowThinScale;

/// Default alpha factor on pale tiles.
const glowPaleAlpha = toyGlowPaleAlpha;

/// The tiles whose ground is pale (the roads and the plaza), so a pool on them is thinner.
final Set<CityCell> cityPaleCells = {
  for (final road in cityRoadCells.values) ...road,
  for (var gx = 0; gx < cityGridSide; gx++)
    for (var gy = 0; gy < cityGridSide; gy++)
      if (isCityPlazaCell((gx: gx, gy: gy))) (gx: gx, gy: gy),
};

/// The City night light budget (docs/design/lighting.md, section 2 item 4): a pool lifts the ground by at most 0.13 (0.08
/// on pale ground), and no colour byte passes 235.
const cityGlowCaps = ToyGlowCaps(maxLift: 0.13, paleMaxLift: 0.08);

/// The walkers' lantern halo: this much of the walker's glow (0 to 1) is its alpha.
const cityLanternHaloAlpha = 0.07;

/// A test switch for the light budget test (T5): true pins every light at its peak (walker lantern glow 1.0, every
/// sparkle bright, a lamp at the top of its flare), so one still frame holds the worst lift. Never set in the app.
bool cityLightsAtPeak = false;

/// A walker's lantern glow, or 1.0 while [cityLightsAtPeak] is set.
double cityPeakGlow(double glow) => cityLightsAtPeak ? 1.0 : glow;

/// The canonical key of a lit set: the same for any input order.
String glowLitKey(List<GlowLamp> lit) => toyGlowLitKey([for (final l in lit) l._lamp]);

/// Builds the City glow field as `gridSize * texelsPerTile` square premultiplied RGBA bytes, row by row. See
/// [buildToyGlowField] for the pool rules.
Uint8List buildGlowField({
  required List<GlowLamp> lit,
  required GlowPaleTile isPale,
  int gridSize = 13,
  int texelsPerTile = 4,
  double radiusTiles = 1.2,
  double strength = 0.9,
  double paleAlpha = glowPaleAlpha,
  ToyGlowCaps? caps,
}) => buildToyGlowField(
  lit: [for (final l in lit) l._lamp],
  isPale: isPale,
  gridSize: gridSize,
  texelsPerTile: texelsPerTile,
  radiusTiles: radiusTiles,
  strength: strength,
  paleAlpha: paleAlpha,
  caps: caps,
);

/// Owns the current City glow field image. A thin wrapper over [ToyGlowFieldImage] that takes [GlowLamp]s.
class GlowFieldImage {
  GlowFieldImage({GlowDecode? decode, int gridSize = 13, int texelsPerTile = 4})
    : _field = ToyGlowFieldImage(gridSize: gridSize, texelsPerTile: texelsPerTile, decode: decode, caps: cityGlowCaps);

  final ToyGlowFieldImage _field;

  int get gridSize => _field.gridSize;
  int get texelsPerTile => _field.texelsPerTile;

  /// The newest finished image, or null before the first decode ends.
  ui.Image? get image => _field.image;

  /// How many updates changed the lit set (and so rebuilt).
  int get rebuildCount => _field.rebuildCount;

  /// Called after a newer image is installed.
  ui.VoidCallback? get onChanged => _field.onChanged;
  set onChanged(ui.VoidCallback? callback) => _field.onChanged = callback;

  /// Rebuilds only when the lit set changes.
  Future<void> update(List<GlowLamp> lit, GlowPaleTile isPale) => _field.update([for (final l in lit) l._lamp], isPale);

  void dispose() => _field.dispose();
}
