import 'package:connection/connection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol/protocol.dart';
import 'package:rally_game/rally_game.dart';

/// A host that counts each status sent to each player.
final class CountingHost extends MemoryGameHost {
  CountingHost() : super(now: () => 0);

  final sent = <String, List<StatusMessage>>{};

  @override
  void setStatus(String playerId, StatusMessage status) {
    (sent[playerId] ??= []).add(status);
    super.setStatus(playerId, status);
  }
}

RallyCarView car({
  String id = 'a',
  int place = 1,
  int lap = 0,
  int bolts = 0,
  bool shield = false,
  double charge = 0,
}) => RallyCarView(
  id: id,
  x: 0,
  y: 0,
  heading: 0,
  speed: 0,
  driftTier: 0,
  boostRemaining: 0,
  progress: 0,
  lap: lap,
  bolts: bolts,
  hasShield: shield,
  place: place,
  driftCharge: charge,
);

RallyView viewOf(List<RallyCarView> cars, {int laps = 5, double lastCall = 0}) =>
    RallyView(track: RallyTrack.loopA, time: 0, cars: cars, laps: laps, lastCallRemaining: lastCall);

String readout(int place, int lap, int bolts) {
  final c = car(place: place, lap: lap, bolts: bolts);
  return RallySession.statusFor(viewOf([c]), c).text!;
}

GamepadState pad(int dx) => GamepadState.fromInput(InputStateMessage(seq: 1, dx: dx));

