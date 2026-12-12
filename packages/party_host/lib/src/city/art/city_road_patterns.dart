import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart' show Matrix4;

import 'city_road_theme.dart';

/// The eight road pattern tiles, built once per (pattern, colors, size) and shared.
///
/// Each tile is a square, seamlessly repeating image drawn with the theme's main, dark, accent and cream colors.
/// Motifs are big (at least a quarter of the tile wide, three repeats or fewer per tile) so they stay readable
/// at map zoom. The darker road edge is drawn elsewhere. Tiles are meant to be painted with [shaderFor] into
/// every built tile diamond.
class CityRoadPatterns {
  final Map<_Key, ui.Image> _images = {};
  int _built = 0;

  /// How many images were built (not served from the cache) since the last [clear].
  int get builtCount => _built;

  /// The tile image of [pattern] in the colors of [theme], [tileSize] rounded to whole px, square.
  /// A repeat call with the same key returns the same instance.
  ui.Image tile(RoadPattern pattern, CityRoadTheme theme, double tileSize) {
    final size = math.max(1, tileSize.round());
    final key = _Key(pattern, theme.main, theme.dark, theme.accent, theme.cream, size);
    return _images.putIfAbsent(key, () {
      _built++;
      return _build(pattern, theme, size);
    });
  }

  /// A repeating shader of the cached tile. [transform] (4x4, column-major) places it, for example onto a diamond.
  ui.ImageShader shaderFor(RoadPattern pattern, CityRoadTheme theme, double tileSize, [Matrix4? transform]) {
    final image = tile(pattern, theme, tileSize);
    return ui.ImageShader(image, ui.TileMode.repeated, ui.TileMode.repeated, (transform ?? Matrix4.identity()).storage);
  }

  /// Disposes every cached image and resets [builtCount].
  void clear() {
    for (final image in _images.values) {
      image.dispose();
    }
    _images.clear();
    _built = 0;
  }
}

class _Key {
  const _Key(this.pattern, this.main, this.dark, this.accent, this.cream, this.size);
  final RoadPattern pattern;
  final ui.Color main, dark, accent, cream;
  final int size;

  @override
  bool operator ==(Object other) =>
      other is _Key &&
      other.pattern == pattern &&
      other.main == main &&
      other.dark == dark &&
      other.accent == accent &&
      other.cream == cream &&
      other.size == size;

  @override
  int get hashCode => Object.hash(pattern, main, dark, accent, cream, size);
}

