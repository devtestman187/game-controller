import 'package:flutter/widgets.dart';

/// A bolt's width, in shares of its height-giving box (the status panel's height share).
const statusBoltWidthShare = 0.5;

/// Draws a lightning bolt (a path, not a font glyph) filling its box in one [color].
class StatusBoltPainter extends CustomPainter {
  StatusBoltPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.62, 0)
      ..lineTo(w * 0.05, h * 0.58)
      ..lineTo(w * 0.45, h * 0.58)
      ..lineTo(w * 0.30, h)
      ..lineTo(w * 0.95, h * 0.38)
      ..lineTo(w * 0.55, h * 0.38)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(StatusBoltPainter old) => old.color != color;
}