void main() {
  group('readout text', () {
    test('8th, Lap 5/5 reads "8th Lap 5/5" and the bolts ride in a bolt badge', () {
      expect(readout(8, 4, 12), '8th Lap 5/5');
      final c = car(place: 8, lap: 4, bolts: 12);
      final badge = RallySession.statusFor(viewOf([c]), c).badge!;
      expect(badge.icon, StatusIcon.bolt);
      expect(badge.count, 12);
    });

    test('the ordinals 1st, 2nd, 3rd and 11th, with lap 1 of 5 counted from 0 laps done', () {
      expect(readout(1, 0, 0), '1st Lap 1/5');
      expect(readout(2, 0, 0), '2nd Lap 1/5');
      expect(readout(3, 0, 0), '3rd Lap 1/5');
      expect(readout(11, 0, 0), '11th Lap 1/5');
    });

    test('zero bolts still carry a badge with count 0', () {
      final c = car();
      expect(RallySession.statusFor(viewOf([c]), c).badge!.count, 0);
    });

    test('the longest readout fits the status text limit', () {
      expect(readout(8, 4, 12).length, lessThanOrEqualTo(StatusMessage.maxTextLength));
    });
  });

  group('progress and ticks', () {
    test('progress is the drift charge, with one tick at tier 1 (0.3 s of 1.2 s) and none at tier 2', () {
      final c = car(charge: 0.5);
      final s = RallySession.statusFor(viewOf([c]), c);
      expect(s.progress, 0.5);
      expect(s.ticks.length, 1);
      expect(s.ticks.single, closeTo(0.3 / 1.2, 0.01));
    });

    test('the tier-1 tick follows the Drift choice: 0.25 s, 0.3 s and 0.5 s of 1.2 s', () {
      final c = car(charge: 0.5);
      final ticks = {DriftTiming.quick: 0.25 / 1.2, DriftTiming.normal: 0.3 / 1.2, DriftTiming.slow: 0.5 / 1.2};
      for (final entry in ticks.entries) {
        final s = RallySession.statusFor(viewOf([c]), c, drift: entry.key);
        expect(s.ticks.single, closeTo(entry.value, 0.01), reason: entry.key.name);
      }
    });

    test('no drift means an empty bar', () {
      final c = car();
      expect(RallySession.statusFor(viewOf([c]), c).progress, 0);
    });
  });

  group('shield shape', () {
    test('a sky-blue circle only while the car has a shield', () {
      final on = car(shield: true);
      final shape = RallySession.statusFor(viewOf([on]), on).shape;
      expect(shape?.circle, isTrue);
      expect(shape?.color, 0xFF7CC8F8);

      final off = car();
      expect(RallySession.statusFor(viewOf([off]), off).shape, isNull);
    });
  });

  group('warning', () {
    test('the bar warns during the last call only', () {
      final c = car();
      expect(RallySession.statusFor(viewOf([c], lastCall: 5), c).warning, isTrue);
      expect(RallySession.statusFor(viewOf([c]), c).warning, isFalse);
    });
  });

  group('sending through the host', () {
    test('a session sends each phone car its status and nothing more while the countdown holds the cars', () {
      final host = CountingHost();
      host
        ..setPlayer(const GamePlayer(id: 'a', number: 1, nickname: 'Phone a'))
        ..setPlayer(const GamePlayer(id: 'b', number: 2, nickname: 'Phone b'))
        ..setGamepad('a', pad(0))
        ..setGamepad('b', pad(0));
      final session = RallySession(
        host: host,
        slots: [const RallySlot('a', SlotKind.phone), const RallySlot('b', SlotKind.phone)],
      );
      var elapsed = Duration.zero;
      void frame() {
        elapsed += const Duration(milliseconds: 16);
        session.advance(elapsed);
      }

      for (var i = 0; i < 5; i++) {
        frame();
      }
      expect(host.statuses.keys, containsAll(['a', 'b']));
      final before = host.sent['a']!.length;
      for (var i = 0; i < 100; i++) {
        frame();
      }
      expect(session.view.phase, RallyPhase.countdown);
      expect(host.sent['a']!.length, before);
      expect(host.sent['b']!.length, host.sent['a']!.length);
      session.dispose();
    });

    test('a session on Slow Drift reaches its sim and sends the tier-1 tick at 0.5 s of 1.2 s', () {
      final host = CountingHost();
      host
        ..setPlayer(const GamePlayer(id: 'a', number: 1, nickname: 'Phone a'))
        ..setGamepad('a', pad(0));
      final session = RallySession(host: host, slots: [const RallySlot('a', SlotKind.phone)], drift: DriftTiming.slow);
      expect(session.sim.drift, DriftTiming.slow);
      var elapsed = Duration.zero;
      for (var i = 0; i < 5; i++) {
        elapsed += const Duration(milliseconds: 16);
        session.advance(elapsed);
      }
      expect(host.sent['a']!.last.ticks.single, closeTo(0.5 / 1.2, 0.01));
    });

    test('a changing status is sent at most 10 times in any second of sim time, and the newest gets there', () {
      final host = CountingHost();
      final sender = StatusSender(host);
      int sends() => host.sent['a']?.length ?? 0;
      final sendTimes = <int>[];

      void offer(int ms, String text) {
        final before = sends();
        sender.offer('a', StatusMessage(text: text), ms);
        if (sends() > before) sendTimes.add(ms);
      }

      // A new text every 16 ms of sim time for 3 s, then the same newest text until it lands.
      for (var ms = 0; ms <= 3000; ms += 16) {
        offer(ms, 'T${ms ~/ 16}');
      }
      for (var ms = 3008; ms <= 3200; ms += 16) {
        offer(ms, 'T187');
      }
      expect(sends(), greaterThan(10));
      expect(host.sent['a']!.last.text, 'T187');
      for (var start = 0; start + 1000 <= 3200; start += 16) {
        final inWindow = sendTimes.where((t) => t >= start && t < start + 1000).length;
        expect(inWindow, lessThanOrEqualTo(10), reason: 'window starting at $start ms');
      }
    });

    test('an unchanged status is not sent again', () {
      final host = CountingHost();
      final sender = StatusSender(host);
      for (var ms = 0; ms <= 2000; ms += 100) {
        sender.offer('a', StatusMessage(text: '1st Lap 1/5 0'), ms);
      }
      expect(host.sent['a']!.length, 1);
    });

    test(
      'the final readout reaches each phone when race over turns true, even if it changes inside the 100 ms throttle',
      () {
        const step = Duration(microseconds: 16667);
        var elapsed = Duration.zero;
        final host = CountingHost();
        host
          ..setPlayer(const GamePlayer(id: 'a', number: 1, nickname: 'Phone a'))
          ..setPlayer(const GamePlayer(id: 'b', number: 2, nickname: 'Phone b'))
          ..setGamepad('a', pad(1))
          ..setGamepad('b', pad(1));
        // A 30 s race (150 s hard stop at 0.2 scale), so the cars are cut off by the timer.
        final session = RallySession(
          host: host,
          slots: [const RallySlot('a', SlotKind.phone), const RallySlot('b', SlotKind.phone)],
          track: RallyTrack(
            id: 'wide',
            waypoints: RallyTrack.loopA.waypoints,
            items: const [],
            corners: const [],
            rabbitProgress: 0,
            roadWidth: 100,
          ),
          timerScale: 0.2,
        );
        void advance() {
          elapsed += step;
          session.advance(elapsed);
        }

        // The 3 s countdown, then both pads held right so the drift charges keep changing.
        for (var i = 0; i < 220; i++) {
          advance();
        }
        var guard = 0;
        while (!session.sim.raceOver && guard++ < 3000) {
          host
            ..setGamepad('a', pad(1))
            ..setGamepad('b', pad(1));
          advance();
        }
        expect(session.sim.raceOver, isTrue);

        // Each phone's last status is its car's readout at race over, checked against literal ordinals.
        const ordinals = {1: '1st', 2: '2nd'};
        for (final id in ['a', 'b']) {
          final car = session.view.cars.singleWhere((c) => c.id == id);
          final last = host.sent[id]!.last;
          expect(last.text, '${ordinals[car.place]} Lap ${car.lap + 1}/5', reason: 'phone $id');
          expect(last.badge!.count, car.bolts, reason: 'phone $id bolts');
          expect(last.progress, closeTo(car.driftCharge, 1e-9), reason: 'phone $id drift charge');
        }
        session.dispose();
      },
    );
  });
}
