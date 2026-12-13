import 'dart:math' as math;

import 'package:rally_game/rally_game.dart';

/// A bot driver for the tuning tests. It reads only the [RallyView] and answers
/// with a [Steer], so it drives through the same seam as a phone.
///
/// It follows the road toward a waypoint a little ahead. With [skill] above 0
/// it also drifts every corner the track flags, holding the steer for the
/// corner's hold time; the lower the skill, the more its drift start wobbles.
/// With [reactionSeconds] above 0 every steer arrives that late. All the
/// randomness comes from one seeded [math.Random].
class RallyBot implements RallyInputSource {
  RallyBot({
    required int seed,
    this.skill = 1,
    this.reactionSeconds = 0,
    this.lookahead = 1.2,
    this.deadband = 0.08,
    this.driftLeadTiles = 0.85,
    this.wobble = 0,
    this.minDriftSeconds = 0.5,
  }) : _rng = math.Random(seed);

  /// The expert: drifts every flagged corner, no delay, a clean line.
  factory RallyBot.expert(int seed) => RallyBot(seed: seed);

  /// The beginner: never drifts, reacts about 0.25 s late, sometimes wanders.
  factory RallyBot.beginner(int seed) =>
      RallyBot(seed: seed, skill: 0, reactionSeconds: 0.25, lookahead: 0.7, deadband: 0.3, wobble: 0.6);

  /// 0 never drifts; 1 drifts every flagged corner on time.
  final double skill;

  /// How late the steering arrives.
  final double reactionSeconds;

  /// Tiles ahead of the car that the line follower aims at.
  final double lookahead;

  /// Heading error (radians) tolerated before it steers.
  final double deadband;

  /// How many tiles before the corner tile a drift starts.
  final double driftLeadTiles;

  /// Random heading error (radians) added to the aim, changing a few times a lap.
  final double wobble;

  /// The shortest drift (after it starts) the bot holds before it may let go.
  final double minDriftSeconds;

  final math.Random _rng;
  final Map<String, _BotCar> _state = {};

  @override
  Steer steerFor(String playerId, RallyView view) {
    final car = view.cars.firstWhere((c) => c.id == playerId);
    final st = _state.putIfAbsent(playerId, _BotCar.new);
    final wanted = _wanted(st, car, view);
    if (reactionSeconds <= 0) return _noDrift(st, wanted, view.time);
    st.queue.add((view.time, wanted));
    var out = Steer.none;
    var drop = 0;
    for (final (t, s) in st.queue) {
      if (t <= view.time - reactionSeconds + 1e-9) {
        out = s;
        drop++;
      } else {
        break;
      }
    }
    // Keep the newest entry that is already due, so it stays the held steer.
    if (drop > 1) st.queue.removeRange(0, drop - 1);
    return _noDrift(st, out, view.time);
  }

  // A bot with no drift skill lifts its thumb before a hold becomes a drift:
  // it never keeps one direction longer than a bit under the drift hold time.
  Steer _noDrift(_BotCar st, Steer steer, double time) {
    if (skill > 0) return steer;
    if (steer != st.held) {
      st.held = steer;
      st.heldSince = time;
      return steer;
    }
    if (steer == Steer.none || time - st.heldSince < RallyRules.driftHoldSeconds - 0.1) return steer;
    // One tick of lift resets the hold; the next tick starts a new press.
    st.held = Steer.none;
    st.heldSince = time;
    return Steer.none;
  }

  Steer _wanted(_BotCar st, RallyCarView car, RallyView view) {
    if (skill > 0) {
      final drift = _driftSteer(st, car, view);
      if (drift != null) return drift;
    }
    if (wobble > 0 && view.time >= st.nextWobble) {
      st.aimError = (_rng.nextDouble() * 2 - 1) * wobble;
      st.nextWobble = view.time + 1 + _rng.nextDouble() * 2;
    }
    return _lineSteer(st, car, view);
  }

  Steer _lineSteer(_BotCar st, RallyCarView car, RallyView view) {
    final target = view.track.pointAt(car.progress + lookahead);
    var error = (math.atan2(target.dy - car.y, target.dx - car.x) + st.aimError - car.heading) % (2 * math.pi);
    if (error > math.pi) error -= 2 * math.pi;
    if (error > deadband) return Steer.right;
    if (error < -deadband) return Steer.left;
    return Steer.none;
  }

