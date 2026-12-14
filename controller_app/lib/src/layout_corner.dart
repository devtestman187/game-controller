import 'dart:math';
import 'dart:ui';

import 'layout.dart';

/// The floating corner (topbar1): Pause and the three dots, each 50 by 50, 6 apart, 4 px from the top and 8 px from the
/// right of the screen. The pad is laid out in the whole screen now, and these two helpers keep it clear of the corner.
const cornerTopPx = 4.0;
const cornerRightPx = 8.0;
const cornerButtonPx = 50.0;
const cornerGapPx = 6.0;

/// Both buttons and the gap between them: the corner's width while Pause shows.
const cornerGroupWidthPx = 2 * cornerButtonPx + cornerGapPx;

/// The smallest window the controller lays itself out in, tall: the pad's 250 plus the 52 the top bar took. The floor
/// stays where it was (no phone that shows "make the window bigger" starts showing the pad); a map screen, which had no
/// bar, keeps [minBodyHeight].
const minWindowHeightPx = minBodyHeight + 52;

/// The clear space kept between the corner and the pad's squares, and between the corner and RB.
const _padClearPx = 2.0;
const _shoulderClearPx = 8.0;

/// The corner's rectangle in a screen of [box]: both buttons, or the dots alone when [pause] is false.
Rect cornerRect(Size box, {bool pause = true}) {
  final width = pause ? cornerGroupWidthPx : cornerButtonPx;
  return Rect.fromLTWH(box.width - cornerRightPx - width, cornerTopPx, width, cornerButtonPx);
}

/// [padLayout] for a screen with the corner on it. Where a square's top lies above the corner's bottom plus 2 px (56),
/// both thumb areas start at 56 instead, so the squares move down and keep their size. Nothing else moves.
PadLayout padLayoutClear(Size body, {double mm = phonePxPerMm}) {
  final base = padLayout(body, mm: mm);
  const lowest = cornerTopPx + cornerButtonPx + _padClearPx;
  if (min(base.dpad.top, base.faceButtons.top) >= lowest) return base;
  final boxWidth = min((body.width - 150) / 2, maxThumbBoxWidthMm * mm);
  final left = Rect.fromLTRB(base.leftArea.left, lowest, base.leftArea.right, base.leftArea.bottom);
  final right = Rect.fromLTRB(body.width - boxWidth + 8, lowest, body.width - 24, body.height - 16);
  Rect square(Rect area) {
    final side = max(0.0, min(area.width, area.height));
    return Rect.fromCenter(center: area.center, width: side, height: side);
  }

  return PadLayout(
    leftArea: left,
    dpad: square(left),
    faceButtons: square(right),
    select: base.select,
    start: base.start,
    summary: base.summary,
  );
}

/// The halves pad split onto the two sides of a landscape screen (the host phone's race): the left half stays in the left
/// thumb's area at the left edge, the right half goes to the right edge, the same size and the same margin mirrored. Both
/// start under the corner. Null on a screen that is not landscape, where the halves stay side by side.
({Rect left, Rect right})? halvesSplitPads(Size box, {double mm = phonePxPerMm}) {
  if (box.width <= box.height) return null;
  final area = padLayoutClear(box, mm: mm).leftArea;
  const lowest = cornerTopPx + cornerButtonPx + _padClearPx;
  final top = max(area.top, lowest);
  final middle = area.center.dx;
  return (
    left: Rect.fromLTRB(area.left, top, middle, area.bottom),
    right: Rect.fromLTRB(box.width - middle, top, box.width - area.left, area.bottom),
  );
}

/// [stickLayout] for a screen with the corner on it: RB, which sits in the corner's row, ends 8 px before Pause.
StickLayout stickLayoutClear(Size body, {double mm = phonePxPerMm, double buttonSize = 0.75}) {
  final base = stickLayout(body, mm: mm, buttonSize: buttonSize);
  final corner = cornerRect(body);
  final overlapsRow = base.rb.top < corner.bottom + _padClearPx && base.rb.bottom > corner.top;
  final room = corner.left - _shoulderClearPx;
  if (!overlapsRow || base.rb.right <= room) return base;
  return StickLayout(
    lb: base.lb,
    rb: base.rb.shift(Offset(room - base.rb.right, 0)),
    leftStick: base.leftStick,
    dpad: base.dpad,
    select: base.select,
    start: base.start,
    faceButtons: base.faceButtons,
    rightStick: base.rightStick,
    leftZone: base.leftZone,
    rightZone: base.rightZone,
    faceButtonScale: base.faceButtonScale,
  );
}
