import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

import 'rally_test_util.dart';

void main() {
  final track = trackWith(const []);
  final ids = ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h'];

  // Slot 0 is first, slot 1 second, and so on (or the reverse).
  RallySim lineUp(int n, {bool reversed = false}) {
    final sim = RallySim(track: track, playerIds: ids.take(n).toList(), help: SteeringHelp.off);
    for (var i = 0; i < n; i++) {
      place(sim.cars[ids[i]]!, track, 2.0 + (reversed ? i : n - i) * 0.6);
    }
    return sim;
  }

  test('the back half is places ceil(N/2)+1 to N, for N = 2..8', () {
    const expected = {
      2: ['b'],
      3: ['c'],
      4: ['c', 'd'],
      5: ['d', 'e'],
      6: ['d', 'e', 'f'],
      7: ['e', 'f', 'g'],
      8: ['e', 'f', 'g', 'h'],
    };
    for (final entry in expected.entries) {
      expect(lineUp(entry.key).backHalfIds(), entry.value, reason: 'N = ${entry.key}');
    }
  });

  test('places follow the race distance, not the slot', () {
    final sim = lineUp(4, reversed: true);
    expect(sim.placeOrder(), ['d', 'c', 'b', 'a']);
    expect(sim.backHalfIds(), ['b', 'a']);
  });

  test('a distance tie goes to more bolts, as the ranking shows it', () {
    final sim = RallySim(track: track, playerIds: ['a', 'b'], help: SteeringHelp.off);
    place(sim.cars['a']!, track, 4);
    place(sim.cars['b']!, track, 4);
    sim.cars['b']!.bolts = 3;
    expect(sim.ranking().map((p) => p.id), ['b', 'a']);
    expect(sim.backHalfIds(), ['a']);
  });

  test('a finished car ranks ahead of a farther car still running, and the back half agrees', () {
    final sim = RallySim(track: track, playerIds: ['a', 'b'], help: SteeringHelp.off);
    place(sim.cars['a']!, track, 9);
    place(sim.cars['b']!, track, 4);
    sim.finishTicks['b'] = 50;
    expect(sim.ranking().map((p) => p.id), ['b', 'a']);
    expect(sim.backHalfIds(), ['a']);
  });

  test('a lone car has no back half', () {
    expect(lineUp(1).backHalfIds(), isEmpty);
  });

  test('laps completed count toward the distance', () {
    final sim = lineUp(2);
    sim.cars['b']!.lapsCompleted = 1;
    expect(sim.placeOrder(), ['b', 'a']);
    expect(sim.backHalfIds(), ['a']);
  });

  test('the back half charges a drift 1.25x: tier 1 comes before 0.5 s', () {
    final sim = RallySim(track: track, playerIds: ['a', 'b'], help: SteeringHelp.off);
    place(sim.cars['a']!, track, 4);
    place(sim.cars['b']!, track, 2);
    expect(sim.backHalfIds(), ['b']);
    var guard = 0;
    while (!sim.cars['a']!.drifting && guard++ < 200) {
      sim.step(1 / 60, {'a': Steer.right, 'b': Steer.right});
    }
    expect(sim.cars['a']!.drifting && sim.cars['b']!.drifting, isTrue);
    for (var i = 0; i < 25; i++) {
      sim.step(1 / 60, {'a': Steer.right, 'b': Steer.right});
    }
    // 25 steps is 0.4167 s of drift: 0.5208 s charged for the back half.
    expect(sim.cars['a']!.driftTier, 0);
    expect(sim.cars['b']!.driftTier, 1);
    expect(sim.cars['b']!.driftSeconds, closeTo(1.25 * sim.cars['a']!.driftSeconds, 1e-9));
  });

  test('the back half sees the shield from farther away', () {
    final withShield = trackWith([const RallyItemSpec(RallyItemKind.shield, 6)]);
    RallySim race() => RallySim(track: withShield, playerIds: ['a', 'b'], help: SteeringHelp.off);

    final back = race();
    place(back.cars['a']!, withShield, 10);
    place(back.cars['b']!, withShield, 6, 0.6);
    back.step(0.01, {});
    expect(back.cars['b']!.hasShield, isTrue);

    final front = race();
    place(front.cars['a']!, withShield, 6, 0.6);
    place(front.cars['b']!, withShield, 2);
    front.step(0.01, {});
    expect(front.cars['a']!.hasShield, isFalse);
  });
}
