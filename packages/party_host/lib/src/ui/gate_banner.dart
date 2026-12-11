import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:toy_look/toy_look.dart';

import 'city_face.dart';
import 'host_frame.dart' show HostFrameInfo;

/// The gate banner in pictures, with no words (players as young as 6): while someone picks it is the picker's face, an
/// arrow and a bridge with a red x; once the gate is placed it is the closed bridge, then the target's face. The words
/// and names stay in the semantics: [label] on the banner and the player's name on the face.
class GateIconBanner extends StatelessWidget {
  /// The pick: [seat] and [name] are the picker's.
  const GateIconBanner.picking({super.key, required this.label, required this.seat, required this.name})
    : isPlaced = false;

  /// The placed gate: [seat] and [name] are the target's, whose road the gate is on.
  const GateIconBanner.placed({super.key, required this.label, required this.seat, required this.name})
    : isPlaced = true;

  /// What a screen reader says for the whole banner.
  final String label;

  /// The seat (0 to 7) of the face shown.
  final int seat;

  /// The name of the face shown: the face's semantics label only, never drawn.
  final String name;

  /// Whether this is the placed gate (bridge, then face) rather than the pick (face, arrow, bridge).
  final bool isPlaced;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final colors = look.colors;
    final faceFloor = cityFaceFramePx(context);
    final iconFloor = cityIconFramePx(context);
    final frameH = HostFrameInfo.maybeOf(context)?.frame.height ?? MediaQuery.maybeSizeOf(context)?.height ?? 540.0;
    return Semantics(
      container: true,
      label: label,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // The face is about 12% of the screen's height (the mockup's card), less where the box is narrow, never under
          // the face floor.
          final room = constraints.hasBoundedWidth ? constraints.maxWidth / _cardWidthInFaces : double.infinity;
          final f = math.max(faceFloor, math.min(_faceShareOfHeight * frameH, room));
          final bridgeH = math.max(iconFloor, f * 0.8);
          final badge = math.max(iconFloor, f * 0.4);
          final arrow = math.max(iconFloor, f * 0.62);
          final stack = Size(bridgeH * 1.5 + badge * 0.5, bridgeH + badge * 0.5);
          final gap = SizedBox(width: f * 0.2);
          final face = CityFace(key: const Key('gateBannerFace'), seat: seat, name: name, size: f);
          final bridge = SizedBox.fromSize(
            key: const Key('gateBannerBridge'),
            size: stack,
            child: ExcludeSemantics(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    bottom: 0,
                    width: bridgeH * 1.5,
                    height: bridgeH,
                    child: CustomPaint(painter: _BridgePainter(paper: colors.paper)),
                  ),
                  Positioned(
                    right: 0,
                    top: 0,
                    width: badge,
                    height: badge,
                    child: const CustomPaint(key: Key('gateBannerX'), painter: _CrossBadgePainter()),
                  ),
                ],
              ),
            ),
          );
          // The card wraps its pictures and stands at the box's lower right, so a wide box never stretches it.
          return Align(
            alignment: Alignment.bottomRight,
            heightFactor: 1,
            child: DecoratedBox(
              key: const Key('gateBannerCard'),
              decoration: BoxDecoration(
                color: colors.paper,
                border: Border.all(color: colors.ink, width: look.sizes.outlineWidth),
                borderRadius: BorderRadius.circular(ToySizes.cardCorner),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: f * 0.4, vertical: f * 0.36),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: isPlaced
                      ? [bridge, gap, face]
                      : [face, gap, CityArrowIcon(key: const Key('gateBannerArrow'), size: arrow), gap, bridge],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The face's share of the screen height on the card (the v2 mockups: about 105 px of 800), and how many faces wide the
/// pick card is (face, arrow, bridge, gaps and side padding).
const _faceShareOfHeight = 0.12;
const _cardWidthInFaces = 4.4;

/// A bridge picture: a lavender deck with an arch cut out of it, ink outline.
class _BridgePainter extends CustomPainter {
  const _BridgePainter({required this.paper});

  final Color paper;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = CityPalette.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(size.height * 0.06, 1.0)
      ..strokeJoin = StrokeJoin.round;
    final deck = Rect.fromLTWH(0, 0, size.width, size.height).deflate(line.strokeWidth / 2);
    canvas.drawRect(deck, Paint()..color = CityPalette.lavender);
    final arch = Path()
      ..moveTo(size.width * 0.3, deck.bottom)
      ..arcToPoint(Offset(size.width * 0.7, deck.bottom), radius: Radius.circular(size.width * 0.2))
      ..close();
    canvas.drawPath(arch, Paint()..color = paper);
    canvas.drawPath(arch, line);
    canvas.drawRect(deck, line);
  }

  @override
  bool shouldRepaint(_BridgePainter old) => old.paper != paper;
}

/// The red round badge with a white x that closes the bridge, ink-edged.
class _CrossBadgePainter extends CustomPainter {
  const _CrossBadgePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final d = size.shortestSide;
    final centre = size.center(Offset.zero);
    canvas.drawCircle(centre, d / 2, Paint()..color = CityPalette.ink);
    canvas.drawCircle(centre, d / 2 - d * 0.07, Paint()..color = const Color(0xFFFFFFFF));
    canvas.drawCircle(centre, d / 2 - d * 0.14, Paint()..color = CityPalette.bad);
    final x = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = d * 0.12
      ..strokeCap = StrokeCap.round;
    final a = d * 0.32;
    final b = d * 0.68;
    canvas.drawLine(Offset(a, a), Offset(b, b), x);
    canvas.drawLine(Offset(b, a), Offset(a, b), x);
  }

  @override
  bool shouldRepaint(_CrossBadgePainter old) => false;
}
