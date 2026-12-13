import 'dart:math' as math;

import 'package:connection/connection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol/protocol.dart';
import 'package:rally_game/rally_game.dart';

import 'rally_test_util.dart';

// The same loop with a road so wide that no test car touches a wall.
final RallyTrack wideRoad = RallyTrack(
  id: 'wide',
  waypoints: RallyTrack.loopA.waypoints,
  items: const [],
  corners: const [],
  rabbitProgress: 0,
  roadWidth: 100,
);

GamepadState pad(int dx) => GamepadState.fromInput(InputStateMessage(seq: 1, dx: dx));

/// A race on a host clock and a session, both moved by the test.
final class Race {
  Race({
    RallyTrack? track,
    List<RallySlot> slots = const [RallySlot('a', SlotKind.phone)],
    Map<String, RallyInputSource> sources = const {},
  }) {
    for (var i = 0; i < slots.length; i++) {
      host.setPlayer(GamePlayer(id: slots[i].id, number: i + 1, nickname: 'Phone ${slots[i].id}'));
      host.setGamepad(slots[i].id, pad(0));
    }
    session = RallySession(host: host, slots: slots, track: track, sources: sources);
  }

  int _nowMs = 0;
  Duration _elapsed = Duration.zero;
  late final MemoryGameHost host = MemoryGameHost(now: () => _nowMs);
  late final RallySession session;

  /// One drawn frame of [ms] on the host clock.
  void frame([int ms = 16]) {
    _nowMs += ms;
    _elapsed += Duration(milliseconds: ms);
    session.advance(_elapsed);
  }

  /// Runs past the 3 s countdown with the phone pads at rest.
  void countdown() {
    for (var ms = 0; ms < 3600; ms += 16) {
      frame();
    }
    expect(session.view.phase, RallyPhase.racing);
  }

  /// Holds the phone pad at [dx] and frames until [done] or a 10 s guard.
  void holdUntil(int dx, bool Function() done) {
    var guard = 0;
    while (!done() && guard++ < 600) {
      host.setGamepad('a', pad(dx));
      frame();
    }
  }
}

List<HapticEvent> phoneHaptics(MemoryGameHost host, String id) => [
  for (final (playerId, event) in host.haptics)
    if (playerId == id) event.event,
];

void main() {
  test('a drift reaching tier 1 sends a tick to the phone', () {
    final race = Race(track: wideRoad)..countdown();
    race.holdUntil(1, () => race.session.view.cars.single.driftTier >= 1);
    expect(race.session.view.cars.single.driftTier, 1);
    expect(phoneHaptics(race.host, 'a'), [HapticEvent.tick]);
    race.session.dispose();
  });

  test('a drift reaching tier 2 sends a snap after the tick', () {
    final race = Race(track: wideRoad)..countdown();
    race.holdUntil(1, () => race.session.view.cars.single.driftTier >= 2);
    expect(race.session.view.cars.single.driftTier, 2);
    expect(phoneHaptics(race.host, 'a'), [HapticEvent.tick, HapticEvent.snap]);
    race.session.dispose();
  });

  test('releasing a tier-1 drift sends a success', () {
    final race = Race(track: wideRoad)..countdown();
    race.holdUntil(1, () => race.session.view.cars.single.driftTier >= 1);
    race.holdUntil(0, () => race.session.sim.lastEvents['a']?.contains(RallyCarEvent.releaseBoost) ?? false);
    expect(phoneHaptics(race.host, 'a'), [HapticEvent.tick, HapticEvent.success]);
    race.session.dispose();
  });

  test('a wall bump sends a hit to the phone', () {
    final race = Race()..countdown();
    race.session.sim.cars['a']!.x += 500;
    race.holdUntil(0, () => race.session.sim.lastEvents['a']?.contains(RallyCarEvent.wallBump) ?? false);
    expect(race.session.sim.lastEvents['a'], contains(RallyCarEvent.wallBump));
    expect(phoneHaptics(race.host, 'a'), [HapticEvent.hit]);
    race.session.dispose();
  });

  test('a pad entered sends a rumble to the phone', () {
    final track = trackWith([const RallyItemSpec(RallyItemKind.pad, 5)]);
    final race = Race(track: track)..countdown();
    place(race.session.sim.cars['a']!, race.session.sim.track, 5);
    race.holdUntil(0, () => race.session.sim.lastEvents['a']?.contains(RallyCarEvent.padBoost) ?? false);
    expect(race.session.sim.lastEvents['a'], contains(RallyCarEvent.padBoost));
    expect(phoneHaptics(race.host, 'a'), [HapticEvent.rumble]);
    race.session.dispose();
  });

  test('a CPU car that bumps a wall sends no haptic', () {
    final race = Race(slots: const [RallySlot('a', SlotKind.phone), RallySlot('b', SlotKind.cpu)])..countdown();
    race.session.sim.cars['b']!.x += 500;
    race.holdUntil(0, () => race.session.sim.lastEvents['b']?.contains(RallyCarEvent.wallBump) ?? false);
    expect(race.session.sim.lastEvents['b'], contains(RallyCarEvent.wallBump));
    expect(phoneHaptics(race.host, 'b'), isEmpty);
    race.session.dispose();
  });

  test('a scripted source that bumps a wall sends no haptic', () {
    final race = Race(
      slots: const [RallySlot('a', SlotKind.phone), RallySlot('b', SlotKind.phone)],
      sources: {
        'b': ScriptedSource.steps([(0.0, Steer.none)]),
      },
    )..countdown();
    race.session.sim.cars['b']!.x += 500;
    race.holdUntil(0, () => race.session.sim.lastEvents['b']?.contains(RallyCarEvent.wallBump) ?? false);
    expect(race.session.sim.lastEvents['b'], contains(RallyCarEvent.wallBump));
    expect(phoneHaptics(race.host, 'b'), isEmpty);
    race.session.dispose();
  });

  test('a car held against a wall for 60 steps sends one hit for the contact', () {
    final race = Race()..countdown();
    final sim = race.session.sim;
    // On the top straight, 1.5 tiles right of the centerline (the road is 1
    // tile either side), with the nose pointing at the right-hand wall.
    place(sim.cars['a']!, sim.track, sim.track.nearestProgress(4.4, 1.7), 1.5, math.pi / 2);
    var contactSteps = 0;
    for (var i = 0; i < 60; i++) {
      race.host.setGamepad('a', pad(0));
      race.frame();
      if (sim.lastEvents['a']?.contains(RallyCarEvent.wallBump) ?? false) contactSteps++;
    }
    expect(contactSteps, greaterThan(1));
    expect(phoneHaptics(race.host, 'a').where((h) => h == HapticEvent.hit), hasLength(1));
    race.session.dispose();
  });

  test('a car that leaves the wall and bumps again sends a second hit', () {
    final race = Race()..countdown();
    final sim = race.session.sim;
    sim.cars['a']!.x += 500;
    for (var i = 0; i < 60; i++) {
      race.host.setGamepad('a', pad(0));
      race.frame();
    }
    place(sim.cars['a']!, sim.track, 0);
    for (var i = 0; i < 10; i++) {
      race.host.setGamepad('a', pad(0));
      race.frame();
      expect(sim.lastEvents['a'] ?? const <RallyCarEvent>[], isNot(contains(RallyCarEvent.wallBump)));
    }
    sim.cars['a']!.x += 500;
    for (var i = 0; i < 10; i++) {
      race.host.setGamepad('a', pad(0));
      race.frame();
    }
    expect(phoneHaptics(race.host, 'a').where((h) => h == HapticEvent.hit), hasLength(2));
    race.session.dispose();
  });
}
