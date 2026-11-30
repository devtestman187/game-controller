import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:toy_look/toy_look.dart';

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

/// How far the legend tile's two side faces are darkened: the left face and the right face.
const _leftFaceDarken = 0.30;
const _rightFaceDarken = 0.46;

/// The tile's outline, in stage units, and the stud's size on a built tile.
const _tileOutlineUnits = 2.0;
const _studWidthUnits = 11.0;
const _studHeightUnits = 5.5;

/// The unbuilt tile's dashed inset diamond: how far each corner moves toward the center (the share of the
/// half-diagonal), and the dash and gap lengths and stroke, in stage units.
const _insetShare = 0.18;
const _dashUnits = 5.0;
const _dashGapUnits = 4.0;
const _dashStrokeUnits = 2.0;

/// The stud's seat: seat 2's player color, as in the mockup.
const _studSeat = 1;

/// A small iso tile for the legend card (M17 hud4c): a [built] road slab, cream with a dashed tan center
/// line and a player-colored stud, or an unbuilt one, a tray slab with a dashed lavender inset diamond.
/// It paints in a box [widthUnits] wide and [faceHeightUnits] plus [thicknessUnits] tall.
class CityHudTile extends StatelessWidget {
  /// Creates the tile; [unit] is logical px per stage unit.
  const CityHudTile({super.key, required this.built, required this.unit});

  /// The width of the tile's diamond, in stage units.
  static const widthUnits = 64.0;

  /// The height of the tile's top face, in stage units.
  static const faceHeightUnits = 32.0;

  /// The thickness of the slab under the face, in stage units.
  static const thicknessUnits = 4.0;

  /// Whether this is the built road tile.
  final bool built;

  /// Logical px per stage unit.
  final double unit;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _TilePainter(built: built, unit: unit),
  );
}

/// The point [share] of the way from [a] to [b].
Offset _towards(Offset a, Offset b, double share) => a + (b - a) * share;

class _TilePainter extends CustomPainter {
  const _TilePainter({required this.built, required this.unit});

  final bool built;
  final double unit;

  @override
  void paint(Canvas canvas, Size size) {
    final w = CityHudTile.widthUnits * unit;
    final h = CityHudTile.faceHeightUnits * unit;
    final t = CityHudTile.thicknessUnits * unit;
    final top = Offset(w / 2, 0);
    final right = Offset(w, h / 2);
    final bottom = Offset(w / 2, h);
    final left = Offset(0, h / 2);
    final centre = Offset(w / 2, h / 2);
    final slab = built ? CityPalette.cream : CityPalette.tray;
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = math.max(_tileOutlineUnits * unit, _minOutlinePx)
      ..color = CityPalette.ink;
    Path poly(List<Offset> points) => Path()..addPolygon(points, true);
    final leftFace = poly([left, bottom, bottom + Offset(0, t), left + Offset(0, t)]);
    final rightFace = poly([right, bottom, bottom + Offset(0, t), right + Offset(0, t)]);
    canvas.drawPath(leftFace, Paint()..color = cityDarken(slab, _leftFaceDarken));
    canvas.drawPath(rightFace, Paint()..color = cityDarken(slab, _rightFaceDarken));
    canvas.drawPath(leftFace, outline);
    canvas.drawPath(rightFace, outline);
    final face = poly([top, right, bottom, left]);
    canvas.drawPath(face, Paint()..color = slab);
    canvas.drawPath(face, outline);
    if (built) {
      final line = Path()
        ..moveTo(_towards(left, top, 0.5).dx, _towards(left, top, 0.5).dy)
        ..lineTo(_towards(right, bottom, 0.5).dx, _towards(right, bottom, 0.5).dy);
      _dashed(canvas, line, CityPalette.tan);
      canvas.drawOval(
        Rect.fromCenter(center: centre, width: _studWidthUnits * unit, height: _studHeightUnits * unit),
        Paint()..color = cityPlayerColour(_studSeat),
      );
    } else {
      _dashed(
        canvas,
        poly([
          for (final p in [top, right, bottom, left]) _towards(p, centre, _insetShare),
        ]),
        CityPalette.lavender,
      );
    }
  }

  /// Draws [path] as dashes in [color].
  void _dashed(Canvas canvas, Path path, Color color) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(_dashStrokeUnits * unit, _minOutlinePx)
      ..color = color;
    for (final metric in path.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += (_dashUnits + _dashGapUnits) * unit) {
        canvas.drawPath(metric.extractPath(at, math.min(at + _dashUnits * unit, metric.length)), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_TilePainter old) => old.built != built || old.unit != unit;
}
