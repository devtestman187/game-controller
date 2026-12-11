import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:toy_look/toy_look.dart';

import 'city_face.dart';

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
    final facePx = cityFaceFramePx(context);
    final iconPx = math.max(cityIconFramePx(context), facePx);
    const gap = SizedBox(width: ToySizes.space8);
    final face = CityFace(key: const Key('gateBannerFace'), seat: seat, name: name, size: facePx);
    final bridge = CityClosedBridgeIcon(key: const Key('gateBannerBridge'), size: iconPx);
    return Semantics(
      container: true,
      label: label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.paper,
          border: Border.all(color: colors.ink, width: look.sizes.outlineWidth),
          borderRadius: BorderRadius.circular(ToySizes.cardCorner),
        ),
        child: Padding(
          padding: const EdgeInsets.all(ToySizes.space8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: isPlaced
                ? [bridge, gap, face]
                : [face, gap, CityArrowIcon(key: const Key('gateBannerArrow'), size: iconPx), gap, bridge],
          ),
        ),
      ),
    );
  }
}
