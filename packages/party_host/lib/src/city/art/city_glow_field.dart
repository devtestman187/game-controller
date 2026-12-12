/// The night ground light of the City Rush map: one small RGBA image of lamp pools in grid space.
///
/// [buildGlowField] is a pure function of the lit lamps and the pale-tile mask. Each texel takes the strongest pool
/// (a true max, never a sum), so a stronger hue wins and never goes pale. Lamps are thinned by rank so a crowd of
/// lamps does not wash out the ground. [GlowFieldImage] owns the async rebuild and drops stale decodes.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// One lit lamp: its foot in tile units (a tile's centre is at +0.5), the pool hue, the seat that owns the road and
/// the lamp's tile index on that road.
class GlowLamp {
  const GlowLamp({required this.gx, required this.gy, required this.hue, required this.seat, required this.tileIndex});

  final double gx;
  final double gy;
  final ui.Color hue;
  final int seat;
  final int tileIndex;

  /// The same lamp always gives the same key; used to compare lit sets.
  String get _key => '$seat:$tileIndex:$gx:$gy:${hue.toARGB32()}';
}

/// Whether the tile at ([tx], [ty]) is pale (cream or plaza), so its pool alpha is lowered.
typedef GlowPaleTile = bool Function(int tx, int ty);

/// Lamps closer than this (centre distance in tiles) to a higher-ranked lit lamp get a thin pool.
const glowThinDistanceTiles = 1.5;

/// Pool scale of a thinned lamp.
const glowThinScale = 0.3;

/// Default alpha factor on pale tiles.
const glowPaleAlpha = 0.6;

int _rank(GlowLamp a, GlowLamp b) {
  var c = a.seat.compareTo(b.seat);
  if (c != 0) return c;
  c = a.tileIndex.compareTo(b.tileIndex);
  if (c != 0) return c;
  c = a.gx.compareTo(b.gx);
  if (c != 0) return c;
  c = a.gy.compareTo(b.gy);
  if (c != 0) return c;
  return a.hue.toARGB32().compareTo(b.hue.toARGB32());
}

/// The canonical key of a lit set: the same for any input order.
String glowLitKey(List<GlowLamp> lit) {
  final sorted = [...lit]..sort(_rank);
  return sorted.map((l) => l._key).join('|');
}

/// Builds the glow field as `gridSize * texelsPerTile` square RGBA bytes, row by row.
///
/// The format is PREMULTIPLIED alpha (colour channels are the hue times alpha), which is what
/// `decodeImageFromPixels` with `PixelFormat.rgba8888` expects and what a `screen` blend wants. Texel (ix, iy)
/// samples the grid point ((ix + 0.5) / texelsPerTile, (iy + 0.5) / texelsPerTile).
///
/// Per lamp the pool is a smoothstep falloff from the centre to [radiusTiles], times [strength], times 0.3 when the
/// lamp is thinned (within [glowThinDistanceTiles] of a higher-ranked lit lamp, ranked by seat then tile index).
/// A texel takes the strongest pool's hue and alpha, then alpha times [paleAlpha] when [isPale] says the tile under
/// it is pale. The result does not depend on the order of [lit].
Uint8List buildGlowField({
  required List<GlowLamp> lit,
  required GlowPaleTile isPale,
  int gridSize = 13,
  int texelsPerTile = 4,
  double radiusTiles = 1.2,
  double strength = 0.9,
  double paleAlpha = glowPaleAlpha,
}) {
  final size = gridSize * texelsPerTile;
  final out = Uint8List(size * size * 4);
  if (lit.isEmpty) return out;
  final lamps = [...lit]..sort(_rank);
  final scales = List<double>.filled(lamps.length, 1.0);
  for (var i = 1; i < lamps.length; i++) {
    for (var j = 0; j < i; j++) {
      final dx = lamps[i].gx - lamps[j].gx;
      final dy = lamps[i].gy - lamps[j].gy;
      if (math.sqrt(dx * dx + dy * dy) <= glowThinDistanceTiles) {
        scales[i] = glowThinScale;
        break;
      }
    }
  }
  final r2 = radiusTiles * radiusTiles;
  for (var iy = 0; iy < size; iy++) {
    final gy = (iy + 0.5) / texelsPerTile;
    for (var ix = 0; ix < size; ix++) {
      final gx = (ix + 0.5) / texelsPerTile;
      var best = 0.0;
      var bestLamp = -1;
      for (var k = 0; k < lamps.length; k++) {
        final dx = gx - lamps[k].gx;
        final dy = gy - lamps[k].gy;
        final d2 = dx * dx + dy * dy;
        if (d2 >= r2) continue;
        final s = 1 - math.sqrt(d2) / radiusTiles;
        final value = s * s * (3 - 2 * s) * strength * scales[k];
        if (value > best) {
          best = value;
          bestLamp = k;
        }
      }
      if (bestLamp < 0) continue;
      var alpha = best;
      final tx = gx.floor().clamp(0, gridSize - 1);
      final ty = gy.floor().clamp(0, gridSize - 1);
      if (isPale(tx, ty)) alpha *= paleAlpha;
      alpha = alpha.clamp(0.0, 1.0);
      final hue = lamps[bestLamp].hue;
      final o = (iy * size + ix) * 4;
      out[o] = (hue.r * 255 * alpha).round();
      out[o + 1] = (hue.g * 255 * alpha).round();
      out[o + 2] = (hue.b * 255 * alpha).round();
      out[o + 3] = (alpha * 255).round();
    }
  }
  return out;
}

/// Decodes RGBA bytes of size [w] by [h] into an image.
typedef GlowDecode = Future<ui.Image> Function(Uint8List bytes, int w, int h);

Future<ui.Image> _defaultDecode(Uint8List bytes, int w, int h) {
  final done = Completer<ui.Image>();
  ui.decodeImageFromPixels(bytes, w, h, ui.PixelFormat.rgba8888, done.complete);
  return done.future;
}

/// Owns the current glow field image. [update] rebuilds only when the lit set changes; a slower, older decode never
/// replaces a newer one (it is disposed and dropped).
class GlowFieldImage {
  GlowFieldImage({GlowDecode? decode, this.gridSize = 13, this.texelsPerTile = 4}) : _decode = decode ?? _defaultDecode;

  final GlowDecode _decode;
  final int gridSize;
  final int texelsPerTile;

  /// The newest finished image, or null before the first decode ends.
  ui.Image? image;

  /// How many updates changed the lit set (and so rebuilt).
  int rebuildCount = 0;

  /// Called after a newer image is installed.
  ui.VoidCallback? onChanged;

  String? _key;
  int _generation = 0;
  bool _disposed = false;

  Future<void> update(List<GlowLamp> lit, GlowPaleTile isPale) async {
    final key = glowLitKey(lit);
    if (key == _key) return;
    _key = key;
    rebuildCount++;
    final generation = ++_generation;
    final size = gridSize * texelsPerTile;
    final bytes = buildGlowField(lit: lit, isPale: isPale, gridSize: gridSize, texelsPerTile: texelsPerTile);
    final decoded = await _decode(bytes, size, size);
    if (_disposed || generation != _generation) {
      decoded.dispose();
      return;
    }
    final old = image;
    image = decoded;
    old?.dispose();
    onChanged?.call();
  }

  void dispose() {
    _disposed = true;
    image?.dispose();
    image = null;
  }
}
