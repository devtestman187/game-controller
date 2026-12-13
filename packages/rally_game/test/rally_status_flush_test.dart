import 'package:connection/connection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol/protocol.dart';
import 'package:rally_game/rally_game.dart';

void main() {
  group('StatusSender.flush', () {
    test('a change held back by the 100 ms throttle reaches the host when flushed', () {
      final host = MemoryGameHost(now: () => 0);
      final sender = StatusSender(host);
      sender.offer('a', StatusMessage(text: 'A'), 0);
      sender.offer('a', StatusMessage(text: 'B'), 50);
      for (var i = 0; i < 5; i++) {
        sender.offer('a', StatusMessage(text: 'B'), 50);
      }
      // The change to B is inside the throttle window, so only A has been sent.
      expect(host.statuses['a']!.text, 'A');

      sender.flush('a');
      expect(host.statuses['a']!.text, 'B');
    });

    test('flush sends nothing when the latest offered status is already the one sent', () {
      final host = MemoryGameHost(now: () => 0);
      final sender = StatusSender(host);
      sender.offer('a', StatusMessage(text: 'A'), 0);
      sender.flush('a');
      expect(host.statuses['a']!.text, 'A');
    });
  });

  group('RallySession race-over flush', () {
    // A road so wide that the test car never touches a wall.
    final wideRoad = RallyTrack(
      id: 'wide',
      waypoints: RallyTrack.loopA.waypoints,
      items: const [],
      corners: const [],
      rabbitProgress: 0,
      roadWidth: 100,
    );

    test('a drift change inside the 100 ms throttle window at race over still reaches the phone', () {
      // Each hold start, one sim step apart, moves the drift sends against the
      // race-over step; the cases from 1 to 5 steps later put the last change
      // 17 to 83 ms after the previous send.
      for (var i = 0; i < 6; i++) {
        const timerScale = 0.2;
        var nowMs = 0;
        var elapsed = Duration.zero;
        final host = MemoryGameHost(now: () => nowMs);
        host
          ..setPlayer(const GamePlayer(id: 'a', number: 1, nickname: 'Phone a'))
          ..setGamepad('a', GamepadState.fromInput(InputStateMessage(seq: 1)));
        final session = RallySession(
          host: host,
          slots: const [RallySlot('a', SlotKind.phone)],
          track: wideRoad,
          timerScale: timerScale,
        );

        void step() {
          elapsed += const Duration(microseconds: 16667);
          nowMs = elapsed.inMilliseconds;
          session.advance(elapsed);
        }

        // Hold still until about 0.6 s of sim time before the hard stop (150 s at
        // this scale, 3 s countdown), then hold right: the drift charge climbs
        // every step up to the race-over step, so that last change sits inside
        // the window after the previous send.
        final holdFrom = 150 * timerScale + 2.4 + i / 60;
        var guard = 0;
        while (session.view.time < holdFrom && guard++ < 20000) {
          step();
        }
        guard = 0;
        while (!session.sim.raceOver && guard++ < 3000) {
          host.setGamepad('a', GamepadState.fromInput(InputStateMessage(seq: 1, dx: 1)));
          step();
        }
        expect(session.sim.raceOver, isTrue, reason: 'hold offset case $i');

        final finalCar = session.view.cars.single;
        final readout = host.statuses['a']!;
        // The readout is rounded to hundredths, so it is within half a step of the car's charge.
        expect(readout.progress, closeTo(finalCar.driftCharge, 0.005 + 1e-9), reason: 'hold offset case $i');
        session.dispose();
      }
    });
  });
}
