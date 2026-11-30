import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:toy_look/toy_look.dart';

export 'city_hud_tile.dart';

/// The disc's outline, in units of a disc of radius [_designRadiusUnits]; it scales with the disc.
const _outlineUnits = 5.0;

/// The radius of the design disc the other dial measures are given for, in stage units.
const _designRadiusUnits = 90.0;

/// The progress ring's radius and stroke on the design disc, in stage units.
const _ringRadiusUnits = 54.0;
const _ringStrokeUnits = 30.0;

/// How far the sticker shadow drops under the disc, in stage units (the map's own drop).
const _shadowDropUnits = 4.0;

/// How far the digits sit below the disc's center, in stage units: Fredoka's digits ride high in the line.
const _digitsDropUnits = 2.0;

/// The thinnest outline drawn, in logical px.
const _minOutlinePx = 1.0;

/// The timer dial of the build stop HUD (M17 hud4c): a paper disc with a ring that empties clockwise as
/// the seconds run out, and the seconds left as digits in its middle. It fills its parent, a square.
class CityHudDial extends StatelessWidget {
  /// Creates the dial. [fraction] is the share of the ring still filled (0 to 1); [digits] is the text
  /// in the middle at [digitsPx] logical px; [unit] is logical px per stage unit.
  const CityHudDial({
    super.key,
    required this.fraction,
    required this.digits,
    required this.digitsPx,
    required this.unit,
    required this.digitsKey,
  });

  /// The share of the progress ring still filled, from 0 (empty) to 1 (full).
  final double fraction;

  /// The seconds left, as shown.
  final String digits;

  /// The digits' font size in logical px.
  final double digitsPx;

  /// Logical px per stage unit.
  final double unit;

  /// The key of the digits' Text.
  final Key digitsKey;

  @override
  Widget build(BuildContext context) {
    final style = ToyType.frame.button.copyWith(
      color: CityPalette.ink,
      fontSize: digitsPx,
      decoration: TextDecoration.none,
    );
    return CustomPaint(
      painter: _DialPainter(fraction: fraction.clamp(0.0, 1.0), unit: unit),
      child: Center(
        child: Transform.translate(
          offset: Offset(0, _digitsDropUnits * unit),
          child: Text(digits, key: digitsKey, style: style, maxLines: 1, softWrap: false),
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  const _DialPainter({required this.fraction, required this.unit});

  final double fraction;
  final double unit;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final scale = radius / _designRadiusUnits;
    final outline = math.max(_outlineUnits * scale, _minOutlinePx);
    canvas.drawCircle(center + Offset(0, _shadowDropUnits * unit), radius, Paint()..color = CityPalette.shadow);
    canvas.drawCircle(center, radius, Paint()..color = CityPalette.paper);
    canvas.drawCircle(
      center,
      radius - outline / 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = outline
        ..color = CityPalette.ink,
    );
    final ring = Rect.fromCircle(center: center, radius: _ringRadiusUnits * scale);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _ringStrokeUnits * scale
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, ring.width / 2, stroke..color = CityPalette.tray);
    if (fraction > 0) {
      canvas.drawArc(ring, -math.pi / 2, 2 * math.pi * fraction, false, stroke..color = CityPalette.good);
    }
  }

  @override
  bool shouldRepaint(_DialPainter old) => old.fraction != fraction || old.unit != unit;
}
