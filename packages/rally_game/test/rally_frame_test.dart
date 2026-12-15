import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart';
import 'package:rally_game/rally_game.dart';

RallyCarView car(
  String id, {
  double x = 0,
  double y = 0,
  double heading = 0,
  double speed = 0,
  double boost = 0,
  double progress = 0,
  int place = 1,
}) => RallyCarView(
  id: id,
  x: x,
  y: y,
  heading: heading,
  speed: speed,
  driftTier: 0,
  boostRemaining: boost,
  progress: progress,
  lap: 0,
  place: place,
);

RallyView view(List<RallyCarView> cars, {double time = 0}) =>
    RallyView(track: RallyTrack.loopA, time: time, cars: cars);

RallyFrame frame(List<RallyCarView> cars, {double time = 0}) => RallyFrame.of(view(cars, time: time));

/// A snapshot of another kind, for the wrong-type case.
final class OtherSnapshot implements GameSnapshot {
  @override
  Map<String, Object?> toJson() => const {};

  @override
  int? get timeLeftMs => null;

  @override
  int? coinsOf(String playerId) => null;

  @override
  int? placeOf(String playerId) => null;

  @override
  GameSnapshot lerpTo(GameSnapshot next, double t) => this;
}

Map<String, Object?> frameJson() => RallyFrame.of(view([car('a', speed: 2)], time: 1)).toJson();

Map<String, Object?> carJson(Map<String, Object?> j) => (j['cars'] as List).first as Map<String, Object?>;

void expectFormatNaming(Map<String, Object?> j, String field) => expect(
  () => RallyFrame.fromJson(j),
  throwsA(isA<FormatException>().having((e) => e.message, 'message', contains(field))),
);

