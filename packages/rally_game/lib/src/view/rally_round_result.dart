import 'package:game_kit/game_kit.dart';

import '../sim/rally_sim.dart';

/// The race's result for a party night: each human in [playerIds] gets a
/// distinct, dense `place` 1..n and their pickup `bolts`.
///
/// Humans are ranked by the sim's own order (finish tick, then distance; a tie
/// goes to more bolts, then the lower slot), then re-numbered over humans only,
/// so a human behind a CPU slot gets the next human place. A car that has not
/// finished, or whose phone dropped, is ranked where it stands. A player with
/// no car is placed after every car, in [playerIds] order.
RoundResult rallyRoundResult(RallySim sim, List<String> playerIds) {
  final wanted = playerIds.toSet();
  final withCar = [
    for (final p in sim.ranking())
      if (wanted.contains(p.id)) p.id,
  ];
  final withoutCar = [
    for (final id in playerIds)
      if (!sim.cars.containsKey(id)) id,
  ];
  final order = [...withCar, ...withoutCar];
  return RoundResult(
    game: 'rally',
    winners: order.isEmpty ? const {} : {order.first},
    stats: {
      for (var i = 0; i < order.length; i++) order[i]: {'place': i + 1, 'bolts': sim.cars[order[i]]?.bolts ?? 0},
    },
  );
}
