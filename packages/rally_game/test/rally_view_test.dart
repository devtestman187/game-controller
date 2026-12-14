import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

void main() {
  RallySim sim() => RallySim(track: RallyTrack.loopA, playerIds: const ['a', 'b']);

  test('the view lists every car with the visible fields', () {
    final s = sim();
    final v = s.view;
    expect(v.track, same(RallyTrack.loopA));
    expect(v.time, 0);
    expect(v.cars.map((c) => c.id), ['a', 'b']);
    final car = s.cars['a']!;
    final c = v.cars[0];
    expect(c.x, car.x);
    expect(c.y, car.y);
    expect(c.heading, car.heading);
    expect(c.speed, car.speed);
    expect(c.driftTier, 0);
    expect(c.boostRemaining, 0);
    expect(c.lap, 0);
    // Slot 0 starts 0.5 tiles behind progress 0, i.e. 0.5 short of one full lap.
    expect(c.progress, closeTo(RallyTrack.loopA.length - 0.5, 1e-6));
  });

  test('the view follows the sim and carries the time', () {
    final s = sim();
    s.step(0.5, {'a': Steer.none});
    final v = s.view;
    expect(v.time, 0.5);
    expect(v.cars[0].y, closeTo(s.cars['a']!.y, 1e-12));
    // Slot 0 starts at (1.3, 4.2) (rally_sim_test.dart:18-19) and drives north at 1.4 tiles/s:
    // after 0.5 s it is 0.7 tiles further on, at y 3.5, still in its left lane.
    expect(v.cars[0].x, closeTo(1.3, 0.05));
    expect(v.cars[0].y, closeTo(3.5, 0.05));
  });

  test('a view is a snapshot: later steps do not change it', () {
    final s = sim();
    final before = s.view;
    final y = before.cars[0].y;
    s.step(1, {});
    expect(before.cars[0].y, y);
    expect(s.view.cars[0].y, isNot(y));
  });

  test('the view and its car list cannot be modified', () {
    final v = sim().view;
    expect(() => v.cars.add(v.cars.first), throwsUnsupportedError);
    expect(() => v.cars.removeLast(), throwsUnsupportedError);
    expect(() => v.cars.clear(), throwsUnsupportedError);
    expect(() => v.cars[0] = v.cars[1], throwsUnsupportedError);
  });

  test('car views compare by value', () {
    expect(sim().view, sim().view);
    final s = sim();
    final first = s.view;
    s.step(0.1, {});
    expect(s.view, isNot(first));
  });
}
