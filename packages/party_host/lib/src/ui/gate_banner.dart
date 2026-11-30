import 'package:flutter/widgets.dart';
import 'package:toy_look/toy_look.dart';

import 'local_shop_card.dart';

/// The floored font size of [style]; [localShopStyle] always sets one, so a style without it is a bug, not a zero.
double _fontSizePx(TextStyle style) {
  final size = style.fontSize;
  if (size == null) throw StateError('localShopStyle returned a style without a font size');
  return size;
}

/// The one banner at the top of a gate stop: [headline], an optional [why] line under it and, while
/// someone is picking, the picker's color dot. It holds no state; the caller says what to show.
class GateBanner extends StatelessWidget {
  /// Creates the banner. [dotColor] is the picker's player color, or null once the gate is placed.
  const GateBanner({super.key, required this.headline, this.why, this.dotColor, this.maxWhyLines});

  /// The most rows the headline wraps to; the banner stays two rows of headline at most.
  static const maxHeadlineLines = 2;

  /// The most rows the [why] line shows before it ends in an ellipsis, or null for no limit. When set (a narrow
  /// left column) the headline is one row too, so the banner stays about 80 px.
  final int? maxWhyLines;

  /// The line shown large: who picks, or where the gate went.
  final String headline;

  /// The line under the headline telling why the gate happens, or null once it is placed.
  final String? why;

  /// The color of the picker's dot, or null for no dot.
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final colors = look.colors;
    final reason = why;
    final color = dotColor;
    final headlineStyle = localShopStyle(context, ToyType.frame.button, colors.ink);
    // The dot is as wide as the headline's text is high, so it scales and floors exactly like the text beside it.
    final dotSizePx = _fontSizePx(headlineStyle);
    return Semantics(
      container: true,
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
            children: [
              if (color != null) ...[
                DecoratedBox(
                  key: const Key('gateBannerDot'),
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  child: SizedBox(width: dotSizePx, height: dotSizePx),
                ),
                const SizedBox(width: ToySizes.space8),
              ],
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      headline,
                      style: headlineStyle,
                      maxLines: maxWhyLines == null ? maxHeadlineLines : 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (reason != null)
                      Text(
                        reason,
                        style: localShopStyle(context, ToyType.frame.body, colors.inkSoft),
                        maxLines: maxWhyLines,
                        overflow: maxWhyLines == null ? TextOverflow.clip : TextOverflow.ellipsis,
                      ),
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
