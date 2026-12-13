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

/// One phone car on a host clock the test moves; [host.sounds] records every sound the race plays.
final class SoundRace {
  SoundRace({int laps = 3, RallyTrack? track, List<RallySlot>? slots}) {
    final cars = slots ?? const [RallySlot('a', SlotKind.phone)];
    for (var i = 0; i < cars.length; i++) {
      if (cars[i].kind != SlotKind.phone) continue;
      host
        ..setPlayer(GamePlayer(id: cars[i].id, number: i + 1, nickname: 'Phone ${cars[i].id}'))
        ..setGamepad(cars[i].id, pad(0));
    }
    session = RallySession(host: host, slots: cars, track: track, laps: laps);
  }

  int _nowMs = 0;
  Duration _elapsed = Duration.zero;
  late final MemoryGameHost host = MemoryGameHost(now: () => _nowMs);
  late final RallySession session;

  void frame() {
    _nowMs += 16;
    _elapsed += const Duration(milliseconds: 16);
    session.advance(_elapsed);
  }

  /// Frames with the phone pad at rest until the countdown is over.
  void countdown() {
    var guard = 0;
    while (session.view.phase != RallyPhase.racing && guard++ < 600) {
      frame();
    }
  }

  /// Frames with the car steered along the line until [done] or a guard.
  void followUntil(bool Function() done, {int guard = 6000}) {
    var count = 0;
    while (!done() && count++ < guard) {
      host.setGamepad('a', pad(lineSteer(session.sim.cars['a']!, session.sim.track).sign));
      frame();
    }
  }

  int played(String name) => host.sounds.where((s) => s == name).length;
}

void main() {
  test('a fresh mount and the countdown play nothing', () {
    final race = SoundRace();
    expect(race.host.sounds, isEmpty);
    for (var i = 0; i < 100; i++) {
      race.frame();
    }
    expect(race.session.view.phase, RallyPhase.countdown);
    expect(race.host.sounds, isEmpty);
    race.session.dispose();
  });

  test('the race start plays a tick once, when the countdown ends', () {
    final race = SoundRace();
    race.countdown();
    expect(race.session.view.phase, RallyPhase.racing);
    expect(race.host.sounds, ['tick']);
    for (var i = 0; i < 20; i++) {
      race.frame();
    }
    expect(race.played('tick'), 1);
    race.session.dispose();
  });

  test('a lap completed plays a success, once per lap, and not the finish', () {
    final race = SoundRace();
    race.countdown();
    race.followUntil(() => race.session.view.cars.single.lap >= 1);
    expect(race.session.view.cars.single.lap, 1);
    expect(race.played('success'), 1);
    expect(race.played('celebration'), 0);
    race.followUntil(() => race.session.view.cars.single.lap >= 2);
    expect(race.session.view.cars.single.lap, 2);
    expect(race.played('success'), 2);
    race.session.dispose();
  });

  test('the finish plays a celebration once, however long the frames go on', () {
    final race = SoundRace(laps: 1);
    race.countdown();
    race.followUntil(() => race.session.view.raceOver);
    expect(race.session.view.raceOver, isTrue);
    expect(race.played('celebration'), 1);
    for (var i = 0; i < 60; i++) {
      race.frame();
    }
    expect(race.played('celebration'), 1);
    race.session.dispose();
  });

  test('releasing a drift boost plays a dash', () {
    final race = SoundRace(track: wideRoad);
    race.countdown();
    expect(race.played('dash'), 0);
    var guard = 0;
    while (race.session.view.cars.single.driftTier < 1 && guard++ < 600) {
      race.host.setGamepad('a', pad(1));
      race.frame();
    }
    expect(race.session.view.cars.single.driftTier, 1);
    expect(race.played('dash'), 0);
    guard = 0;
    while (!(race.session.sim.lastEvents['a']?.contains(RallyCarEvent.releaseBoost) ?? false) && guard++ < 600) {
      race.host.setGamepad('a', pad(0));
      race.frame();
    }
    expect(race.played('dash'), 1);
    race.session.dispose();
  });
}
