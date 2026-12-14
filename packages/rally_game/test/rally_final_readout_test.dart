import 'package:connection/connection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol/protocol.dart';
import 'package:rally_game/rally_game.dart';

// A road so wide that the test car never touches a wall.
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

void main() {
  test('after race over the phone shows the final readout, not one from before the last change', () {
    var nowMs = 0;
    var elapsed = Duration.zero;
    final host = MemoryGameHost(now: () => nowMs);
    host
      ..setPlayer(const GamePlayer(id: 'a', number: 1, nickname: 'Phone a'))
      ..setGamepad('a', pad(0));
    // A 30 s race (150 s hard stop at 0.2 scale): the car is cut off by the timer, not a finish.
    final session = RallySession(
      host: host,
      slots: const [RallySlot('a', SlotKind.phone)],
      track: wideRoad,
      timerScale: 0.2,
    );

    void step() {
      elapsed += simStep;
      nowMs = elapsed.inMilliseconds;
      session.advance(elapsed);
    }

    // The 3 s countdown, then hold the pad right so the car drifts and its charge keeps changing.
    for (var i = 0; i < 220; i++) {
      step();
    }
    var guard = 0;
    while (!session.sim.raceOver && guard++ < 3000) {
      host.setGamepad('a', pad(1));
      step();
    }
    expect(session.sim.raceOver, isTrue);

    final finalCar = session.view.cars.single;
    expect(finalCar.driftCharge, greaterThan(0), reason: 'the car is still drifting at race over');
    final readout = host.statuses['a']!;
    expect(readout.text, '1st Lap ${finalCar.lap + 1}/5');
    expect(readout.badge!.icon, StatusIcon.bolt);
    expect(readout.badge!.count, finalCar.bolts);
    expect(readout.progress, closeTo(finalCar.driftCharge, 1e-9));
    session.dispose();
  });
}
