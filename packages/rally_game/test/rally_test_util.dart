import 'dart:math' as math;

import 'package:rally_game/rally_game.dart';

/// A copy of loop_a with only the given items. The id differs, so the seed does too.
RallyTrack trackWith(List<RallyItemSpec> items, {double rabbitProgress = 25.5}) =>
    RallyTrack(id: 't', tiles: RallyTrack.loopA.tiles, items: items, corners: const [], rabbitProgress: rabbitProgress);

/// Puts [car] on the road at [progress] with [lateral] offset (positive is to the
/// right of the heading), pointing along the road.
void place(RallyCar car, RallyTrack track, double progress, [double lateral = 0, double turn = 0]) {
  final p = track.pointAt(progress);
  final t = track.tangentAt(progress);
  car.x = p.dx - t.dy * lateral;
  car.y = p.dy + t.dx * lateral;
  car.heading = math.atan2(t.dy, t.dx) + turn;
}
