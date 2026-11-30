import 'package:flutter/widgets.dart';
import 'package:toy_look/toy_look.dart';

import 'local_shop_card.dart';

/// The width of the picker's colour dot, in logical px: big enough to read as a token beside the line.
const _dotSizePx = 20.0;

/// The one banner at the top of a gate stop (M17 flow4a e4): [headline], an optional [why] line under it and, while
/// someone is picking, the picker's colour dot. It holds no state; the caller says what to show.
class GateBanner extends StatelessWidget {
  /// Creates the banner. [dotColor] is the picker's player colour, or null once the gate is placed.
  const GateBanner({super.key, required this.headline, this.why, this.dotColor});

  /// The line shown large: who picks, or where the gate went.
  final String headline;

  /// The line under the headline telling why the gate happens, or null once it is placed.
  final String? why;

  /// The colour of the picker's dot, or null for no dot.
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    final colors = ToyLookScope.of(context).colors;
    final reason = why;
    final color = dotColor;
    return Semantics(
      container: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.paper,
          border: Border.all(color: colors.ink),
          borderRadius: BorderRadius.circular(ToySizes.cardCorner),
        ),
        child: Padding(
          padding: const EdgeInsets.all(ToySizes.space8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (color != null) ...[
                DecoratedBox(
                  key: const Key('gateBannerDot'),
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  child: const SizedBox(width: _dotSizePx, height: _dotSizePx),
                ),
                const SizedBox(width: ToySizes.space8),
              ],
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(headline, style: localShopStyle(context, ToyType.frame.button, colors.ink)),
                    if (reason != null)
                      Text(reason, style: localShopStyle(context, ToyType.frame.body, colors.inkSoft)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
