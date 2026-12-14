/// The Wind-Up Rally follow camera for a phone's own view: pure geometry. From the screen, the free
/// area above the pads and readouts and the own car, it gives a [RallyStage]. The board stays
/// isometric (no rotation).
library;

import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import 'rally_stage.dart';

/// How far the camera's anchor is below the top of the free area, in tiles of screen height. Every
/// phone shows the same world distance from the anchor to the top edge. 2 tiles puts a 390x844
/// phone with its pads at about 1.35x the scale the whole-board fit gives a 1280x800 tablet.
const rallyCameraRiseTiles = 2.0;

/// Where the anchor sits in the free area, as a share of its height from the top: the lower middle.
const rallyCameraAnchorShare = 0.62;

/// How far ahead of the car, in tiles along its heading, the camera looks.
const rallyCameraAheadTiles = 0.8;

/// How fast the camera closes on its target, per second (the share left after t seconds is
/// e^(-rate t)).
const rallyCameraEaseRate = 5.0;

/// The part of the screen the car may be seen in: the full width, below the readouts that sit in the
/// top half and above the pads and readouts that sit in the bottom half. Rects are in the screen's px.
Rect rallyFreeArea(Size size, List<Rect> padRects, List<Rect> hudRects) {
  var top = 0.0;
  var bottom = size.height;
  for (final r in [...padRects, ...hudRects]) {
    if (r.isEmpty) continue;
    if (r.center.dy > size.height / 2) {
      bottom = math.min(bottom, r.top);
    } else {
      top = math.max(top, r.bottom);
    }
  }
  return Rect.fromLTRB(0, top, size.width, math.max(top, bottom));
}

/// The tile point the camera aims at for a car at [x], [y] heading [heading]: a little ahead of it.
Offset rallyCameraTarget(double x, double y, double heading) =>
    Offset(x + math.cos(heading) * rallyCameraAheadTiles, y + math.sin(heading) * rallyCameraAheadTiles);

/// Moves [current] toward [target] over [dt] seconds. A pure step on time: two steps of dt equal one
/// of 2 dt, so a skipped frame makes no jump, and it never overshoots. No time or less leaves it.
Offset rallyCameraEase(Offset current, Offset target, double dt) {
  if (!(dt > 0)) return current;
  final share = 1 - math.exp(-rallyCameraEaseRate * dt);
  return current + (target - current) * share;
}

/// The stage that puts the tile point [focus] at the anchor of [free] (its middle, [rallyCameraAnchorShare]
/// of the way down) at the scale where the anchor is [rallyCameraRiseTiles] tiles of height below
/// the top edge.
RallyStage rallyCameraStage(Size size, Rect free, Offset focus) {
  final anchor = Offset(free.center.dx, free.top + free.height * rallyCameraAnchorShare);
  final unit = free.height * rallyCameraAnchorShare / (rallyCameraRiseTiles * rallyTileUnits);
  final at = RallyStage.placed(size, unit: unit, origin: Offset.zero).project(focus.dx, focus.dy);
  return RallyStage.placed(size, unit: unit, origin: anchor - at);
}
