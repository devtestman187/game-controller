import 'dart:math' as math;

import 'rally_car.dart';
import 'rally_rules.dart';
import 'rally_track.dart';
import 'steer.dart';

/// The race world: a track and its cars. Later slices add items, laps and ranking.
class RallySim {
  /// [playerIds] are in slot order: slot 0 is the front row, left lane.
  RallySim({required this.track, required List<String> playerIds}) {
    for (var slot = 0; slot < playerIds.length; slot++) {
      cars[playerIds[slot]] = _spawn(playerIds[slot], slot);
    }
  }

  final RallyTrack track;

  /// Cars by player id, in slot order.
  final Map<String, RallyCar> cars = {};

  /// Seconds simulated so far.
  double time = 0;

  RallyCar _spawn(String id, int slot) {
    final row = slot ~/ 2;
    final lane = slot.isEven ? -1.0 : 1.0;
    final progress = -(RallyRules.gridFirstRowTiles + row * RallyRules.gridRowSpacingTiles);
    final p = track.pointAt(progress);
    final t = track.tangentAt(progress);
    // The right of the heading is (-ty, tx).
    final lateral = lane * RallyRules.gridLaneOffsetTiles;
    return RallyCar(id: id, x: p.dx - t.dy * lateral, y: p.dy + t.dx * lateral, heading: math.atan2(t.dy, t.dx));
  }

  /// Steps every car; a player missing from [steering] gets [Steer.none].
  void step(double dt, Map<String, Steer> steering) {
    for (final car in cars.values) {
      car.step(dt, steering[car.id] ?? Steer.none, track);
    }
    time += dt;
  }
}
