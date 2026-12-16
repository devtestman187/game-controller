import 'dart:ui';

/// The clay ink: the dark violet outline color and the helper that draws it behind the fills.
abstract final class ClayInk {
  /// The ink of every clay outline, face and shadow edge.
  static const color = Color(0xFF1E1646);

  /// The warm cream the day highlights lean toward.
  static const warm = Color(0xFFFFF3DC);

  /// Cold white-blue the night highlights lean toward.
  static const moon = Color(0xFFDDE6FF);

  /// The deepest night shade.
  static const deepNight = Color(0xFF0B0820);

  /// Draws the ink outline of [silhouettes]: each is stroked [width] wide centered on its edge, so the fills that
  /// are drawn afterward cover the inner half and a [width] / 2 rim stays. No union of paths is built.
  static void outline(Canvas canvas, Iterable<Path> silhouettes, {required double width}) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    for (final s in silhouettes) {
      canvas.drawPath(s, paint);
    }
  }
}
