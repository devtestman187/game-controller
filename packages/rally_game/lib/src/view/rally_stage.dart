/// The Wind-Up Rally board on a screen: the same 2:1 isometric projection as the City Rush
/// board, with Rally's 14-tile side. Pure geometry on dart:ui.
library;

import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import '../sim/rally_rules.dart';

/// Width of the design stage in units. The board is laid out on this and scaled to the screen.
const rallyStageWidth = 1920.0;

/// Height of the design stage in units.
const rallyStageHeight = 1080.0;

/// Width of one tile's diamond top in units. The diamond is 2:1, so it is half as tall.
const rallyTileUnits = 129.5;

/// Horizontal step of one tile in design units: half a tile's width, per tile of x or y.
const rallyIsoStepX = rallyTileUnits / 2;

/// Vertical step of one tile in design units: half a tile's height, per tile of x or y.
const rallyIsoStepY = rallyTileUnits / 4;

/// Divides the board's tile span into the rise from its center to its apex.
const rallyBoardRiseDivisor = 4.0;

/// The vertical center of the board in design units.
const rallyBoardCentreY = 500.0;

/// The places strip's width as a share of the box width, and the margin kept on each side of it as
/// a share of the box height.
const rallyStripWidthShare = 0.22;
const rallyHudMarginShare = 0.02;

/// The small places strip's width as a share of the box HEIGHT, so it scales with its text (which is
/// a share of the height too). It sits in the top right corner and may overlap the board and
/// scenery, but never the road or a car. ([rallyStripWidthShare] is the old wide strip, kept for
/// [rallyHudBand] and [RallyStage.fit].)
const rallyPlacesWidthOfHeight = 0.225;

/// The line height (a multiple of the font size) of the text in a strip row.
const rallyPlacesLineHeight = 1.1;

/// The gap between strip rows, as a share of the HUD margin.
const rallyPlacesRowGapOfMargin = 0.05;

/// The height of the places strip with 8 rows whose names take 2 lines, as a share of the box
/// height (8 rows of at most 7% and 7 gaps of 0.1%).
const rallyPlacesHeightOfHeight = 8 * 0.07 + 7 * rallyHudMarginShare * rallyPlacesRowGapOfMargin;

/// The places strip's rect in the box's px: the top right corner, one margin in from the edges.
Rect rallyPlacesRect(Size box) {
  final pad = box.height * rallyHudMarginShare;
  final w = box.height * rallyPlacesWidthOfHeight;
  return Rect.fromLTWH(box.width - pad - w, pad, w, box.height * rallyPlacesHeightOfHeight);
}

/// Where a child of [childSize] sits in a box of [size]: against the left, middle or right side
/// ([horizontal] -1, 0, 1) and the top (or the bottom with [fromBottom]), then slid past any of the
/// app's readouts ([hudRects], in the box's px) it would cover, keeping [gap] from the one it passed.
/// The one slide used by the HUD's layout and by the map fit.
Offset rallyClearOffset(
  Size size,
  Size childSize, {
  required int horizontal,
  required double sideInset,
  required double edgeInset,
  required double gap,
  required List<Rect> hudRects,
  bool fromBottom = false,
}) {
  final x = switch (horizontal) {
    < 0 => sideInset,
    > 0 => size.width - sideInset - childSize.width,
    _ => (size.width - childSize.width) / 2,
  };
  var y = fromBottom ? size.height - edgeInset - childSize.height : edgeInset;
  for (var i = 0; i <= hudRects.length; i++) {
    final spot = Offset(x, y) & childSize;
    final hit = hudRects.where((r) => r.overlaps(spot)).firstOrNull;
    if (hit == null) break;
    y = fromBottom ? hit.top - gap - childSize.height : hit.bottom + gap;
  }
  return Offset(x, y.clamp(0.0, math.max(0.0, size.height - childSize.height)));
}

