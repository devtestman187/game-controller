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

/// The part of the screen the car may be seen in. Portrait (pads along the bottom): the full width, below the
/// readouts that sit in the top half and above the pads and readouts that sit in the bottom half. Landscape (a pad
/// under each thumb, tall enough that nothing is left above them): the column between the left pads and the right
/// ones, down to the bottom edge, still below the readouts in the top half. The roomier of the two wins. Rects are
/// in the screen's px.
Rect rallyFreeArea(Size size, List<Rect> padRects, List<Rect> hudRects) {
  var top = 0.0;
  var bottom = size.height;
  var left = 0.0;
  var right = size.width;
  // A pad is in the lower half or, for the app's pad rects, at least a quarter of the screen tall; a rect up high is a
  // readout, however tall: a readout from [hudRects] only ever lowers the top.
  final readouts = <Rect>[];
  for (final (r, isPad) in [for (final r in padRects) (r, true), for (final r in hudRects) (r, false)]) {
    if (r.isEmpty) continue;
    if (r.center.dy > size.height / 2 || (isPad && r.height >= size.height / 4)) {
      bottom = math.min(bottom, r.top);
      if (r.center.dx < size.width / 2) {
        left = math.max(left, r.right);
      } else {
        right = math.min(right, r.left);
      }
    } else {
      readouts.add(r);
      top = math.max(top, r.bottom);
    }
  }
  final band = Rect.fromLTRB(0, top, size.width, math.max(top, bottom));
  right = math.max(left, right);
  // The column only has to clear the readouts that stand over it.
  var columnTop = 0.0;
  for (final r in readouts) {
    if (r.right > left && r.left < right) columnTop = math.max(columnTop, r.bottom);
  }
  final column = Rect.fromLTRB(left, columnTop, right, size.height);
  // Only a landscape screen has the column (a portrait phone keeps its band over the pads); the roomier one wins.
  if (size.width > size.height && column.width * column.height > band.width * band.height) return column;
  return band;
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
