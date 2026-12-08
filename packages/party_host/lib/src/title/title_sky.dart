/// The day sky of the title scene (startseq T1): a few small clouds that cross slowly, each throwing a soft shadow on
/// the map, and faint bands of sunlight from the top-left corner. [titleClouds] and [titleRays] are pure functions of
/// time; [TitleSkyPainter] draws them.
library;

import 'dart:math' as math;
import 'dart:ui' show BlurStyle, Canvas, Color, Gradient, MaskFilter, Offset, Paint, Path, Rect, Size;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/rendering.dart' show CustomPainter;
import 'package:toy_look/toy_look.dart';

/// The time the still frame (reduced motion) shows: a moment with the clouds spread over the sky.
const titleSkyStillT = 12.0;

/// One cloud at one moment: its center and size on the stage, its alpha, and its shadow on the map.
typedef TitleCloud = ({
  Offset center,
  double width,
  double height,
  double alpha,
  Offset shadowOffset,
  double shadowAlpha,
});

/// One band of sunlight: the angle of its middle (radians from the x axis, toward the bottom), its half width in
/// radians, its alpha, and how far it reaches in px.
typedef TitleRay = ({double angle, double halfWidth, double alpha, double length});

/// How long each cloud takes to cross, in seconds (40 to 60), its row as a share of the stage's height, its width as a
/// share of the stage's width, and where on its crossing it is at t = 0.
const _periods = [44.0, 52.0, 58.0, 48.0];
const _rows = [0.14, 0.60, 0.30, 0.84];
const _widths = [0.062, 0.05, 0.07, 0.046];
const _starts = [0.10, 0.37, 0.64, 0.88];

const _cloudHeightShare = 0.38;
const _cloudAlpha = 0.85;
const _shadowAlpha = 0.10;

/// The blur of a cloud's soft edge and of its shadow, in px.
const _edgeBlur = 4.0;
const _shadowBlur = 7.0;

/// The three or four clouds at time [t] on [stage]. A cloud's center travels from one width left of the stage to one
/// width right of it, then starts again; it bobs a little as it goes. A pure function.
List<TitleCloud> titleClouds(double t, Size stage) => [
  for (var i = 0; i < _periods.length; i++)
    () {
      final width = _widths[i] * stage.width;
      final u = (t / _periods[i] + _starts[i]) % 1.0;
      final x = -width + u * (stage.width + 2 * width);
      final y = _rows[i] * stage.height + math.sin(2 * math.pi * (t / _periods[i] * 3 + i)) * 0.006 * stage.height;
      return (
        center: Offset(x, y),
        width: width,
        height: width * _cloudHeightShare,
        alpha: _cloudAlpha,
        shadowOffset: Offset(width * 0.14, width * 0.26),
        shadowAlpha: _shadowAlpha,
      );
    }(),
];

/// The pulse of the sun rays in seconds, and the slow sweep of their angle.
const _rayPulseSeconds = 8.0;
const _raySweepSeconds = 24.0;
const _raySweepRadians = 0.04;
const _rayBaseAngles = [0.30, 0.55, 0.80, 1.05];
const _rayHalfWidths = [0.040, 0.055, 0.035, 0.050];
const _rayMaxAlpha = 0.16;

/// The sun's bands at time [t] on [stage]: four of them from the top-left corner, their alpha rising and falling on an
/// 8 s cycle (out of step with each other) and their angle sweeping a couple of degrees. A pure function.
List<TitleRay> titleRays(double t, Size stage) => [
  for (var i = 0; i < _rayBaseAngles.length; i++)
    (
      angle: _rayBaseAngles[i] + _raySweepRadians * math.sin(2 * math.pi * t / _raySweepSeconds + i),
      halfWidth: _rayHalfWidths[i],
      alpha: _rayMaxAlpha * (0.5 + 0.5 * math.sin(2 * math.pi * t / _rayPulseSeconds + i * 1.1)),
      length: stage.width + stage.height,
    ),
];

/// How many shapes one frame draws: a shadow and a body for each cloud, and each ray.
const titleSkyShapeCount = 2 * 4 + 4;

/// Draws the sun rays, the clouds' shadows and the clouds at the time [time] holds, over the map. Draws nothing it was
/// not asked to: the time is the only input.
class TitleSkyPainter extends CustomPainter {
  /// Creates a painter that repaints when [time] changes.
  TitleSkyPainter({required this.time}) : super(repaint: time);

  /// The title time, in seconds.
  final ValueListenable<double> time;

  @override
  void paint(Canvas canvas, Size size) {
    final t = time.value;
    final sun = CityPalette.cream;
    for (final ray in titleRays(t, size)) {
      final left = Offset.zero + Offset.fromDirection(ray.angle - ray.halfWidth, ray.length);
      final right = Offset.zero + Offset.fromDirection(ray.angle + ray.halfWidth, ray.length);
      final path = Path()
        ..moveTo(0, 0)
        ..lineTo(left.dx, left.dy)
        ..lineTo(right.dx, right.dy)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..shader = Gradient.linear(
            Offset.zero,
            Offset.fromDirection(ray.angle, ray.length),
            [sun.withValues(alpha: ray.alpha), sun.withValues(alpha: 0)],
            const [0, 1],
          ),
      );
    }
    final clouds = titleClouds(t, size);
    final shadow = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, _shadowBlur)
      ..color = CityPalette.ink;
    for (final cloud in clouds) {
      shadow.color = CityPalette.ink.withValues(alpha: cloud.shadowAlpha);
      canvas.drawPath(_cloudPath(cloud, cloud.shadowOffset), shadow);
    }
    final body = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, _edgeBlur);
    for (final cloud in clouds) {
      body.color = const Color(0xFFFFFFFF).withValues(alpha: cloud.alpha);
      canvas.drawPath(_cloudPath(cloud, Offset.zero), body);
    }
  }

  /// A cloud as one path: a wide body with two puffs on top.
  Path _cloudPath(TitleCloud cloud, Offset shift) {
    final c = cloud.center + shift;
    final w = cloud.width;
    final h = cloud.height;
    return Path()
      ..addOval(Rect.fromCenter(center: c + Offset(0, h * 0.18), width: w, height: h * 0.64))
      ..addOval(Rect.fromCenter(center: c + Offset(-w * 0.17, -h * 0.08), width: w * 0.42, height: h * 0.74))
      ..addOval(Rect.fromCenter(center: c + Offset(w * 0.12, -h * 0.16), width: w * 0.5, height: h * 0.92));
  }

  @override
  bool shouldRepaint(TitleSkyPainter oldDelegate) => oldDelegate.time != time;
}
