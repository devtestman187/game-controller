/// The generic night ground light: one small RGBA image of lamp pools in grid space.
///
/// [buildToyGlowField] is a pure function of the lit lamps and the pale-tile mask. Each texel takes the strongest pool
/// (a true max, never a sum), so a stronger hue wins and never goes pale. Lamps are thinned by rank so a crowd of
/// lamps does not wash out the ground. [ToyGlowFieldImage] owns the async rebuild and drops stale decodes. The grid
/// size and the meaning of a lamp's rank belong to the board that uses the field.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'toy_board_time.dart';

/// One lit lamp: its foot in tile units (a tile's centre is at +0.5), the pool hue, and its rank. A lower
/// [rankMajor] wins, then a lower [rankMinor]; the lamp that ranks higher keeps its full pool when another lamp is
/// close to it.
class ToyGlowLamp {
  const ToyGlowLamp({
    required this.gx,
    required this.gy,
    required this.hue,
    required this.rankMajor,
    required this.rankMinor,
  });

  final double gx;
  final double gy;
  final ui.Color hue;
  final int rankMajor;
  final int rankMinor;

  /// The same lamp always gives the same key; used to compare lit sets.
  String get _key => '$rankMajor:$rankMinor:$gx:$gy:${hue.toARGB32()}';
}

/// Whether the tile at ([tx], [ty]) is pale (cream or plaza), so its pool alpha is lowered.
typedef ToyGlowPaleTile = bool Function(int tx, int ty);

/// Lamps closer than this (centre distance in tiles) to a higher-ranked lit lamp get a thin pool.
const toyGlowThinDistanceTiles = 1.5;

/// Pool scale of a thinned lamp.
const toyGlowThinScale = 0.3;

/// Default alpha factor on pale tiles.
const toyGlowPaleAlpha = 0.6;

int _rank(ToyGlowLamp a, ToyGlowLamp b) {
  var c = a.rankMajor.compareTo(b.rankMajor);
  if (c != 0) return c;
  c = a.rankMinor.compareTo(b.rankMinor);
  if (c != 0) return c;
  c = a.gx.compareTo(b.gx);
  if (c != 0) return c;
  c = a.gy.compareTo(b.gy);
  if (c != 0) return c;
  return a.hue.toARGB32().compareTo(b.hue.toARGB32());
}

/// The canonical key of a lit set: the same for any input order.
String toyGlowLitKey(List<ToyGlowLamp> lit) {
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
/// lamp is thinned (within [toyGlowThinDistanceTiles] of a higher-ranked lit lamp). A texel takes the strongest
/// pool's hue and alpha, then alpha times [paleAlpha] when [isPale] says the tile under it is pale. The result does
/// not depend on the order of [lit].
Uint8List buildToyGlowField({
  required List<ToyGlowLamp> lit,
  required ToyGlowPaleTile isPale,
  required int gridSize,
  int texelsPerTile = 4,
  double radiusTiles = 1.2,
  double strength = 0.9,
  double paleAlpha = toyGlowPaleAlpha,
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
      if (math.sqrt(dx * dx + dy * dy) <= toyGlowThinDistanceTiles) {
        scales[i] = toyGlowThinScale;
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
typedef ToyGlowDecode = Future<ui.Image> Function(Uint8List bytes, int w, int h);

Future<ui.Image> _defaultDecode(Uint8List bytes, int w, int h) {
  final done = Completer<ui.Image>();
  ui.decodeImageFromPixels(bytes, w, h, ui.PixelFormat.rgba8888, done.complete);
  return done.future;
}

/// Owns the current glow field image. [update] rebuilds only when the lit set changes; a slower, older decode never
/// replaces a newer one (it is disposed and dropped).
class ToyGlowFieldImage {
  ToyGlowFieldImage({required this.gridSize, this.texelsPerTile = 4, ToyGlowDecode? decode})
    : _decode = decode ?? _defaultDecode;

  final ToyGlowDecode _decode;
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

  /// Rebuilds when the lit set or [time] changes. With [time] omitted the key is the bare lit key (as before); a timed
  /// key is never equal to it, so the first untimed call after a timed one rebuilds once.
  Future<void> update(List<ToyGlowLamp> lit, ToyGlowPaleTile isPale, {ToyTime? time}) async {
    final litKey = toyGlowLitKey(lit);
    final key = time == null ? litKey : '${time.name}|$litKey';
    if (key == _key) return;
    _key = key;
    rebuildCount++;
    final generation = ++_generation;
    final size = gridSize * texelsPerTile;
    final bytes = buildToyGlowField(lit: lit, isPale: isPale, gridSize: gridSize, texelsPerTile: texelsPerTile);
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