ui.Image _build(RoadPattern pattern, CityRoadTheme theme, int size) {
  final s = size.toDouble();
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder, ui.Rect.fromLTWH(0, 0, s, s));
  canvas.drawRect(ui.Rect.fromLTWH(0, 0, s, s), ui.Paint()..color = theme.main);
  final dark = ui.Paint()..color = theme.dark;
  final accent = ui.Paint()..color = theme.accent;
  final cream = ui.Paint()..color = theme.cream;
  switch (pattern) {
    case RoadPattern.chevrons:
      // Two thick V bands (period s/2), each with a cream stripe below.
      for (var k = -1; k < 3; k++) {
        final y = k * s / 2;
        canvas.drawPath(_vBand(s, y, s / 6, s / 6), dark);
        canvas.drawPath(_vBand(s, y + s / 5, s / 12, s / 6), cream);
      }
    case RoadPattern.stripes:
      // Three wide diagonals of dark with a cream pinstripe each.
      for (var k = -1; k < 4; k++) {
        final c = k * s * 2 / 3;
        canvas.drawPath(_diagBand(s, c, s / 6), dark);
        canvas.drawPath(_diagBand(s, c + s / 3, s / 12), cream);
      }
    case RoadPattern.harlequin:
      // Four big diamonds in a square grid: dark on one diagonal, accent on the other, cream hearts-free centers.
      final r = s / 4;
      canvas.drawPath(_diamond(ui.Offset(s * 3 / 4, s / 4), r), dark);
      canvas.drawPath(_diamond(ui.Offset(s / 4, s * 3 / 4), r), dark);
      canvas.drawPath(_diamond(ui.Offset(s / 4, s / 4), r), accent);
      canvas.drawPath(_diamond(ui.Offset(s * 3 / 4, s * 3 / 4), r), accent);
    case RoadPattern.dots:
      // Staggered round dots: four per tile, two cream and two accent. The grid is shifted by (s/4, s/4) from the
      // harlequin diamond centers, so the dots sit in the harlequin gaps. Dots on the edges wrap over the tile seam.
      final r = s / 6;
      for (final c in [
        ui.Offset(s / 2, s / 2),
        const ui.Offset(0, 0),
        ui.Offset(s, 0),
        ui.Offset(0, s),
        ui.Offset(s, s),
      ]) {
        canvas.drawCircle(c, r, cream);
      }
      for (final c in [ui.Offset(s / 2, 0), ui.Offset(s / 2, s), ui.Offset(0, s / 2), ui.Offset(s, s / 2)]) {
        canvas.drawCircle(c, r, accent);
      }
    case RoadPattern.hearts:
      // One big cream heart in the middle with a dark one inside; accent heart halves at the corners.
      canvas.drawPath(_heart(ui.Offset(s / 2, s / 2), s * 0.62), cream);
      canvas.drawPath(_heart(ui.Offset(s / 2, s / 2), s * 0.3), dark);
      for (final c in [const ui.Offset(0, 0), ui.Offset(s, 0), ui.Offset(0, s), ui.Offset(s, s)]) {
        canvas.drawPath(_heart(c, s * 0.4), accent);
      }
    case RoadPattern.zigzags:
      // Two accent zigzag lines running across, four teeth each.
      final line = ui.Paint()
        ..color = theme.accent
        ..style = ui.PaintingStyle.stroke
        ..strokeWidth = s / 9
        ..strokeJoin = ui.StrokeJoin.miter;
      for (var k = 0; k < 2; k++) {
        final y = s * (0.25 + 0.5 * k);
        final path = ui.Path()..moveTo(-s / 8, y);
        for (var i = 0; i <= 5; i++) {
          path.lineTo(-s / 8 + i * s / 4, y + (i.isEven ? s / 10 : -s / 10));
        }
        canvas.drawPath(path, line);
      }
    case RoadPattern.stars:
      // Staggered big stars: a dark one on top, cream ones that wrap over the left and right edges below,
      // and an accent one in the bottom middle.
      canvas.drawPath(_star(ui.Offset(s / 2, s / 4), s * 0.27), dark);
      canvas.drawPath(_star(ui.Offset(0, s * 3 / 4), s * 0.27), cream);
      canvas.drawPath(_star(ui.Offset(s, s * 3 / 4), s * 0.27), cream);
      canvas.drawPath(_star(ui.Offset(s / 2, s * 3 / 4), s * 0.2), accent);
    case RoadPattern.checkerboard:
      // Big squares: two by two, dark and cream.
      canvas.drawRect(ui.Rect.fromLTWH(0, 0, s / 2, s / 2), dark);
      canvas.drawRect(ui.Rect.fromLTWH(s / 2, s / 2, s / 2, s / 2), dark);
      canvas.drawRect(ui.Rect.fromLTWH(s / 2, 0, s / 2, s / 2), cream);
      canvas.drawRect(ui.Rect.fromLTWH(0, s / 2, s / 2, s / 2), cream);
  }
  final picture = recorder.endRecording();
  final image = picture.toImageSync(size, size);
  picture.dispose();
  return image;
}

/// A V-shaped band across the tile: the tip points down at the middle, [thick] tall, [rise] deep.
ui.Path _vBand(double s, double y, double thick, double rise) => ui.Path()
  ..moveTo(0, y)
  ..lineTo(s / 2, y + rise)
  ..lineTo(s, y)
  ..lineTo(s, y + thick)
  ..lineTo(s / 2, y + rise + thick)
  ..lineTo(0, y + thick)
  ..close();

/// A diagonal band from the line x + y = [c] of width [w] in x + y, long enough to cross the tile.
ui.Path _diagBand(double s, double c, double w) => ui.Path()
  ..moveTo(c, 0)
  ..lineTo(c + w, 0)
  ..lineTo(c + w - s, s)
  ..lineTo(c - s, s)
  ..close();

ui.Path _diamond(ui.Offset c, double r) => ui.Path()
  ..moveTo(c.dx, c.dy - r)
  ..lineTo(c.dx + r, c.dy)
  ..lineTo(c.dx, c.dy + r)
  ..lineTo(c.dx - r, c.dy)
  ..close();

/// A heart [w] wide centered on [c], from two arcs and a point.
ui.Path _heart(ui.Offset c, double w) {
  final h = w * 0.9;
  final x = c.dx, y = c.dy;
  return ui.Path()
    ..moveTo(x, y + h / 2)
    ..cubicTo(x - w * 0.6, y + h * 0.1, x - w * 0.55, y - h * 0.5, x - w * 0.25, y - h * 0.5)
    ..cubicTo(x - w * 0.1, y - h * 0.5, x, y - h * 0.38, x, y - h * 0.25)
    ..cubicTo(x, y - h * 0.38, x + w * 0.1, y - h * 0.5, x + w * 0.25, y - h * 0.5)
    ..cubicTo(x + w * 0.55, y - h * 0.5, x + w * 0.6, y + h * 0.1, x, y + h / 2)
    ..close();
}

/// A five-point star of outer radius [r] centered on [c], point up.
ui.Path _star(ui.Offset c, double r) {
  final path = ui.Path();
  for (var i = 0; i < 10; i++) {
    final radius = i.isEven ? r : r * 0.42;
    final a = -math.pi / 2 + i * math.pi / 5;
    final p = ui.Offset(c.dx + radius * math.cos(a), c.dy + radius * math.sin(a));
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  return path..close();
}
