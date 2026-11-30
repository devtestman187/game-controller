import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:toy_look/toy_look.dart';

import '../text/shop_text.dart';
import 'local_shop_card.dart';

/// The token's share of a cell's width: the mockup's token radius is 0.24 of a tile, so its width is 0.48.
const _tokenShare = 0.48;

/// The stud's share of a cell's width.
const _studShare = 0.3;

/// The planned tiles' gold fill strength over the tray, so the gold reads as "would be built" without hiding the tile.
const _plannedAlpha = 0.45;

/// The length of one dash and of one gap in a dashed outline, in frame px.
const _dashPx = 5.0;

/// The width of a dashed outline's stroke, in frame px.
const _dashStrokePx = 2.0;

/// How many points the Plaza's star has, and the inner radius's share of the outer.
const _starPoints = 5;
const _starInnerShare = 0.45;

/// The height of a cell, in frame px.
const _cellHeightPx = 28.0;

/// The gap between two cells, in frame px.
const _cellGapPx = 4.0;

/// A flat strip of a player's road to the Plaza (M17 flow4b s3): [roadLength] cells, the last the Plaza.
///
/// Built tiles are cream with a stud in [ownerColor], unbuilt tiles are a dashed tray, the Plaza carries a star and
/// the token stands on cell [tokenIndex]. A "Free" pill sits over the next tile the token can drive onto when it is
/// built; with [plannedTiles] above 0 the tiles that pick would build are gold and an "Up to here" pill marks the last.
class LocalRoadStrip extends StatelessWidget {
  /// Creates the strip of [roadLength] cells with [builtTiles] built, [tokenIndex] under the token and
  /// [plannedTiles] more tiles gold.
  const LocalRoadStrip({
    super.key,
    required this.builtTiles,
    required this.roadLength,
    required this.tokenIndex,
    required this.plannedTiles,
    required this.ownerColor,
    required this.tokenColor,
  });

  /// How many tiles from the start are built; the Plaza (the last cell) is never counted here.
  final int builtTiles;

  /// How many cells the strip has, the Plaza included.
  final int roadLength;

  /// The cell the token stands on.
  final int tokenIndex;

  /// How many unbuilt tiles the picked build would lay, 0 when Build is not picked.
  final int plannedTiles;

  /// The color of the stud on a built tile: the road owner's.
  final Color ownerColor;

  /// The color of the token.
  final Color tokenColor;

  /// The cell after the token when it is built, else null: the tile the token drives onto for free.
  int? get _freeIndex {
    final next = tokenIndex + 1;
    return next < builtTiles && next < roadLength - 1 ? next : null;
  }

  /// The last cell the pick would build, or null when nothing is planned.
  int? get _lastPlannedIndex {
    final last = math.min(builtTiles + plannedTiles, roadLength - 1) - 1;
    return plannedTiles > 0 && last >= builtTiles ? last : null;
  }

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    // A compact panel keeps only the cells: the heading and pills do not fit its height.
    final isCompact = LocalShopCompactScope.of(context);
    final free = isCompact ? null : _freeIndex;
    final planned = isCompact ? null : _lastPlannedIndex;
    return Column(
      key: const Key('localRoadStrip'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!isCompact)
          Text(ShopText.yourRoad, style: localShopStyle(context, ToyType.frame.body, look.colors.onBackground)),
        if (free != null)
          _PillRow(
            key: const Key('localRoadFree'),
            index: free,
            count: roadLength,
            label: ShopText.roadFree,
            fill: look.colors.good,
          ),
        if (planned != null)
          _PillRow(
            key: const Key('localRoadUpToHere'),
            index: planned,
            count: roadLength,
            label: ShopText.roadUpToHere,
            fill: look.colors.star,
          ),
        SizedBox(
          height: _cellHeightPx,
          child: Row(
            children: [
              for (var i = 0; i < roadLength; i++) ...[
                if (i > 0) const SizedBox(width: _cellGapPx),
                Expanded(
                  child: _Cell(
                    key: Key('localRoadCell-$i'),
                    isBuilt: i < builtTiles && i < roadLength - 1,
                    isPlaza: i == roadLength - 1,
                    isPlanned: i >= builtTiles && i < builtTiles + plannedTiles && i < roadLength - 1,
                    token: i == tokenIndex ? tokenColor : null,
                    ownerColor: ownerColor,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// A pill over cell [index] of [count], kept inside the strip's width at the ends.
class _PillRow extends StatelessWidget {
  const _PillRow({super.key, required this.index, required this.count, required this.label, required this.fill});

  final int index;
  final int count;
  final String label;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    // The cell's centre as an alignment across the row: -1 is the left edge, 1 the right.
    final x = (2 * index + 1) / count - 1;
    return Align(
      alignment: Alignment(x, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: ToySizes.space8),
        decoration: BoxDecoration(
          color: fill,
          border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
          borderRadius: BorderRadius.circular(ToySizes.cardCorner),
        ),
        child: Text(label, style: localShopStyle(context, ToyType.frame.body, look.colors.ink)),
      ),
    );
  }
}

/// One cell: a built tile, a planned tile, an unbuilt tile or the Plaza, with the token when [token] is set.
class _Cell extends StatelessWidget {
  const _Cell({
    super.key,
    required this.isBuilt,
    required this.isPlaza,
    required this.isPlanned,
    required this.token,
    required this.ownerColor,
  });

  final bool isBuilt;
  final bool isPlaza;
  final bool isPlanned;
  final Color? token;
  final Color ownerColor;

  @override
  Widget build(BuildContext context) {
    final colors = ToyLookScope.of(context).colors;
    final isCream = isBuilt || isPlaza;
    final base = isCream ? colors.paper : colors.tray;
    final fill = isPlanned ? Color.alphaBlend(colors.star.withValues(alpha: _plannedAlpha), base) : base;
    final dash = isPlanned ? colors.star : colors.inkSoft;
    return CustomPaint(
      painter: isCream ? null : _DashedOutline(color: dash),
      child: DecoratedBox(
        decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(ToySizes.space8)),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return Stack(
              alignment: Alignment.center,
              children: [
                if (isBuilt) _Dot(size: width * _studShare, color: ownerColor),
                if (isPlaza) CustomPaint(size: Size.square(width * _tokenShare), painter: _StarPainter(colors.star)),
                if (token != null) _Dot(size: width * _tokenShare, color: token!),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A filled circle of [size] and [color].
class _Dot extends StatelessWidget {
  const _Dot({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// A dashed rounded outline around the cell.
class _DashedOutline extends CustomPainter {
  const _DashedOutline({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _dashStrokePx;
    final outline = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(ToySizes.space8)));
    for (final metric in outline.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += 2 * _dashPx) {
        canvas.drawPath(metric.extractPath(at, at + _dashPx), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedOutline old) => old.color != color;
}

/// A filled star: the Plaza's mark.
class _StarPainter extends CustomPainter {
  const _StarPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = size.width / 2;
    final centre = size.center(Offset.zero);
    final path = Path();
    for (var i = 0; i < 2 * _starPoints; i++) {
      final radius = i.isEven ? outer : outer * _starInnerShare;
      final angle = -math.pi / 2 + i * math.pi / _starPoints;
      final point = centre + Offset(math.cos(angle), math.sin(angle)) * radius;
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    canvas.drawPath(path..close(), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.color != color;
}
