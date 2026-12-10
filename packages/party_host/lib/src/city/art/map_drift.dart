/// The slow camera drift the title screen and the lobby share: the map is drawn a little larger than its room and
/// moved in a loop, so it seems to float. The drift is only a translation of the finished map, so the static image the
/// map caches is never redrawn for it.
library;

import 'dart:math' as math;
import 'dart:ui' show Offset, Size;

/// The camera drift's loop, in seconds, and how far the map moves as a share of the room.
const mapDriftSeconds = 60.0;
const mapDriftShare = 0.05;

/// How much larger than its room the canvas is drawn, so the drift never shows its edge.
const mapCanvasOversize = 1 + 2 * 0.06;

/// How many times the map is zoomed past a cover fit of its room (the title's and the lobby's zoom). At this zoom the
/// whole board shows: the four corner districts stay inside the frame at every drift extreme, and only the outer edge
/// of the diamond is cropped. Past about 1.21 the north-east and south-west districts would leave the frame sideways.
const mapCoverZoom = 1.2;

/// Where the map stands [seconds] into the drift in a room of [size]; [Offset.zero] for [calm] (reduced motion).
Offset mapDriftOffset({required double seconds, required Size size, required bool calm}) {
  if (calm) return Offset.zero;
  final turn = 2 * math.pi * seconds / mapDriftSeconds;
  return Offset(math.sin(turn) * mapDriftShare * size.width, math.sin(turn + 1.3) * mapDriftShare * size.height);
}
