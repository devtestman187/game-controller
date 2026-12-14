import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

import 'rally_test_util.dart';

const dt = 1 / 30;

void main() {
  final track = RallyTrack.loopA;

  group('the race ends when every car has finished', () {
    test('a 2-car race ends on the tick the second car finishes', () {
      final sim = RallySim(track: track, playerIds: ['a', 'b'], laps: 1, help: SteeringHelp.off);
      var guard = 0;
      while (guard++ < 20000) {
        sim.step(dt, followAll(sim));
        final allDone = sim.cars.values.every((c) => c.finished);
        expect(sim.raceOver, allDone, reason: 'tick ${sim.tick}');
        if (allDone) break;
      }
      expect(sim.cars.values.every((c) => c.finished), isTrue);
      expect(sim.raceOver, isTrue);
      expect(sim.view.lastCallRemaining, 0);
    });

    test('a 1-car race ends on its finishing tick', () {
      final sim = RallySim(track: track, playerIds: ['a'], laps: 1, help: SteeringHelp.off);
      var guard = 0;
      while (guard++ < 20000) {
        sim.step(dt, followAll(sim));
        final done = sim.cars['a']!.finished;
        expect(sim.raceOver, done, reason: 'tick ${sim.tick}');
        if (done) break;
      }
      expect(sim.cars['a']!.finished, isTrue);
      expect(sim.raceOver, isTrue);
    });

    test('a race with no cars does not end on its first tick', () {
      final sim = RallySim(track: track, playerIds: const []);
      sim.step(dt, const {});
      expect(sim.cars, isEmpty);
      expect(sim.raceOver, isFalse);
    });

    test('with 1 of 2 cars still racing, the 20 s last call still runs its 20 s', () {
      final sim = RallySim(track: track, playerIds: ['a', 'b'], laps: 1, help: SteeringHelp.off);
      var guard = 0;
      while (!sim.cars['a']!.finished && guard++ < 20000) {
        sim.step(dt, followAll(sim, skip: {'b'}));
      }
      expect(sim.cars['a']!.finished, isTrue);
      expect(sim.cars['b']!.finished, isFalse);
      final finishTime = sim.finishTimes['a']!;
      guard = 0;
      while (!sim.raceOver && guard++ < 20000) {
        sim.step(dt, followAll(sim, skip: {'b'}));
      }
      expect(sim.raceOver, isTrue);
      expect(sim.cars['b']!.finished, isFalse);
      expect(sim.raceTime - finishTime, closeTo(20, 0.1));
    });
  });
}
