import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart';
import 'package:rally_game/rally_game.dart';

import 'rally_test_util.dart';

/// A sim with the given slots; [at] puts each car that far along the road.
RallySim simOf(List<RallySlot> slots, Map<String, double> at, {Map<String, int> finished = const {}}) {
  final sim = RallySim(track: RallyTrack.loopA, slots: slots);
  for (final MapEntry(:key, :value) in at.entries) {
    place(sim.cars[key]!, sim.track, value);
  }
  sim.finishTicks.addAll(finished);
  return sim;
}

List<RallySlot> humans(int n) => [for (var i = 1; i <= n; i++) RallySlot('p$i', SlotKind.phone)];

int placeOf(RoundResult r, String id) => r.stats[id]!['place']!;

void main() {
  test('the result is the rally round, with the first human as winner', () {
    final sim = simOf(humans(2), {'p1': 2, 'p2': 4});
    final result = rallyRoundResult(sim, ['p1', 'p2']);
    expect(result.game, 'rally');
    expect(result.winners, {'p2'});
    expect(result.draw, isFalse);
  });

  for (var n = 2; n <= 8; n++) {
    test('$n humans get the distinct places 1..$n', () {
      // The last human is furthest ahead, so the order is reversed.
      final at = {for (var i = 1; i <= n; i++) 'p$i': i * 1.0};
      final ids = [for (var i = 1; i <= n; i++) 'p$i'];
      final result = rallyRoundResult(simOf(humans(n), at), ids);
      expect({for (final id in ids) placeOf(result, id)}, {for (var i = 1; i <= n; i++) i});
      for (var i = 1; i <= n; i++) {
        expect(placeOf(result, 'p$i'), n - i + 1);
      }
    });
  }

  test('a human behind a CPU slot gets the next human place, not the next car place', () {
    final slots = [
      const RallySlot('p1', SlotKind.phone),
      const RallySlot('cpu1', SlotKind.cpu),
      const RallySlot('p2', SlotKind.phone),
    ];
    final sim = simOf(slots, {'p1': 6, 'cpu1': 4, 'p2': 2});
    final result = rallyRoundResult(sim, ['p1', 'p2']);
    expect(placeOf(result, 'p1'), 1);
    expect(placeOf(result, 'p2'), 2);
    expect(result.stats.containsKey('cpu1'), isFalse);
  });

  test('unfinished cars at the hard stop are placed by distance, behind finished ones', () {
    final sim = simOf(humans(3), {'p1': 6, 'p2': 2, 'p3': 4}, finished: {'p2': 900});
    final result = rallyRoundResult(sim, ['p1', 'p2', 'p3']);
    expect(
      [
        for (final id in ['p1', 'p2', 'p3']) placeOf(result, id),
      ],
      [2, 1, 3],
    );
  });

  test('a dropped phone keeps its car and its place', () {
    final sim = simOf(humans(3), {'p1': 1, 'p2': 2, 'p3': 3});
    sim.markDropped('p2');
    final result = rallyRoundResult(sim, ['p1', 'p2', 'p3']);
    expect(
      [
        for (final id in ['p1', 'p2', 'p3']) placeOf(result, id),
      ],
      [3, 2, 1],
    );
  });

  test('a player with no car is placed after all cars, in join order', () {
    final sim = simOf(humans(2), {'p1': 2, 'p2': 4});
    final result = rallyRoundResult(sim, ['late1', 'p1', 'late2', 'p2']);
    expect(placeOf(result, 'p2'), 1);
    expect(placeOf(result, 'p1'), 2);
    expect(placeOf(result, 'late1'), 3);
    expect(placeOf(result, 'late2'), 4);
    expect(result.stats['late1']!['bolts'], 0);
  });

  test('a same-tick finish is broken by bolts, then slot order', () {
    final sim = simOf(humans(3), {'p1': 5, 'p2': 5, 'p3': 5}, finished: {'p1': 700, 'p2': 700, 'p3': 700});
    sim.cars['p1']!.bolts = 2;
    sim.cars['p2']!.bolts = 4;
    sim.cars['p3']!.bolts = 4;
    final result = rallyRoundResult(sim, ['p1', 'p2', 'p3']);
    expect(placeOf(result, 'p2'), 1);
    expect(placeOf(result, 'p3'), 2);
    expect(placeOf(result, 'p1'), 3);
  });

  test('every human has a bolts stat that is the car\'s pickup bolts', () {
    final sim = simOf(humans(2), {'p1': 2, 'p2': 4});
    sim.cars['p1']!.bolts = 7;
    sim.cars['p2']!.bolts = 3;
    final result = rallyRoundResult(sim, ['p1', 'p2']);
    expect(result.stats['p1']!['bolts'], 7);
    expect(result.stats['p2']!['bolts'], 3);
  });
}
