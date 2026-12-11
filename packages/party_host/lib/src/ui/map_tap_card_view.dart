import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:toy_look/toy_look.dart';

import 'city_face.dart';
import 'map_shop/map_shop_text.dart';

/// The side of its target a tap card stands on.
enum TapSide { above, below, left, right }

/// Where a card stands: [side] of its target, its [rect] (the height is an estimate, see [tapCardSize]) and how far along
/// its edge the pointer sits.
typedef TapPlacement = ({TapSide side, Rect rect, double along});

/// The gap between a card and its target (the pointer's length), the margin kept to the screen's edge, and the least a
/// pointer stands in from a card's corner, in logical pixels.
const tapCardGapPx = 10.0;
const _marginPx = 8.0;
const _cornerPx = 18.0;

/// The card's width and the close button's side, in logical pixels.
const _tokenWidthPx = 200.0;
const _gateWidthPx = 290.0;
const _closePx = 48.0;
const _lineHeightPx = 22.0;

/// The size a card gets: its width is fixed and its height is estimated from its lines, so a card can be placed before it
/// is laid out. [bodyChars] is the length of a gate's one wrapping line (0 for a token's two short ones).
Size tapCardSize({required bool isGate, required int bodyChars, required double room}) {
  final width = math.min(isGate ? _gateWidthPx : _tokenWidthPx, room);
  final wrapped = isGate ? (bodyChars * 7.6 / (width - 24)).ceil().clamp(1, 5) : 2;
  return Size(width, 40 + wrapped * _lineHeightPx + 14);
}

/// Where a card of [card] size stands in [area] for a target covering [target]: above it, else left, right, below, kept
/// [_marginPx] inside [area] and off every rect of [keepClear] and off the target. When no side is clear the one that
/// covers least is used.
TapPlacement placeTapCard({
  required Size area,
  required Size card,
  required Rect target,
  required List<Rect> keepClear,
}) {
  final bounds = (Offset.zero & area).deflate(_marginPx);
  double across(double centre, double lo, double hi, double size) =>
      (centre - size / 2).clamp(lo, math.max(lo, hi - size));
  final candidates = <TapSide, Offset>{
    TapSide.above: Offset(
      across(target.center.dx, bounds.left, bounds.right, card.width),
      target.top - tapCardGapPx - card.height,
    ),
    TapSide.left: Offset(
      target.left - tapCardGapPx - card.width,
      across(target.center.dy, bounds.top, bounds.bottom, card.height),
    ),
    TapSide.right: Offset(
      target.right + tapCardGapPx,
      across(target.center.dy, bounds.top, bounds.bottom, card.height),
    ),
    TapSide.below: Offset(
      across(target.center.dx, bounds.left, bounds.right, card.width),
      target.bottom + tapCardGapPx,
    ),
  };
  double covered(Rect rect) {
    var sum = 0.0;
    for (final other in [target, ...keepClear]) {
      final cut = rect.intersect(other);
      if (cut.width > 0 && cut.height > 0) sum += cut.width * cut.height;
    }
    final inside = rect.intersect(bounds);
    return sum + (rect.width * rect.height - math.max(0, inside.width) * math.max(0, inside.height));
  }

  TapPlacement? best;
  var bestScore = double.infinity;
  for (final MapEntry(key: side, value: at) in candidates.entries) {
    final rect = at & card;
    final score = covered(rect);
    if (score < bestScore) {
      bestScore = score;
      final vertical = side == TapSide.above || side == TapSide.below;
      final along = vertical
          ? (target.center.dx - rect.left).clamp(_cornerPx, card.width - _cornerPx)
          : (target.center.dy - rect.top).clamp(_cornerPx, card.height - _cornerPx);
      best = (side: side, rect: rect, along: along.toDouble());
    }
    if (score == 0) break;
  }
  final chosen = best!; // clamped into the area when no side was clear
  final moved = chosen.rect.shift(
    Offset(
      chosen.rect.left < bounds.left ? bounds.left - chosen.rect.left : math.min(0, bounds.right - chosen.rect.right),
      chosen.rect.top < bounds.top ? bounds.top - chosen.rect.top : math.min(0, bounds.bottom - chosen.rect.bottom),
    ),
  );
  return (side: chosen.side, rect: moved, along: chosen.along);
}

/// A player shown as a face inline on a card line: the seat and the name (the face's semantics label).
typedef TapFace = ({int seat, String name});

/// The words on each side of an inline face.
typedef TapAround = ({String before, String after});

/// What a token card says: a colored dot and the name (or the player's face), "2nd, 4 to go", and a bolt with the Bolts.
class TapCardLines {
  const TapCardLines.token({
    required this.name,
    required this.standing,
    required this.bolts,
    required this.dot,
    this.face,
  }) : title = null,
       body = null,
       titleFace = null,
       titleAround = null,
       bodyFace = null,
       bodyAround = null;

  /// A gate's card. [titleFace] and [bodyFace] stand the owner's face inside [title] and [body] at the place
  /// [titleAround] and [bodyAround] give; without them the lines are drawn as plain text.
  const TapCardLines.gate({
    required this.title,
    required this.body,
    this.titleFace,
    this.titleAround,
    this.bodyFace,
    this.bodyAround,
  }) : name = null,
       standing = null,
       bolts = null,
       dot = null,
       face = null;

  final String? name;
  final String? standing;
  final String? bolts;
  final Color? dot;

  /// A token card's player as a face; when set it stands in place of [name].
  final TapFace? face;
  final String? title;
  final String? body;
  final TapFace? titleFace;
  final TapAround? titleAround;
  final TapFace? bodyFace;
  final TapAround? bodyAround;

