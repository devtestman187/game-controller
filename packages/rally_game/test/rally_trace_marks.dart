/// The things a step did that [RallySim.lastEvents] does not say, worked out
/// from each car's state before and after it.
library;

import 'package:rally_game/rally_game.dart';

/// What [marksOfStep] needs to remember from before a step.
class CarBefore {
  CarBefore(RallySim sim, RallyCar car)
    : bolts = car.bolts,
      shield = car.hasShield,
      slow = sim.items.of(car.id).slowRemaining,
      taken = sim.items.of(car.id).takenItems,
      tier = car.driftTier,
      laps = car.lapsCompleted,
      finished = car.finished;

  final int bolts;
  final bool shield;
  final double slow;
  final Set<int> taken;
  final int tier;
  final int laps;
  final bool finished;
}

/// The state to compare a step against, by car id, plus whether the last call
/// was already running.
({Map<String, CarBefore> cars, bool lastCall}) snapshotCars(RallySim sim) =>
    (cars: {for (final car in sim.cars.values) car.id: CarBefore(sim, car)}, lastCall: sim.lastCallRemaining > 0);

/// The marks of the step just taken, as (car id, name).
List<(String, String)> marksOfStep(RallySim sim, ({Map<String, CarBefore> cars, bool lastCall}) before) => [
  if (!before.lastCall && sim.lastCallRemaining > 0) ('', 'lastCallStart'),
  for (final car in sim.cars.values)
    for (final name in _carMarks(sim, car, before.cars[car.id]!)) (car.id, name),
];

List<String> _carMarks(RallySim sim, RallyCar car, CarBefore was) {
  final events = sim.lastEvents[car.id] ?? const <RallyCarEvent>[];
  final tierUp = events.contains(RallyCarEvent.driftTier1) || events.contains(RallyCarEvent.driftTier2);
  return [
    if (car.bolts > was.bolts) 'bolt',
    if (car.hasShield && !was.shield) 'shield',
    if (!car.hasShield && was.shield) 'shieldPop',
    ..._slowMarks(sim, car, was),
    if (events.contains(RallyCarEvent.releaseBoost)) 'boost${was.tier}',
    if (tierUp && car.driftChargeFactor > 1) 'catchUp',
    if (car.lapsCompleted > was.laps) 'lap',
    if (car.finished && !was.finished) 'finish',
  ];
}

// Which hazard slowed the car: a new cone in the taken list, a puddle by its
// own length, anything else is the rabbit.
List<String> _slowMarks(RallySim sim, RallyCar car, CarBefore was) {
  final item = sim.items.of(car.id);
  final newCone = item.takenItems.difference(was.taken).any((i) => sim.track.items[i].kind == RallyItemKind.cone);
  final slowed = item.slowRemaining > was.slow;
  final puddle = slowed && item.slowRemaining == RallyRules.puddleSeconds;
  return [
    if (newCone && slowed) 'cone',
    if (puddle) 'puddle',
    if (slowed && !newCone && !puddle && sim.items.rabbit.activeAt(sim.time)) 'rabbit',
  ];
}
