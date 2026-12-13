import 'dart:math' as math;

import 'package:rally_game/rally_game.dart';

/// A copy of loop_a with only the given items. The id differs, so the seed does too.
RallyTrack trackWith(List<RallyItemSpec> items, {double rabbitProgress = 33.3}) => RallyTrack(
  id: 't',
  waypoints: RallyTrack.loopA.waypoints,
  items: items,
  corners: const [],
  rabbitProgress: rabbitProgress,
);

/// "min/median/max" of [xs] to two decimals, for one summary line of test output.
String spread(List<double> xs) {
  final s = [...xs]..sort();
  final n = s.length;
  final median = n.isOdd ? s[n ~/ 2] : (s[n ~/ 2 - 1] + s[n ~/ 2]) / 2;
  return '${s.first.toStringAsFixed(2)}/${median.toStringAsFixed(2)}/${s.last.toStringAsFixed(2)}';
}

/// Puts [car] on the road at [progress] with [lateral] offset (positive is to the
/// right of the heading), pointing along the road.
void place(RallyCar car, RallyTrack track, double progress, [double lateral = 0, double turn = 0]) {
  final p = track.pointAt(progress);
  final t = track.tangentAt(progress);
  car.x = p.dx - t.dy * lateral;
  car.y = p.dy + t.dx * lateral;
  car.heading = math.atan2(t.dy, t.dx) + turn;
}

/// A scripted driver: steers toward the centerline [lookahead] tiles ahead of
/// the car. Same car state in, same steer out.
Steer lineSteer(RallyCar car, RallyTrack track, {double lookahead = 1.2, double deadband = 0.08}) {
  final here = track.nearestProgress(car.x, car.y);
  final target = track.pointAt(here + lookahead);
  var error = (math.atan2(target.dy - car.y, target.dx - car.x) - car.heading) % (2 * math.pi);
  if (error > math.pi) error -= 2 * math.pi;
  if (error > deadband) return Steer.right;
  if (error < -deadband) return Steer.left;
  return Steer.none;
}

/// The line-follower's steering for every car in [sim] except those in [skip].
Map<String, Steer> followAll(RallySim sim, {Set<String> skip = const {}}) => {
  for (final c in sim.cars.values)
    if (!skip.contains(c.id)) c.id: lineSteer(c, sim.track),
};
