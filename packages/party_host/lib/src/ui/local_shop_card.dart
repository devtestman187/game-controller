import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:protocol/protocol.dart';
import 'package:toy_look/toy_look.dart';

import '../text/shop_text.dart';
import 'host_frame.dart';

/// The smallest text the panel shows, in real dp (device logical px), as in the stop view.
const localShopMinTextDp = 12.0;

/// The least a tap target is high or wide, in real dp.
const localShopMinTapDp = 48.0;

/// How much of a disabled card shows through: it reads as greyed without vanishing.
const _disabledOpacity = 0.45;

/// How strong the picked card's tint is over the paper, so the mark shows without hiding the text.
const _pickedTintAlpha = 0.35;

/// A text style at the frame's size, raised so it is never under [localShopMinTextDp] real dp.
TextStyle localShopStyle(BuildContext context, TextStyle base, Color color) {
  final scale = HostFrameInfo.maybeOf(context)?.scale ?? 1.0;
  return base.copyWith(color: color, fontSize: math.max(base.fontSize ?? 0, localShopMinTextDp / scale));
}

/// Tells the parts of a compact [LocalShopPanel] (the road strip) to drop what a short panel cannot fit.
class LocalShopCompactScope extends InheritedWidget {
  /// Creates the scope; [isCompact] is true when the panel is short.
  const LocalShopCompactScope({super.key, required this.isCompact, required super.child});

  /// Whether the panel is short.
  final bool isCompact;

  /// Whether the nearest scope above [context] is compact; false without a scope.
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LocalShopCompactScope>()?.isCompact ?? false;

  @override
  bool updateShouldNotify(LocalShopCompactScope oldWidget) => oldWidget.isCompact != isCompact;
}

/// One card of the host phone's own shop: title, cost and detail on a paper tile.
///
/// The tile is at least [localShopMinTapDp] real dp high and wide. A disabled card is greyed and ignores taps;
/// the picked card has a tint and a thicker outline.
class LocalShopCard extends StatelessWidget {
  /// Creates the tile of [card], showing [count] when it is [picked]; [onTap] is null while taps are ignored.
  const LocalShopCard({
    super.key,
    required this.card,
    required this.picked,
    required this.count,
    this.onTap,
    this.reason,
    this.isCompact = false,
  });

  /// Whether the tile uses tighter padding, for the two column layout of a short panel.
  final bool isCompact;

  /// The card shown.
  final ChoiceCard card;

  /// Why the card is greyed, shown under the title of a card that is not enabled; null shows nothing.
  final String? reason;

  /// Whether this is the picked card.
  final bool picked;

  /// How many of the card are picked; only read when [picked].
  final int count;

  /// Called on a tap, or null when the tile ignores taps (disabled or locked).
  final VoidCallback? onTap;

  String get _title {
    if (!picked) return card.title;
    final cost = card.cost;
    if (cost != null) return ShopText.counted(card.title, count, cost * count, ShopText.currency);
    return card.maxCount > 1 ? '${card.title} $count' : card.title;
  }

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final colors = look.colors;
    final scale = HostFrameInfo.maybeOf(context)?.scale ?? 1.0;
    final cost = card.cost;
    final detail = card.detail;
    final why = card.enabled ? null : reason;
    final fill = picked
        ? Color.alphaBlend(colors.good.withValues(alpha: _pickedTintAlpha), colors.paper)
        : colors.paper;
    final outline = look.sizes.outlineWidth * (picked ? 2 : 1);
    final tile = Semantics(
      button: true,
      selected: picked,
      enabled: card.enabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: localShopMinTapDp / scale, minWidth: localShopMinTapDp / scale),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: fill,
              border: Border.all(color: colors.ink, width: outline),
              borderRadius: BorderRadius.circular(ToySizes.cardCorner),
            ),
            child: Padding(
              padding: EdgeInsets.all(isCompact ? ToySizes.space8 : ToySizes.space12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _title,
                    style: localShopStyle(context, isCompact ? ToyType.frame.body : ToyType.frame.button, colors.ink),
                  ),
                  if (why != null)
                    Text(
                      why,
                      key: const Key('localShopReason'),
                      style: localShopStyle(context, isCompact ? ToyType.frameSmall : ToyType.frame.body, colors.ink),
                    ),
                  // Compact: one second line only, so the picked card (its title already carries the cost) has none.
                  if (cost != null && !(isCompact && (why != null || picked)))
                    Text(
                      '$cost ${ShopText.currency}',
                      style: localShopStyle(context, isCompact ? ToyType.frameSmall : ToyType.frame.body, colors.ink),
                    ),
                  if (detail != null && !isCompact)
                    Text(detail, style: localShopStyle(context, ToyType.frame.body, colors.inkSoft)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return card.enabled ? tile : Opacity(opacity: _disabledOpacity, child: tile);
  }
}
