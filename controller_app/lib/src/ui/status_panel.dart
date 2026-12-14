import 'dart:math';

import 'package:flutter/material.dart';
import 'package:party_host/party_host.dart' show ToyLook, ToyLookScope, ToySizes, toyShadowAlpha;
import 'package:protocol/protocol.dart';

/// The status panel's height, in shares of the look's button height: the 36 px
/// the bar always gave it (M13 3c, rule 3: the bar's sizes don't change).
const statusPanelHeightShare = 0.75;

/// The room between the panel's parts, in shares of the look's button height.
const statusPanelGapShare = 0.15;

/// How wide the progress bar is, in shares of the look's button height.
const statusProgressWidthShare = 1.5;

/// A progress tick's width, and how far it stands over the bar's top and bottom, in logical px.
const statusTickWidth = 2.0;
const statusTickOverhang = 2.0;

/// The progress bar's height, in logical px: the readability floor (10 px), so the drift bar reads as a bar.
const statusProgressHeight = 10.0;

/// The shape's size in the panel, in shares of the panel's height.
const statusShapeShare = 0.75;

/// The game's status panel (PRD v2 P6), the right part of the status pill (topbar1) so no control gets smaller (C24): one
/// shape at its angle, a short text and a progress bar. The pill draws the paper and the look's ink edge round it and the
/// badge; the panel only fills with bad while [StatusMessage.warning] is on (M13 3c, rule 4: a warning's text stays ink).
///
/// The bar is as wide as the text, but at least [barMinWidth]; a short pill passes 0, so the bar is cut to the text.
class StatusPanel extends StatelessWidget {
  const StatusPanel({super.key, required this.status, this.barMinWidth});

  final StatusMessage status;

  /// The bar's least width; null is the look's usual [statusProgressWidthShare] of its button height.
  final double? barMinWidth;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final colors = look.colors;
    final height = look.sizes.buttonHeight * statusPanelHeightShare;
    return Container(
      key: const Key('statusPanel'),
      height: height,
      decoration: ShapeDecoration(color: status.warning ? colors.bad : null, shape: const StadiumBorder()),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (status.shape case final shape?) ...[
            SizedBox.square(
              key: const Key('statusShape'),
              dimension: height * statusShapeShare,
              child: CustomPaint(painter: StatusShapePainter(shape, look)),
            ),
            SizedBox(width: look.sizes.buttonHeight * statusPanelGapShare),
          ],
          Flexible(child: _label(look)),
          if (status.badge case final badge?) ..._badge(badge, look, height),
        ],
      ),
    );
  }

  /// After the text: the badge's icon, painted in the look's ink, and its count.
  List<Widget> _badge(StatusBadge badge, ToyLook look, double height) => [
    SizedBox(width: look.sizes.buttonHeight * statusPanelGapShare),
    SizedBox(
      key: const Key('statusBolt'),
      width: height * statusBoltWidthShare,
      height: height * statusShapeShare,
      child: CustomPaint(painter: StatusBoltPainter(look.colors.ink)),
    ),
    Text(
      '${badge.count}',
      key: const Key('statusBadgeCount'),
      maxLines: 1,
      style: look.type.body.copyWith(color: look.colors.ink),
    ),
  ];

  /// The line of text and, under it, how far the game has gone.
  Widget _label(ToyLook look) {
    final colors = look.colors;
    final text = status.text;
    final progress = status.progress;
    // The column is as wide as its text, and the bar stretches to it.
    return IntrinsicWidth(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (text != null)
            Text(
              text,
              key: const Key('statusText'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: look.type.body.copyWith(color: colors.ink),
            ),
          if (progress != null) ...[
            const SizedBox(height: ToySizes.space4 / 2),
            ConstrainedBox(
              constraints: BoxConstraints(minWidth: barMinWidth ?? look.sizes.buttonHeight * statusProgressWidthShare),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(statusProgressHeight / 2),
                    child: LinearProgressIndicator(
                      key: const Key('statusProgress'),
                      value: progress,
                      minHeight: statusProgressHeight,
                      color: status.warning ? colors.ink : colors.good,
                      backgroundColor: colors.ink.withValues(alpha: toyShadowAlpha),
                    ),
                  ),
                  // The game's marks (e.g. a drift tier) on the bar: ink strokes a little taller than it.
                  if (status.ticks.isNotEmpty)
                    Positioned.fill(
                      child: LayoutBuilder(
                        builder: (context, box) => Stack(
                          clipBehavior: Clip.none,
                          children: [
                            for (final t in status.ticks)
                              Positioned(
                                left: t * box.maxWidth - statusTickWidth / 2,
                                top: -statusTickOverhang,
                                width: statusTickWidth,
                                height: statusProgressHeight + 2 * statusTickOverhang,
                                child: ColoredBox(key: const Key('statusTick'), color: colors.ink),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A badge bolt's width, in shares of the panel's height (its height is [statusShapeShare]).
const statusBoltWidthShare = 0.5;

/// Draws the badge's lightning bolt (a path, not a font glyph) filling its box in one [color].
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

/// Draws a [StatusShape] filling its box, turned to its angle, in the game's
/// own colours with the look's ink edge, so a shape reads at any angle.
class StatusShapePainter extends CustomPainter {
  StatusShapePainter(this.shape, this.look);

  /// The game's shape: its colour, angle and outline.
  final StatusShape shape;

  /// The look whose ink edge colour and width it is drawn with.
  final ToyLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = min(size.width, size.height) / 2;
    final fill = Paint()..color = Color(shape.color);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = look.sizes.outlineWidth / 2
      ..color = look.colors.ink;
    if (shape.circle) {
      canvas
        ..drawCircle(c, r * 0.9, fill)
        ..drawCircle(c, r * 0.9, edge);
      return;
    }
    if (shape.points.length < 3) return;
    final a = shape.angle * pi / 180;
    final path = Path()
      ..addPolygon([
        for (final (x, y) in shape.points) c + Offset(x * cos(a) - y * sin(a), x * sin(a) + y * cos(a)) * r,
      ], true);
    canvas
      ..drawPath(path, fill)
      ..drawPath(path, edge);
  }

  @override
  bool shouldRepaint(StatusShapePainter old) => old.shape != shape || old.look != look;
}
