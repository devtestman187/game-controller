/// The sun blockers of the city map (map redesign 4d2): by day each lit lamp on a built tile shows its player's blocker
/// in place of a lit head. The blocker is the theme's main colour with a cream rim; its shape follows the road pattern
/// (see [SunBlocker]). Eight shapes: parasol (a dome), awning (a scalloped flap), sail (a bellied triangle on a mast),
/// pagoda (two curved roofs), flower umbrella (six petals), sun hat (brim and crown), kite (a diamond with a tail) and
/// tent (a tall triangle with a door). Each fits inside a box about [r] on every side of the centre and covers the
/// centre, where the lamp head was.
library;

import 'dart:math' as math;
import 'dart:typed_data' show Float64List;
import 'dart:ui' show Canvas, Offset, Paint, PaintingStyle, Path, Radius, Rect, StrokeJoin;

import 'city_road_theme.dart';

/// One blocker's parts: the main body, dark detail and accent detail, all in screen coordinates.
typedef CitySunBlockerParts = ({Path main, Path dark, Path accent});

/// The rim is this share of the radius wide, centred on the body's edge.
const _rimShare = 0.36;

/// The parts of [blocker] drawn about [c] with radius [r].
CitySunBlockerParts citySunBlockerParts(SunBlocker blocker, Offset c, double r) {
  final main = Path();
  final dark = Path();
  final accent = Path();
  Offset p(double x, double y) => Offset(c.dx + x * r, c.dy + y * r);
  Rect box(double l, double t, double w, double h) => Rect.fromLTWH(c.dx + l * r, c.dy + t * r, w * r, h * r);

  switch (blocker) {
    case SunBlocker.parasol:
      main
        ..moveTo(p(-1, 0.25).dx, p(-1, 0.25).dy)
        ..arcTo(box(-1, -0.85, 2, 2.2), math.pi, math.pi, false)
        ..close();
      dark.addRect(box(-0.05, 0.25, 0.1, 0.7));
    case SunBlocker.awning:
      main.moveTo(p(-0.9, -0.7).dx, p(-0.9, -0.7).dy);
      main
        ..lineTo(p(0.9, -0.7).dx, p(0.9, -0.7).dy)
        ..lineTo(p(1.1, 0.3).dx, p(1.1, 0.3).dy);
      for (var i = 1; i <= 3; i++) {
        final to = p(1.1 - 2.2 * i / 3, 0.3);
        main.arcToPoint(to, radius: Radius.circular(0.37 * r));
      }
      main.close();
      dark
        ..addRect(box(-0.34, -0.7, 0.08, 1.0))
        ..addRect(box(0.26, -0.7, 0.08, 1.0));
    case SunBlocker.sail:
      main
        ..moveTo(p(-0.3, -1.1).dx, p(-0.3, -1.1).dy)
        ..quadraticBezierTo(p(1.2, -0.2).dx, p(1.2, -0.2).dy, p(0.9, 0.6).dx, p(0.9, 0.6).dy)
        ..lineTo(p(-0.3, 0.6).dx, p(-0.3, 0.6).dy)
        ..close();
      dark
        ..addRect(box(-0.4, -1.1, 0.1, 1.9))
        ..addPolygon([p(-0.9, 0.8), p(0.9, 0.8), p(0.6, 1.05), p(-0.6, 1.05)], true);
    case SunBlocker.pagoda:
      main
        ..moveTo(p(-0.7, -0.5).dx, p(-0.7, -0.5).dy)
        ..quadraticBezierTo(p(-0.2, -0.55).dx, p(-0.2, -0.55).dy, p(0, -1.2).dx, p(0, -1.2).dy)
        ..quadraticBezierTo(p(0.2, -0.55).dx, p(0.2, -0.55).dy, p(0.7, -0.5).dx, p(0.7, -0.5).dy)
        ..close()
        ..moveTo(p(-1.1, 0.45).dx, p(-1.1, 0.45).dy)
        ..quadraticBezierTo(p(-0.5, 0.4).dx, p(-0.5, 0.4).dy, p(-0.45, -0.2).dx, p(-0.45, -0.2).dy)
        ..lineTo(p(0.45, -0.2).dx, p(0.45, -0.2).dy)
        ..quadraticBezierTo(p(0.5, 0.4).dx, p(0.5, 0.4).dy, p(1.1, 0.45).dx, p(1.1, 0.45).dy)
        ..close();
      dark.addRect(box(-0.15, 0.05, 0.3, 0.4));
    case SunBlocker.flowerUmbrella:
      for (var k = 0; k < 6; k++) {
        final a = 2 * math.pi * k / 6;
        main.addOval(Rect.fromCircle(center: p(0.6 * math.cos(a), 0.6 * math.sin(a)), radius: 0.42 * r));
      }
      accent.addOval(Rect.fromCircle(center: c, radius: 0.22 * r));
    case SunBlocker.sunHat:
      main
        ..addOval(box(-1.15, -0.15, 2.3, 0.7))
        ..moveTo(p(-0.55, 0.2).dx, p(-0.55, 0.2).dy)
        ..arcTo(box(-0.55, -0.9, 1.1, 1.6), math.pi, math.pi, false)
        ..close();
      dark.addRect(box(-0.55, -0.15, 1.1, 0.22));
    case SunBlocker.kite:
      main.addPolygon([p(0, -1.1), p(0.65, -0.2), p(0, 0.7), p(-0.65, -0.2)], true);
      dark
        ..addRect(box(-0.04, -1.1, 0.08, 1.8))
        ..addRect(box(-0.65, -0.24, 1.3, 0.08))
        ..addOval(Rect.fromCircle(center: p(0.15, 0.95), radius: 0.12 * r))
        ..addOval(Rect.fromCircle(center: p(-0.15, 1.2), radius: 0.12 * r));
    case SunBlocker.tent:
      main.addPolygon([p(0, -1.1), p(1.1, 0.6), p(-1.1, 0.6)], true);
      dark.addPolygon([p(0, 0.1), p(0.3, 0.6), p(-0.3, 0.6)], true);
  }
  return (main: main, dark: dark, accent: accent);
}