/// The places strip's rect (8 rows, full height) in the box's px after it slides past [hudRects],
/// the same way the HUD lays it out. With no readouts it is [rallyPlacesRect].
Rect rallyPlacesSpot(Size box, List<Rect> hudRects) {
  final pad = box.height * rallyHudMarginShare;
  final childSize = Size(box.height * rallyPlacesWidthOfHeight, box.height * rallyPlacesHeightOfHeight);
  final at = rallyClearOffset(
    box,
    childSize,
    horizontal: 1,
    sideInset: pad,
    edgeInset: pad,
    gap: pad,
    hudRects: hudRects,
  );
  return at & childSize;
}

/// The width of the band down the right edge that belongs to the places strip, in the box's px:
/// the strip and the margin on both sides of it. The board is fitted into the space left of it.
double rallyHudBand(Size box) => box.width * rallyStripWidthShare + 2 * box.height * rallyHudMarginShare;

/// The bottom edge of the pill row (lap and time) in the box's px: the 2% margin, the pill (7.2% of
/// the height, with room for its text and padding) and a 2% gap. The map is fitted below it.
double rallyPillRowBottom(Size box) => box.height * (rallyHudMarginShare + 0.072 + rallyHudMarginShare);

/// The design stage scaled and centered on a screen: its scale, where its top left corner
/// lands, and the projection from tile coordinates to screen positions.
final class RallyStage {
  const RallyStage._({required this.size, required this.unit, required this.origin});

  /// Fits [content] (a rectangle in design units) into [size] below the [top] px band: the scale is
  /// the largest at which it fits the room, and it is centered there. The stage's own edges may leave
  /// the screen.
  factory RallyStage.fitBox(Size size, Rect content, {double top = 0, double right = 0}) {
    final roomH = math.max(0.0, size.height - top);
    final roomW = math.max(0.0, size.width - right);
    final unit = math.min(roomW / content.width, roomH / content.height);
    final origin = Offset(roomW / 2, top + roomH / 2) - content.center * unit;
    return RallyStage._(size: size, unit: unit, origin: origin);
  }

  /// Fits the design stage into [size], keeping its 16:9 shape and centering it. [rightBand] px
  /// along the right edge are kept free (for the places strip): the stage is fitted and centered
  /// in the space left of them.
  factory RallyStage.fit(Size size, {double rightBand = 0}) {
    final room = math.max(1.0, size.width - rightBand);
    final unit = math.min(room / rallyStageWidth, size.height / rallyStageHeight);
    final origin = Offset((room - rallyStageWidth * unit) / 2, (size.height - rallyStageHeight * unit) / 2);
    return RallyStage._(size: size, unit: unit, origin: origin);
  }

  /// A stage at a given scale and corner (the follow camera places it this way).
  const RallyStage.placed(Size size, {required double unit, required Offset origin})
    : this._(size: size, unit: unit, origin: origin);

  /// The screen size this stage was fitted to.
  final Size size;

  /// Screen pixels per design unit: the stage's scale.
  final double unit;

  /// Where the stage's top left corner lands on the screen.
  final Offset origin;

  /// The stage's rectangle on the screen.
  Rect get rect => Rect.fromLTWH(origin.dx, origin.dy, rallyStageWidth * unit, rallyStageHeight * unit);

  /// The width of one tile's diamond on the screen.
  double get tileWidth => rallyTileUnits * unit;

  /// Screen position of the point at tile coordinates [tx], [ty], raised [height] tiles.
  ///
  /// The apex of tile (0, 0) sits at the stage's center x, and [tx] runs down and to the right.
  Offset project(double tx, double ty, [double height = 0]) {
    final boardTop = rallyBoardCentreY - RallyRules.boardTiles * rallyTileUnits / rallyBoardRiseDivisor;
    final x = rallyStageWidth / 2 + (tx - ty) * rallyIsoStepX;
    final y = boardTop + (tx + ty) * rallyIsoStepY - height * rallyTileUnits;
    return origin + Offset(x, y) * unit;
  }
}
