import 'dart:math' as math;

import 'rally_car.dart';
import 'rally_catchup.dart';
import 'rally_contact.dart';
import 'rally_items.dart';
import 'rally_rabbit.dart';
import 'rally_rules.dart';
import 'rally_seed.dart';
import 'rally_track.dart';
import 'rally_view.dart';
import 'steer.dart';
import 'steering_help.dart';

/// The race world: a track and its cars. Later slices add items, laps and ranking.
class RallySim {
  /// [playerIds] are in slot order: slot 0 is the front row, left lane.
  RallySim({required this.track, required List<String> playerIds, this.round = 0, this.help = SteeringHelp.light})
    : seed = rallyHash('${track.id}:$round') {
    rng = math.Random(seed);
    // The first draw from the race's rng: the rabbit's phase.
    items = RallyItems(track: track, rabbit: RallyRabbit.fromRng(rng), cars: cars);
    for (var slot = 0; slot < playerIds.length; slot++) {
      cars[playerIds[slot]] = _spawn(playerIds[slot], slot);
    }
  }

  /// Items, obstacles and the rabbit, with each car's own taken list.
  late final RallyItems items;

  /// Player ids from first place to last by race distance.
  List<String> placeOrder() => rallyPlaceOrder(cars.values, track);

  /// The back half of the field: places ceil(N/2)+1 to N, from the car in
  /// the lead to the last.
  List<String> backHalfIds() => rallyBackHalf(placeOrder());

  final RallyTrack track;

  /// The night's round number; part of the seed.
  final int round;

  /// How much the game helps cars stay on the road.
  final SteeringHelp help;

  /// Stable seed from track id and round.
  final int seed;

  /// The one seeded random source of the race.
  late final math.Random rng;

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
    final back = backHalfIds().toSet();
    for (final car in cars.values) {
      car.driftChargeFactor = rallyChargeFactor(back.contains(car.id));
      car.step(dt, steering[car.id] ?? Steer.none, track, help);
    }
    separateCars(cars.values.toList());
    time += dt;
    for (final car in cars.values) {
      items.of(car.id).update(dt, time, backHalf: back.contains(car.id));
    }
  }

  /// A read-only snapshot of what players can see.
  RallyView get view => RallyView(
    track: track,
    time: time,
    rabbitWarningRemaining: items.rabbit.warningRemainingAt(time),
    rabbitActive: items.rabbit.activeAt(time),
    cars: [
      for (final c in cars.values)
        RallyCarView(
          bolts: c.bolts,
          boltsThisLap: c.boltsThisLap,
          hasShield: c.hasShield,
          slowFactor: items.of(c.id).slowFactor,
          slowRemaining: items.of(c.id).slowRemaining,
          takenItems: (items.of(c.id).takenItems.toList()..sort()),
          id: c.id,
          x: c.x,
          y: c.y,
          heading: c.heading,
          speed: c.speed,
          driftTier: c.driftTier,
          boostRemaining: c.boostRemaining,
          progress: track.nearestProgress(c.x, c.y),
          lap: 0,
        ),
    ],
  );
}
