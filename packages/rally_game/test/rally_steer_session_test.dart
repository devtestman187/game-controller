import 'package:connection/connection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol/protocol.dart';
import 'package:rally_game/rally_game.dart';

// A road so wide that no test car touches a wall.
final RallyTrack wideRoad = RallyTrack(
  id: 'wide',
  waypoints: RallyTrack.loopA.waypoints,
  items: const [],
  corners: const [],
  rabbitProgress: 0,
  roadWidth: 100,
);

// The sim runs at 60 Hz, so one advance of this length is one sim step.
const Duration simStep = Duration(microseconds: 16667);

GamepadState pad(int dx) => GamepadState.fromInput(InputStateMessage(seq: 1, dx: dx));

GamePlayer phoneA() => const GamePlayer(id: 'a', number: 1, nickname: 'Phone a');

/// One phone car on a wide road, moved one sim step at a time by the test.
final class Race {
  Race() {
    host.setPlayer(phoneA());
    host.setGamepad('a', pad(0));
    session = RallySession(host: host, slots: const [RallySlot('a', SlotKind.phone)], track: wideRoad);
  }

  int _nowMs = 0;
  Duration _elapsed = Duration.zero;
  late final MemoryGameHost host = MemoryGameHost(now: () => _nowMs);
  late final RallySession session;

  bool get drifting => session.sim.cars['a']!.drifting;

  /// Advances [n] sim steps on the host clock.
  void step([int n = 1]) {
    for (var i = 0; i < n; i++) {
      _elapsed += simStep;
      _nowMs = _elapsed.inMilliseconds;
      session.advance(_elapsed);
    }
  }

  /// Runs past the 3 s countdown with the phone pad at rest.
  void countdown() {
    step(220);
    expect(session.view.phase, RallyPhase.racing);
  }

  /// Holds the pad to the right until the car drifts (10 s guard).
  void driftOn() {
    var guard = 0;
    while (!drifting && guard++ < 600) {
      host.setGamepad('a', pad(1));
      step();
    }
    expect(drifting, isTrue);
  }

  /// Lets the pad go for [n] sim steps.
  void release(int n) {
    for (var i = 0; i < n; i++) {
      host.setGamepad('a', pad(0));
      step();
    }
  }
}

void main() {
  test('a release under 60 ms keeps a drift alive through the session', () {
    final race = Race()..countdown();
    race.driftOn();
    race.release(2); // 33 ms of sim time
    expect(race.drifting, isTrue);
    race.session.dispose();
  });

  test('a release of 60 ms or more ends the drift through the session', () {
    final race = Race()..countdown();
    race.driftOn();
    race.release(5); // 83 ms of sim time
    expect(race.drifting, isFalse);
    race.session.dispose();
  });

  test('a player who leaves and rejoins starts with an empty steer buffer', () {
    final race = Race()..countdown();
    race.driftOn();
    race.host.removePlayer('a');
    race.step(2); // 33 ms away, then back with the pad at rest
    race.host.setPlayer(phoneA());
    race.host.setGamepad('a', pad(0));
    race.step();
    expect(race.drifting, isFalse);
    race.session.dispose();
  });
}