  bool get isGate => title != null;
  int get bodyChars => body?.length ?? 0;
}

/// A line of card text with an optional inline face between [around]'s words. Without a face it is plain text.
Widget _cardLine(
  BuildContext context, {
  required String text,
  required TapFace? face,
  required TapAround? around,
  required TextStyle style,
  int? maxLines,
}) {
  if (face == null || around == null) {
    return Text(text, style: style, maxLines: maxLines, overflow: maxLines == null ? null : TextOverflow.ellipsis);
  }
  return Text.rich(
    TextSpan(
      style: style,
      children: [
        TextSpan(text: around.before),
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: CityFace(seat: face.seat, name: face.name, size: cityFaceFramePx(context)),
        ),
        TextSpan(text: around.after),
      ],
    ),
    maxLines: maxLines,
    overflow: maxLines == null ? null : TextOverflow.ellipsis,
  );
}

/// The card: the look's paper and ink, a pointer on the [side] of its edge toward the target, [lines] at the mockup's sizes
/// and a 48 pt close button at its top right.
class TapCardView extends StatelessWidget {
  const TapCardView({super.key, required this.lines, required this.side, required this.along, required this.onClose});

  final TapCardLines lines;
  final TapSide side;
  final double along;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final title = look.type.button.copyWith(fontSize: 17, color: look.colors.ink);
    final text = look.type.body.copyWith(fontSize: 15, height: 1.4, color: look.colors.ink);
    final pointer = Positioned(
      left: switch (side) {
        TapSide.above || TapSide.below => along - tapCardGapPx / 2,
        TapSide.left => null,
        TapSide.right => -tapCardGapPx,
      },
      right: side == TapSide.left ? -tapCardGapPx : null,
      top: switch (side) {
        TapSide.below => -tapCardGapPx,
        TapSide.above => null,
        TapSide.left || TapSide.right => along - tapCardGapPx / 2,
      },
      bottom: side == TapSide.above ? -tapCardGapPx : null,
      child: _Pointer(side: side),
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        DecoratedBox(
          key: const Key('mapTapCard'),
          decoration: BoxDecoration(
            color: look.colors.paper,
            borderRadius: BorderRadius.circular(ToySizes.cardCorner),
            border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(ToySizes.space12, 0, ToySizes.space12, ToySizes.space8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 44,
                  child: Padding(
                    padding: const EdgeInsets.only(right: _closePx - ToySizes.space12),
                    child: Row(
                      children: [
                        if (lines.dot != null) ...[
                          DecoratedBox(
                            key: const Key('mapTapDot'),
                            decoration: BoxDecoration(
                              color: lines.dot,
                              shape: BoxShape.circle,
                              border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
                            ),
                            child: const SizedBox.square(dimension: 18),
                          ),
                          const SizedBox(width: ToySizes.space8),
                        ],
                        Expanded(
                          child: lines.face != null
                              ? _cardLine(
                                  context,
                                  text: lines.face!.name,
                                  face: lines.face,
                                  around: (before: '', after: ''),
                                  style: title,
                                  maxLines: 1,
                                )
                              : _cardLine(
                                  context,
                                  text: lines.name ?? lines.title!,
                                  face: lines.titleFace,
                                  around: lines.titleAround,
                                  style: title,
                                  maxLines: 1,
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (lines.isGate)
                  _cardLine(context, text: lines.body!, face: lines.bodyFace, around: lines.bodyAround, style: text)
                else ...[
                  Text(lines.standing!, style: text),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.bolt, size: 18, color: look.colors.ink),
                      const SizedBox(width: 2),
                      Text(lines.bolts!, style: text.copyWith(fontWeight: FontWeight.w800)),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        Positioned(
          top: 0,
          right: 0,
          child: GestureDetector(
            key: const Key('mapTapClose'),
            behavior: HitTestBehavior.opaque,
            onTap: onClose,
            child: SizedBox.square(
              dimension: _closePx,
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
                  ),
                  child: Icon(Icons.close, size: 20, semanticLabel: MapShopText.close, color: look.colors.ink),
                ),
              ),
            ),
          ),
        ),
        pointer,
      ],
    );
  }
}

/// The card's pointer: a small triangle on the edge facing the target, paper with an ink edge.
class _Pointer extends StatelessWidget {
  const _Pointer({required this.side});

  final TapSide side;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return IgnorePointer(
      child: CustomPaint(
        key: const Key('mapTapPointer'),
        size: const Size.square(tapCardGapPx),
        painter: _PointerPainter(side, look.colors.paper, look.colors.ink, look.sizes.outlineWidth),
      ),
    );
  }
}

class _PointerPainter extends CustomPainter {
  _PointerPainter(this.side, this.paper, this.ink, this.width);

  final TapSide side;
  final Color paper;
  final Color ink;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // The tip points away from the card: down for a card above its target, and so on.
    final (a, tip, b) = switch (side) {
      TapSide.above => (Offset.zero, Offset(w / 2, h), Offset(w, 0)),
      TapSide.below => (Offset(0, h), Offset(w / 2, 0), Offset(w, h)),
      TapSide.left => (Offset.zero, Offset(w, h / 2), Offset(0, h)),
      TapSide.right => (Offset(w, 0), Offset(0, h / 2), Offset(w, h)),
    };
    final path = Path()
      ..moveTo(a.dx, a.dy)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(b.dx, b.dy);
    canvas.drawPath(path, Paint()..color = paper);
    canvas.drawPath(
      path,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_PointerPainter old) => old.side != side || old.paper != paper || old.ink != ink;
}
