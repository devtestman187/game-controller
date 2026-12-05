import 'package:flutter/material.dart';
import 'package:toy_look/toy_look.dart';

/// The cream card of the opening's captions and Bolts card: the look's paper in an ink outline with its corners.
class OpeningPaper extends StatelessWidget {
  const OpeningPaper({super.key, required this.child, this.padding = const EdgeInsets.all(ToySizes.space12)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: look.colors.paper,
        borderRadius: BorderRadius.circular(ToySizes.cardCorner),
        border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// One player's card in beat 2: a swatch in the player's color, the name and the district.
class OpeningPlayerCard extends StatelessWidget {
  const OpeningPlayerCard({super.key, required this.name, required this.district, required this.color});

  final String name;
  final String district;

  /// The player's color: the swatch.
  final Color color;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final nameStyle = look.type.body.copyWith(color: look.colors.ink, fontWeight: FontWeight.w800, height: 1.1);
    final districtStyle = ToyType.frameSmall.copyWith(color: look.colors.ink, height: 1.1);
    return OpeningPaper(
      padding: const EdgeInsets.symmetric(horizontal: ToySizes.space8, vertical: ToySizes.space4),
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
            ),
            child: const SizedBox(width: 36, height: 36),
          ),
          const SizedBox(width: ToySizes.space8),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: nameStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(district, style: districtStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
