import 'dart:math';
import 'dart:ui';

import 'gyro.dart' show PadMode;
import 'layout.dart';
import 'layout_corner.dart';

/// The status pill's room (topbar1 pill slice): the badge and the game's status in one capsule at the top center, between
/// the pad squares, with the same top as the floating buttons. These are the numbers its pictures were drawn with
/// (topbar-mockups P1), and the geometry the pill, the round strip and their tests share.

/// The pill's height; the corner buttons are 50 high at the same top.
const pillHeightPx = 42.0;

/// A badge alone: a 42 by 42 capsule.
const pillBadgeOnlyPx = 42.0;

/// The widest pill a game's status makes: a shape, 24 characters of text and a bar (the longest text a game may send).
const pillWidestPx = 272.2;

/// The pill keeps this far from the round strip and from the corner buttons.
const pillSideGapPx = 8.0;

/// The pill keeps this far from a pad control that stands in its row (a shoulder button in Sticks).
const pillPadClearPx = 6.0;

/// The pill keeps this far from the left thumb area's edge (the area is a region, and at 640 wide the pill's drawn gap is
/// the one the pictures have, about 1 px).
const pillAreaClearPx = 1.0;

/// The pill's content never needs less than the badge, the shape and a few letters: below this the status is dropped and
/// the badge stays.
const pillStatusMinPx = 110.0;

/// A pill narrower than this is the short form: the bar is cut to the width of the text, as the owner picked for the
/// 640-wide Sticks pill (P1s-host-sticks-alt-640).
const pillShortBelowPx = 200.0;

/// The round strip: 12 from the left edge, at most 300 wide, and never narrower than its round and its clock need.
const stripLeftPx = 12.0;
const stripMaxPx = 300.0;
const stripMinPx = 175.0;

/// How wide the pill may grow on [box] in [mode] (the body the pad is laid out in, so the whole screen). It is the
/// narrowest of: the widest pill a game can make; the room before the corner buttons (both, as Pause shows over a game);
/// the room that leaves the round strip its [stripMinPx]; and the room between the pad controls that stand in the pill's
/// row (Sticks' shoulder buttons). Never under a badge alone.
double pillMaxWidth(Size box, {required PadMode mode, double mm = phonePxPerMm, double buttonSize = 0.75}) {
  final centre = box.width / 2;
  var half = pillWidestPx / 2;
  half = min(half, cornerRect(box).left - pillSideGapPx - centre);
  half = min(half, centre - (stripLeftPx + stripMinPx + pillSideGapPx));
  const bottom = cornerTopPx + pillHeightPx + pillPadClearPx;
  for (final (bounds, clear) in _padBounds(box, mode, mm, buttonSize)) {
    if (bounds.bottom <= cornerTopPx || bounds.top >= bottom) continue;
    final near = bounds.left >= centre
        ? bounds.left - centre
        : bounds.right <= centre
        ? centre - bounds.right
        : 0.0;
    half = min(half, near - clear);
  }
  return max(pillBadgeOnlyPx, 2 * half);
}

/// The round strip's width when the pill is [pillWidth] wide (0 for no pill): up to 300, ending 8 before the pill.
double stripWidth(Size box, {required double pillWidth}) =>
    min(stripMaxPx, box.width / 2 - pillWidth / 2 - pillSideGapPx - stripLeftPx);

/// The pad's controls as rectangles, in the layout [mode] has on [box], each with the room the pill keeps from it. The
/// thumb area on the left (the gyro tilt view's place) is a region, not a drawn control: it only has to stay uncovered.
Iterable<(Rect, double)> _padBounds(Size box, PadMode mode, double mm, double buttonSize) {
  if (mode == PadMode.sticks) {
    return stickLayoutClear(box, mm: mm, buttonSize: buttonSize).controls.values.map((c) => (c.bounds, pillPadClearPx));
  }
  final layout = padLayoutClear(box, mm: mm);
  return [...layout.controls.values.map((c) => (c.bounds, pillPadClearPx)), (layout.leftArea, pillAreaClearPx)];
}
