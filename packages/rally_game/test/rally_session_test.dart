import 'package:connection/connection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol/protocol.dart';
import 'package:rally_game/rally_game.dart';

import 'rally_test_util.dart';

/// The host clock and the Ticker's elapsed time, both moved by the test.
final class Clock {
  int nowMs = 0;
  Duration elapsed = Duration.zero;
  late final MemoryGameHost host = MemoryGameHost(now: () => nowMs);

  /// One drawn frame, [ms] after the last.
  void frame(RallySession session, int ms) {
    nowMs += ms;
    elapsed += Duration(milliseconds: ms);
    session.advance(elapsed);
  }
}

GamepadState pad(int dx) => GamepadState.fromInput(InputStateMessage(seq: 1, dx: dx));

Clock clockWith(List<String> ids) {
  final clock = Clock();
  for (var i = 0; i < ids.length; i++) {
    clock.host.setPlayer(GamePlayer(id: ids[i], number: i + 1, nickname: 'Phone ${ids[i]}'));
  }
  return clock;
}

void main() {
  test('PhoneSource maps dx -1, 0 and 1 to left, none and right', () {
    var dx = 0;
    final source = PhoneSource((id) => pad(dx));
    final view = RallySim(track: RallyTrack.loopA, playerIds: ['a']).view;
    dx = -1;
    expect(source.steerFor('a', view), Steer.left);
    dx = 0;
    expect(source.steerFor('a', view), Steer.none);
    dx = 1;
    expect(source.steerFor('a', view), Steer.right);
  });

  test('the countdown holds the cars for 3 seconds, then they drive', () {
    final clock = clockWith(['a']);
    clock.host.setGamepad('a', pad(0));
    final session = RallySession(host: clock.host, slots: [const RallySlot('a', SlotKind.phone)]);
    final start = session.view.cars.single;
    var ms = 0;
    while (ms < 2900) {
      clock.frame(session, 16);
      ms += 16;
    }
    expect(session.view.phase, RallyPhase.countdown);
    expect(session.view.cars.single.x, start.x);
    expect(session.view.cars.single.y, start.y);
    while (ms < 3600) {
      clock.frame(session, 16);
      ms += 16;
    }
    expect(session.view.phase, RallyPhase.racing);
    final moved = session.view.cars.single;
    expect(moved.x != start.x || moved.y != start.y, isTrue);
    session.dispose();
  });

  test('the speed setting reaches the sim: cars cruise at 1.4 x 1.5 tiles a second', () {
    final clock = clockWith(['a']);
    clock.host.setGamepad('a', pad(0));
    final session = RallySession(host: clock.host, slots: [const RallySlot('a', SlotKind.phone)], speed: 1.5);
    expect(session.sim.speed, 1.5);
    var ms = 0;
    while (ms < 3300) {
      clock.frame(session, 16);
      ms += 16;
    }
    expect(session.view.phase, RallyPhase.racing);
    expect(session.view.cars.single.speed, closeTo(2.1, 1e-9));
    session.dispose();
  });

  test('without a speed setting the sim runs at speed 1', () {
    final clock = clockWith(['a']);
    final session = RallySession(host: clock.host, slots: [const RallySlot('a', SlotKind.phone)]);
    expect(session.sim.speed, 1.0);
    session.dispose();
  });

  test('the car size setting reaches the sim, and defaults to 1', () {
    final clock = clockWith(['a']);
    final small = RallySession(host: clock.host, slots: [const RallySlot('a', SlotKind.phone)], carSize: 0.5);
    expect(small.sim.carSize, 0.5);
    expect(small.view.carSize, 0.5);
    small.dispose();
    final usual = RallySession(host: clock.host, slots: [const RallySlot('a', SlotKind.phone)]);
    expect(usual.sim.carSize, 1.0);
    usual.dispose();
  });

  test('a phone held on the line goes around one full lap', () {
    final clock = clockWith(['a']);
    final session = RallySession(host: clock.host, slots: [const RallySlot('a', SlotKind.phone)]);
    var frames = 0;
    while (session.view.cars.single.lap < 1 && frames < 4000) {
      final car = session.sim.cars['a']!;
      final steer = lineSteer(car, session.sim.track);
      clock.host.setGamepad('a', pad(steer.sign));
      clock.frame(session, 16);
      frames++;
    }
    expect(session.view.cars.single.lap, 1);
    session.dispose();
  });

  test('a ScriptedSource drives one player while another is on the phone', () {
    final clock = clockWith(['a', 'b']);
    clock.host
      ..setGamepad('a', pad(0))
      ..setGamepad('b', pad(0));
    final session = RallySession(
      host: clock.host,
      slots: [const RallySlot('a', SlotKind.phone), const RallySlot('b', SlotKind.phone)],
      sources: {
        'b': ScriptedSource.steps([(0.0, Steer.right)]),
      },
    );
    final before = session.view.cars.firstWhere((c) => c.id == 'b').heading;
    for (var i = 0; i < 400; i++) {
      clock.frame(session, 16);
    }
    final a = session.view.cars.firstWhere((c) => c.id == 'a');
    final b = session.view.cars.firstWhere((c) => c.id == 'b');
    // The phone player held nothing; the scripted one turned right.
    expect(b.heading, isNot(before));
    expect(b.heading, isNot(a.heading));
    session.dispose();
  });

  test('ScriptedSource steps switch at their times', () {
    final source = ScriptedSource.steps([(0.0, Steer.left), (2.0, Steer.right)]);
    RallyView at(double time) => RallyView(track: RallyTrack.loopA, time: time, cars: const []);
    expect(source.steerFor('a', at(1.0)), Steer.left);
    expect(source.steerFor('a', at(2.5)), Steer.right);
  });

  test('a CPU slot gets Steer.none and still appears in the ranking', () {
    final clock = clockWith(['a']);
    clock.host.setGamepad('a', pad(0));
    final slots = [const RallySlot('a', SlotKind.phone), const RallySlot('cpu1', SlotKind.cpu)];
    final session = RallySession(host: clock.host, slots: slots);
    for (var i = 0; i < 600; i++) {
      clock.frame(session, 16);
    }
    // A reference race that is never steered at all: the CPU car must match it.
    final reference = RallySim(track: RallyTrack.loopA, slots: slots, countdown: true);
    for (var i = 0; i < session.stepCount; i++) {
      reference.step(session.settings.simStepS, const {});
    }
    final cpu = session.view.cars.firstWhere((c) => c.id == 'cpu1');
    final expected = reference.view.cars.firstWhere((c) => c.id == 'cpu1');
    expect(session.stepCount, greaterThan(400));
    expect(cpu.x, closeTo(expected.x, 1e-9));
    expect(cpu.y, closeTo(expected.y, 1e-9));
    expect(cpu.heading, closeTo(expected.heading, 1e-9));
    expect(session.sim.ranking().map((p) => p.id), containsAll(['a', 'cpu1']));
    session.dispose();
  });

  test('the layout offers halves then the D-pad, starts on halves and hides every button except Start', () {
    final back = GameLayoutMessage.fromPayload(rallyLayout.toPayload());
    expect(back.modes, ['halves', 'dpad']);
    expect(back.defaultMode, 'halves');
    expect(back.hidden, {
      ControllerButton.a,
      ControllerButton.b,
      ControllerButton.x,
      ControllerButton.y,
      ControllerButton.select,
      ControllerButton.lb,
      ControllerButton.rb,
    });
    expect(back.hidden.contains(ControllerButton.start), isFalse);
  });

  test('a session without laps races the normal 5 laps', () {
    final clock = clockWith(['a']);
    final session = RallySession(host: clock.host, slots: [const RallySlot('a', SlotKind.phone)]);
    expect(session.sim.laps, 5);
    session.dispose();
  });

  test('the snapshot is the rally frame of the view, with every car, and it round trips', () {
    final clock = clockWith(['a', 'b']);
    final session = RallySession(
      host: clock.host,
      slots: [const RallySlot('a', SlotKind.phone), const RallySlot('b', SlotKind.phone)],
    );
    for (var i = 0; i < 20; i++) {
      clock.frame(session, 16);
    }
    final snapshot = session.snapshot();
    expect(snapshot, isA<RallyFrame>());
    final json = snapshot.toJson();
    expect((json['cars']! as List).length, 2);
    expect(json['v'], 1);
    expect(json['track'], RallyTrack.loopA.id);
    expect(RallyFrame.fromJson(json), snapshot);
    session.dispose();
  });

  test('every phone gets the layout once', () {
    final clock = clockWith(['a']);
    final session = RallySession(host: clock.host, slots: [const RallySlot('a', SlotKind.phone)]);
    clock.frame(session, 16);
    clock.frame(session, 16);
    expect(clock.host.layouts['a']?.modes, ['halves', 'dpad']);
    session.dispose();
  });

  test('a phone that leaves mid-race keeps its car racing under Strong help and it finishes with a place', () {
    final clock = clockWith(['a', 'b']);
    clock.host
      ..setGamepad('a', pad(0))
      ..setGamepad('b', pad(0));
    final session = RallySession(
      host: clock.host,
      slots: [const RallySlot('a', SlotKind.phone), const RallySlot('b', SlotKind.phone)],
      laps: 1,
      help: SteeringHelp.strong,
    );
    var frames = 0;
    while (session.view.phase != RallyPhase.racing && frames < 400) {
      clock.frame(session, 16);
      frames++;
    }
    expect(session.view.phase, RallyPhase.racing);
    for (var i = 0; i < 60; i++) {
      final steer = lineSteer(session.sim.cars['b']!, session.sim.track);
      clock.host.setGamepad('b', pad(steer.sign));
      clock.frame(session, 16);
    }
    clock.host.removePlayer('a');
    frames = 0;
    while (!session.sim.cars['a']!.finished && frames < 8000) {
      final steer = lineSteer(session.sim.cars['b']!, session.sim.track);
      clock.host.setGamepad('b', pad(steer.sign));
      clock.frame(session, 16);
      frames++;
    }
    expect(session.sim.isDropped('a'), isTrue);
    expect(session.sim.cars['a']!.finished, isTrue);
    final places = {for (final c in session.view.cars) c.id: c.place};
    expect(places.values.toSet(), {1, 2});
    expect(session.view.cars.firstWhere((c) => c.id == 'a').dropped, isTrue);

    // A rejoin with the same id stays dropped for this race.
    clock.host.setPlayer(const GamePlayer(id: 'a', number: 1, nickname: 'Phone a'));
    clock.frame(session, 16);
    expect(session.sim.isDropped('a'), isTrue);
    session.dispose();
  });
}