void main() {
  test('the version is 1 and the JSON carries it', () {
    expect(RallyFrame.version, 1);
    expect(frameJson()['v'], 1);
  });

  test('a mid-race view round-trips through JSON to an equal view', () {
    final sim = RallySim(track: RallyTrack.loopA, playerIds: const ['a', 'b']);
    for (var i = 0; i < 90; i++) {
      sim.step(1 / 30, const {'a': Steer.right, 'b': Steer.left});
    }
    final f = RallyFrame.of(sim.view);
    expect(RallyFrame.fromJson(f.toJson()).view, f.view);
  });

  test('a drifting car is written as drifting and reads back drifting', () {
    final drifting = RallyCarView(
      id: 'a',
      x: 1,
      y: 2,
      heading: 0,
      speed: 3,
      driftTier: 0,
      boostRemaining: 0,
      progress: 1,
      lap: 0,
      drifting: true,
    );
    final json = jsonDecode(jsonEncode(RallyFrame.of(view([drifting])).toJson())) as Map<String, Object?>;
    expect(carJson(json)['drifting'], true);
    expect(RallyFrame.fromJson(json).view.cars.single.drifting, isTrue);
  });

  test('a car with no drifting key in its JSON reads as not drifting', () {
    final j = frameJson();
    carJson(j).remove('drifting');
    expect(RallyFrame.fromJson(j).view.cars.single.drifting, isFalse);
  });

  test('the car size round-trips through JSON and keeps 0.5', () {
    final sized = RallyView(track: RallyTrack.loopA, time: 1, cars: [car('a')], carSize: 0.5);
    final json = jsonDecode(jsonEncode(RallyFrame.of(sized).toJson())) as Map<String, Object?>;
    expect(json['carSize'], 0.5);
    expect(RallyFrame.fromJson(json).view.carSize, 0.5);
  });

  test('a frame with no carSize key reads 1.0', () {
    final j = frameJson();
    expect(j['carSize'], 1.0);
    j.remove('carSize');
    expect(RallyFrame.fromJson(j).view.carSize, 1.0);
  });

  test('0.5 survives lerpTo and rounding', () {
    final a = RallyFrame.of(RallyView(track: RallyTrack.loopA, time: 0, cars: [car('a')], carSize: 0.5));
    final b = RallyFrame.of(RallyView(track: RallyTrack.loopA, time: 1, cars: [car('a', x: 2)], carSize: 0.5));
    expect(a.lerpTo(b, 0.5).view.carSize, 0.5);
    expect(a.lerpTo(b, 0).view.carSize, 0.5);
    final odd = RallyFrame.of(RallyView(track: RallyTrack.loopA, time: 0, cars: [car('a')], carSize: 0.7));
    expect(odd.view.carSize, 0.7);
  });

  test('the JSON is plain data: jsonEncode takes it and reads it back the same', () {
    final sim = RallySim(track: RallyTrack.loopA, playerIds: const ['a', 'b']);
    sim.step(0.5, const {'a': Steer.right, 'b': Steer.none});
    final json = RallyFrame.of(sim.view).toJson();
    expect(jsonDecode(jsonEncode(json)), json);
  });

  test('numbers are rounded to 3 decimals in the JSON and in the frame', () {
    final f = RallyFrame.of(view([car('a', x: 1.23456, y: -0.0004)], time: 2.71828));
    final j = f.toJson();
    expect(j['time'], 2.718);
    final c = carJson(j);
    expect(c['x'], 1.235);
    expect(c['y'], 0);
    expect(f.view.time, 2.718);
  });

  test('a missing or mistyped top-level field is a FormatException naming it', () {
    final missing = frameJson()..remove('time');
    expectFormatNaming(missing, 'time');
    final mistyped = frameJson()..['laps'] = 'three';
    expectFormatNaming(mistyped, 'laps');
  });

  test('a missing or mistyped car field is a FormatException naming it', () {
    final missing = frameJson();
    carJson(missing).remove('speed');
    expectFormatNaming(missing, 'speed');
    final mistyped = frameJson();
    carJson(mistyped)['bolts'] = '2';
    expectFormatNaming(mistyped, 'bolts');
  });

  test('an unknown track, phase or kind is a FormatException naming it', () {
    final track = frameJson()..['track'] = 'nowhere';
    expectFormatNaming(track, 'track');
    final phase = frameJson()..['phase'] = 'paused';
    expectFormatNaming(phase, 'phase');
    final kind = frameJson();
    carJson(kind)['kind'] = 'boat';
    expectFormatNaming(kind, 'kind');
  });

  test('another snapshot version is a FormatException', () {
    final j = frameJson()..['v'] = 2;
    expectFormatNaming(j, 'version');
  });

  test('placeOf is the car place; no coins and no clock', () {
    final f = frame([car('a', place: 2), car('b')]);
    expect(f.placeOf('a'), 2);
    expect(f.placeOf('b'), 1);
    expect(f.placeOf('zz'), isNull);
    expect(f.coinsOf('a'), isNull);
    expect(f.timeLeftMs, isNull);
  });

  test('lerp at t=0 is this frame', () {
    final a = frame([car('a', x: 1, y: 2, heading: 0.5, speed: 3, progress: 4)]);
    final b = frame([car('a', x: 5, y: 6, heading: 1.5, speed: 7, progress: 8)], time: 1);
    expect(a.lerpTo(b, 0).view, a.view);
  });

  test('lerp at t=0.5 is halfway, and the other fields are this frame', () {
    final a = frame([car('a', x: 1, y: 2, speed: 3, place: 2)]);
    final b = frame([car('a', x: 5, y: 6, speed: 7, boost: 2)], time: 1);
    final mid = a.lerpTo(b, 0.5).view;
    final c = mid.cars.single;
    expect(c.x, closeTo(3, 1e-9));
    expect(c.y, closeTo(4, 1e-9));
    expect(c.speed, closeTo(5, 1e-9));
    expect(c.boostRemaining, closeTo(1, 1e-9));
    expect(c.place, 2);
    expect(mid.time, closeTo(0.5, 1e-9));
  });

  test('lerp at t=1 puts the positions at next', () {
    final a = frame([car('a', x: 1, y: 2, heading: 0.5, progress: 4)]);
    final b = frame([car('a', x: 5, y: 6, heading: 1.5, progress: 8)]);
    final end = a.lerpTo(b, 1).view.cars.single;
    expect(end.x, 5);
    expect(end.y, 6);
    expect(end.heading, closeTo(1.5, 1e-9));
    expect(end.progress, closeTo(8, 1e-9));
  });

  test('heading takes the short arc across the pi wrap', () {
    final a = frame([car('a', heading: 3.0)]);
    final b = frame([car('a', heading: -3.0)]);
    expect(a.lerpTo(b, 0.5).view.cars.single.heading, closeTo(math.pi, 1e-9));
    expect(a.lerpTo(b, 0.25).view.cars.single.heading, closeTo(3.0 + (2 * math.pi - 6) / 4, 1e-9));
  });

  test('progress takes the short way across the lap line and wraps into 0..length', () {
    final length = RallyTrack.loopA.length;
    final a = frame([car('a', progress: length - 0.2)]);
    final b = frame([car('a', progress: 0.2)]);
    expect(a.lerpTo(b, 0.25).view.cars.single.progress, closeTo(length - 0.1, 1e-3));
    expect(a.lerpTo(b, 0.75).view.cars.single.progress, closeTo(0.1, 1e-3));
  });

  test('a car only in next is not drawn yet', () {
    final a = frame([car('a')]);
    final b = frame([car('a', x: 1), car('b', x: 9)]);
    final out = a.lerpTo(b, 0.5).view;
    expect(out.cars.map((c) => c.id), ['a']);
  });

  test('t below 0 or above 1 is held at the nearer frame: speed and boost never go negative', () {
    final a = frame([car('a', x: 1, y: 2, progress: 4)]);
    final b = frame([car('a', x: 5, y: 6, speed: 4, boost: 2, progress: 8)], time: 1);
    final before = a.lerpTo(b, -0.5).view.cars.single;
    expect(before.speed, 0);
    expect(before.boostRemaining, 0);
    expect(before.x, 1);
    expect(a.lerpTo(b, -0.5).view.time, 0);
    // Going the other way, a frame that slows to a stop must not overshoot below zero.
    final slowing = frame([car('a', speed: 3, boost: 1)]);
    final stopped = frame([car('a')], time: 1);
    final past = slowing.lerpTo(stopped, 1.5).view.cars.single;
    expect(past.speed, 0);
    expect(past.boostRemaining, 0);
    expect(slowing.lerpTo(stopped, 1.5).view.time, 1);
    expect(a.lerpTo(b, 2).view.cars.single.speed, 4);
  });

  test('lerp with another kind of snapshot is an ArgumentError', () {
    final a = frame([car('a')]);
    expect(() => a.lerpTo(OtherSnapshot(), 0.5), throwsArgumentError);
  });
}