  // The steer while a flagged corner's drift is on, or null.
  Steer? _driftSteer(_BotCar st, RallyCarView car, RallyView view) {
    final track = view.track;
    if (view.time < st.driftUntil) {
      // Past the time the drift needs to start, the drift ends as soon as the
      // road no longer asks for this turn.
      if (view.time < st.driftMinUntil || _lineSteer(st, car, view) == st.driftSteer) return st.driftSteer;
      st.driftUntil = -1;
      return null;
    }
    for (final c in track.corners) {
      if (!c.driftAllowed) continue;
      final start = (c.tileIndex - driftLeadTiles + track.length) % track.length;
      var ahead = car.progress - start;
      if (ahead < 0) ahead += track.length;
      // Inside the first quarter tile after the start point, once per pass.
      if (ahead > 0.25) continue;
      final key = car.lap * 100 + c.tileIndex;
      if (st.lastCorner == key) continue;
      st.lastCorner = key;
      final late = (1 - skill) * (_rng.nextDouble() * 2 - 1) * 0.5;
      st.driftMinUntil = view.time + RallyRules.driftHoldSeconds + minDriftSeconds + late;
      st.driftUntil = view.time + RallyRules.driftHoldSeconds + c.holdSeconds + late;
      st.driftSteer = c.turn == RallyTurn.right ? Steer.right : Steer.left;
      return st.driftSteer;
    }
    return null;
  }
}

class _BotCar {
  final List<(double, Steer)> queue = [];
  Steer held = Steer.none;
  double heldSince = 0;
  double driftUntil = -1;
  double driftMinUntil = -1;
  Steer driftSteer = Steer.none;
  int lastCorner = -1;
  double nextWobble = 0;
  double aimError = 0;
}

/// Results of one headless race.
class RaceResult {
  RaceResult({
    required this.finishTimes,
    required this.finishTicks,
    required this.driftSeconds,
    required this.racingSeconds,
    required this.lapEndTimes,
    required this.longestStall,
    required this.bumps,
  });

  /// Racing seconds at which each car crossed its last line (finished cars only).
  final Map<String, double> finishTimes;
  final Map<String, int> finishTicks;

  /// Seconds each car spent drifting, and seconds it was racing.
  final Map<String, double> driftSeconds;
  final Map<String, double> racingSeconds;

  /// Racing seconds at which each car finished each lap.
  final Map<String, List<double>> lapEndTimes;

  /// Longest run of seconds with speed under 10% of cruise, per car.
  final Map<String, double> longestStall;
  final Map<String, int> bumps;
}

/// Runs [sim] with one bot per car in [bots] (by car id) at a fixed [dt], until
/// the race is over. Cars missing from [bots] get no steering.
RaceResult runBotRace(RallySim sim, Map<String, RallyBot> bots, {double dt = 1 / 30}) {
  final drift = {for (final id in sim.cars.keys) id: 0.0};
  final racing = {for (final id in sim.cars.keys) id: 0.0};
  final laps = {for (final id in sim.cars.keys) id: <double>[]};
  final stall = {for (final id in sim.cars.keys) id: 0.0};
  final run = {for (final id in sim.cars.keys) id: 0.0};
  final bumps = {for (final id in sim.cars.keys) id: 0};
  final wasBumped = {for (final id in sim.cars.keys) id: false};
  final lastLap = {for (final id in sim.cars.keys) id: 0};
  const stallSpeed = RallyRules.cruiseTilesPerSecond * 0.1;
  while (!sim.raceOver && sim.time < 1000) {
    final view = sim.view;
    final steering = {for (final e in bots.entries) e.key: e.value.steerFor(e.key, view)};
    final wasRacing = sim.phase == RallyPhase.racing;
    sim.step(dt, steering);
    if (!wasRacing) continue;
    for (final car in sim.cars.values) {
      if (car.finished && sim.finishTicks[car.id] != sim.tick) continue;
      racing[car.id] = racing[car.id]! + dt;
      if (car.drifting) drift[car.id] = drift[car.id]! + dt;
      if (car.speed < stallSpeed) {
        run[car.id] = run[car.id]! + dt;
        if (run[car.id]! > stall[car.id]!) stall[car.id] = run[car.id]!;
      } else {
        run[car.id] = 0;
      }
      if (car.lapsCompleted > lastLap[car.id]!) {
        lastLap[car.id] = car.lapsCompleted;
        laps[car.id]!.add(sim.raceTime);
      }
    }
    // A bump counts once for each unbroken run of ticks that scrape the wall.
    for (final e in sim.lastEvents.entries) {
      final bumped = e.value.contains(RallyCarEvent.wallBump);
      if (bumped && !wasBumped[e.key]!) bumps[e.key] = bumps[e.key]! + 1;
      wasBumped[e.key] = bumped;
    }
  }
  return RaceResult(
    finishTimes: Map.of(sim.finishTimes),
    finishTicks: Map.of(sim.finishTicks),
    driftSeconds: drift,
    racingSeconds: racing,
    lapEndTimes: laps,
    longestStall: stall,
    bumps: bumps,
  );
}
