import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:toy_look/toy_look.dart';

/// The thinnest outline and dash stroke drawn, in logical px: the same floor the dial's outline keeps.
const _minOutlinePx = 1.0;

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

/// The share of the way along an edge that its midpoint sits at. A built tile's center line joins the
/// midpoints of two opposite edges.
const _edgeMidShare = 0.5;

/// The stud's seat: seat 2's player color, as in the mockup.
const _studSeat = 1;

/// The four corners of a tile's top face: its top, right, bottom and left vertices.
typedef _Corners = ({Offset top, Offset right, Offset bottom, Offset left});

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

/// A closed path through [points].
Path _polygon(List<Offset> points) => Path()..addPolygon(points, true);

class _TilePainter extends CustomPainter {
  const _TilePainter({required this.built, required this.unit});

  final bool built;
  final double unit;

  @override
  void paint(Canvas canvas, Size size) {
    final w = CityHudTile.widthUnits * unit;
    final h = CityHudTile.faceHeightUnits * unit;
    final corners = (top: Offset(w / 2, 0), right: Offset(w, h / 2), bottom: Offset(w / 2, h), left: Offset(0, h / 2));
    final slab = built ? CityPalette.cream : CityPalette.tray;
    _paintFace(canvas, corners, slab);
    _paintMarkings(canvas, corners);
  }

  /// Draws the slab: its two side faces, then its top face, each filled in its colour and outlined.
  void _paintFace(Canvas canvas, _Corners c, Color slab) {
    final t = CityHudTile.thicknessUnits * unit;
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = math.max(_tileOutlineUnits * unit, _minOutlinePx)
      ..color = CityPalette.ink;
    final leftFace = _polygon([c.left, c.bottom, c.bottom + Offset(0, t), c.left + Offset(0, t)]);
    final rightFace = _polygon([c.right, c.bottom, c.bottom + Offset(0, t), c.right + Offset(0, t)]);
    canvas.drawPath(leftFace, Paint()..color = cityDarken(slab, _leftFaceDarken));
    canvas.drawPath(rightFace, Paint()..color = cityDarken(slab, _rightFaceDarken));
    canvas.drawPath(leftFace, outline);
    canvas.drawPath(rightFace, outline);
    final face = _polygon([c.top, c.right, c.bottom, c.left]);
    canvas.drawPath(face, Paint()..color = slab);
    canvas.drawPath(face, outline);
  }

  /// Draws what sits on the face: a built tile's dashed center line and its stud, or an unbuilt tile's
  /// dashed inset diamond. Drawn after the face, so the marks lie on top of it.
  void _paintMarkings(Canvas canvas, _Corners c) {
    final centre = (c.top + c.bottom) / 2;
    if (built) {
      final start = _towards(c.left, c.top, _edgeMidShare);
      final end = _towards(c.right, c.bottom, _edgeMidShare);
      _dashed(
        canvas,
        Path()
          ..moveTo(start.dx, start.dy)
          ..lineTo(end.dx, end.dy),
        CityPalette.tan,
      );
      canvas.drawOval(
        Rect.fromCenter(center: centre, width: _studWidthUnits * unit, height: _studHeightUnits * unit),
        Paint()..color = cityPlayerColour(_studSeat),
      );
    } else {
      _dashed(
        canvas,
        _polygon([
          for (final p in [c.top, c.right, c.bottom, c.left]) _towards(p, centre, _insetShare),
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
