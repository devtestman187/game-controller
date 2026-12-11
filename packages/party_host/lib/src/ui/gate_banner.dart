import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:toy_look/toy_look.dart';

import 'floored_style.dart';
import 'host_frame.dart';

/// The floored font size of [style]; [flooredStyle] always sets one, so a style without it is a bug, not a zero.
double _fontSizePx(TextStyle style) {
  final size = style.fontSize;
  if (size == null) throw StateError('flooredStyle returned a style without a font size');
  return size;
}

/// The share of the screen's height that a line of text on the TV is never smaller than (the TV text floor).
const _tvTextFloorShare = 0.025;

/// One row of text that shrinks to fit the width it is given instead of ending in an ellipsis, but never below the TV
/// text floor (then it ends in an ellipsis as before). Without a host frame it is plain text.
class _FitOneRow extends StatelessWidget {
  const _FitOneRow({required this.text, required this.style, required this.maxLines});

  final String text;
  final TextStyle style;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final info = HostFrameInfo.maybeOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        var fitted = style;
        final size = style.fontSize;
        if (info != null && size != null && constraints.maxWidth.isFinite) {
          final painter = TextPainter(
            text: TextSpan(text: text, style: style),
            textDirection: TextDirection.ltr,
            textScaler: MediaQuery.textScalerOf(context),
            maxLines: 1,
          )..layout();
          final naturalWidth = painter.width;
          painter.dispose();
          if (naturalWidth > constraints.maxWidth) {
            final floor = info.frame.height * _tvTextFloorShare;
            final fits = size * constraints.maxWidth / naturalWidth;
            fitted = style.copyWith(fontSize: math.min(size, math.max(floor, fits)));
          }
        }
        return Text(text, style: fitted, maxLines: maxLines, overflow: TextOverflow.ellipsis);
      },
    );
  }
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
    final headlineStyle = flooredStyle(context, ToyType.frame.button, colors.ink);
    // The dot is as wide as the headline's text is high, so it scales and floors exactly like the text beside it.
    final dotSizePx = _fontSizePx(headlineStyle);
    final oneRow = maxWhyLines != null;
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
                    oneRow
                        ? _FitOneRow(text: headline, style: headlineStyle, maxLines: 1)
                        : Text(
                            headline,
                            style: headlineStyle,
                            maxLines: maxHeadlineLines,
                            overflow: TextOverflow.ellipsis,
                          ),
                    if (reason != null)
                      oneRow
                          ? _FitOneRow(
                              text: reason,
                              style: flooredStyle(context, ToyType.frame.body, colors.inkSoft),
                              maxLines: maxWhyLines!,
                            )
                          : Text(
                              reason,
                              style: flooredStyle(context, ToyType.frame.body, colors.inkSoft),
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