/// How flat the ground shadow of a blocker is, and how far it falls right of the lamp's foot, in blocker radii.
const _shadowSquash = 0.4;
const _shadowShiftRadii = 0.9;

/// The ground shadow of a blocker: its body squashed flat and set at the lamp's [foot], pushed right (the sun is up and
/// to the left). One plain path, to be filled in the shadow colour, never blurred.
Path citySunBlockerShadow(Path body, Offset head, Offset foot, double radius) {
  final tx = foot.dx + _shadowShiftRadii * radius - head.dx;
  final ty = foot.dy - _shadowSquash * head.dy;
  final m = Float64List(16)
    ..[0] = 1
    ..[5] = _shadowSquash
    ..[10] = 1
    ..[12] = tx
    ..[13] = ty
    ..[15] = 1;
  return body.transform(m);
}

/// Draws [blocker] about [centre] with radius [radius] in [theme]'s colours: the main colour, a cream rim along the
/// edge, then the dark and accent details.
void paintCitySunBlocker(Canvas canvas, SunBlocker blocker, Offset centre, double radius, CityRoadTheme theme) {
  final parts = citySunBlockerParts(blocker, centre, radius);
  // The rim goes first and the body over it, so only the outer half of the stroke shows as a cream edge.
  canvas
    ..drawPath(
      parts.main,
      Paint()
        ..color = theme.cream
        ..style = PaintingStyle.stroke
        ..strokeWidth = _rimShare * radius
        ..strokeJoin = StrokeJoin.round,
    )
    ..drawPath(parts.main, Paint()..color = theme.main)
    ..drawPath(parts.dark, Paint()..color = theme.dark)
    ..drawPath(parts.accent, Paint()..color = theme.accent);
}
