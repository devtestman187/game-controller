import 'dart:math' as math;

import 'package:rally_game/rally_game.dart';

/// A bot driver for the tuning tests. It reads only the [RallyView] and answers
/// with a [Steer], so it drives through the same seam as a phone.
///
/// It follows the road toward a waypoint a little ahead. With [skill] above 0
/// it also drifts every corner the track flags: it holds the steer from a
/// little before the corner until the nose points along the next road leg, then
/// lets go. The lower the skill, the more its drift start wobbles.
/// With [reactionSeconds] above 0 every steer arrives that late. All the
/// randomness comes from one seeded [math.Random].
class RallyBot implements RallyInputSource {
  RallyBot({
    required int seed,
    this.skill = 1,
    this.reactionSeconds = 0,
    this.lookahead = 1.2,
    this.deadband = 0.08,
    this.driftLeadTiles = 1,
    this.wobble = 0,
    this.releaseError = 0.08,
    this.wallMarginTiles = 0.15,
    this.holdsSteer = false,
  }) : _rng = math.Random(seed);

  /// The expert: drifts every flagged corner, no delay, a clean line. It starts
  /// each drift 1.5 tiles before the apex and tolerates a little more heading
  /// error, which suits the spline track's long, even bends.
  factory RallyBot.expert(int seed) => RallyBot(seed: seed, driftLeadTiles: 1.5, deadband: 0.15);

  /// The holder: the skill-0 line follower that never lets go of a steer early,
  /// so it holds through every corner the way a child might.
  factory RallyBot.holder(int seed) => RallyBot(seed: seed, skill: 0, holdsSteer: true);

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

  /// A drift lets go when the nose is within this many radians of the next road leg.
  final double releaseError;

  /// A drift lets go when the car is this close (tiles) to the road edge.
  final double wallMarginTiles;

  /// When true the bot never lifts a steer it is holding, however long it lasts.
  final bool holdsSteer;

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
    if (skill > 0 || holdsSteer) return steer;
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

  // Heading error (radians, positive turns right) between the car and the road
  // leg that follows the corner whose apex is at [cornerProgress].
  double _exitError(RallyCarView car, RallyTrack track, double cornerProgress) {
    final t = track.tangentAt(cornerProgress + 1.6);
    var error = (math.atan2(t.dy, t.dx) - car.heading) % (2 * math.pi);
    if (error > math.pi) error -= 2 * math.pi;
    return error;
  }

  // The steer while a flagged corner's drift is on, or null. The drift starts
  // [driftLeadTiles] before the corner and lets go as soon as the car points
  // along the next road leg, or when the car is about to scrape the wall.
  Steer? _driftSteer(_BotCar st, RallyCarView car, RallyView view) {
    final track = view.track;
    final active = st.driftCorner;
    if (active != null) {
      final toGo = _exitError(car, track, active.progress) * st.driftSteer.sign;
      final nearWall = track.distanceToCenterline(car.x, car.y) >= track.roadWidth / 2 - wallMarginTiles;
      if (toGo > releaseError && !nearWall && view.time - st.driftStart < 2) return st.driftSteer;
      st.driftCorner = null;
      // Letting go must change the steer, or the drift would not end.
      return _lineSteer(st, car, view) == st.driftSteer ? Steer.none : null;
    }
    for (final c in track.corners) {
      if (!c.driftAllowed) continue;
      final late = (1 - skill) * _lateTiles[c.progress.floor() % _lateTiles.length];
      final start = (c.progress - driftLeadTiles + late + track.length) % track.length;
      var ahead = car.progress - start;
      if (ahead < 0) ahead += track.length;
      // Inside the first quarter tile after the start point, once per pass.
      if (ahead > 0.25) continue;
      final key = car.lap * 1000 + (c.progress * 10).round();
      if (st.lastCorner == key) continue;
      st.lastCorner = key;
      st.driftSteer = c.turn == RallyTurn.right ? Steer.right : Steer.left;
      // Already pointing along the next leg: nothing to drift.
      if (_exitError(car, track, c.progress) * st.driftSteer.sign <= releaseError) continue;
      st.driftCorner = c;
      st.driftStart = view.time;
      return st.driftSteer;
    }
    return null;
  }

  // Seeded start offsets (tiles) for a driver who is not on time.
  late final List<double> _lateTiles = [for (var i = 0; i < 40; i++) (_rng.nextDouble() * 2 - 1) * 0.25];
}

class _BotCar {
  final List<(double, Steer)> queue = [];
  Steer held = Steer.none;
  double heldSince = 0;
  RallyCorner? driftCorner;
  double driftStart = 0;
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
    required this.bumpTimes,
    required this.boostTimes,
    required this.driftCounts,
    required this.tier1Counts,
  });

  /// Drift starts and tier-1 reaches per car.
  final Map<String, int> driftCounts;
  final Map<String, int> tier1Counts;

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

  /// Racing seconds at which each car started a wall bump, and at which each
  /// car earned a drift release boost.
  final Map<String, List<double>> bumpTimes;
  final Map<String, List<double>> boostTimes;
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
  final bumpTimes = {for (final id in sim.cars.keys) id: <double>[]};
  final boostTimes = {for (final id in sim.cars.keys) id: <double>[]};
  final driftCounts = {for (final id in sim.cars.keys) id: 0};
  final tier1Counts = {for (final id in sim.cars.keys) id: 0};
  final wasDrifting = {for (final id in sim.cars.keys) id: false};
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
      if (car.drifting && !wasDrifting[car.id]!) driftCounts[car.id] = driftCounts[car.id]! + 1;
      wasDrifting[car.id] = car.drifting;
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
      if (bumped && !wasBumped[e.key]!) {
        bumps[e.key] = bumps[e.key]! + 1;
        bumpTimes[e.key]!.add(sim.raceTime);
      }
      wasBumped[e.key] = bumped;
      if (e.value.contains(RallyCarEvent.releaseBoost)) boostTimes[e.key]!.add(sim.raceTime);
      if (e.value.contains(RallyCarEvent.driftTier1)) tier1Counts[e.key] = tier1Counts[e.key]! + 1;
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
    bumpTimes: bumpTimes,
    boostTimes: boostTimes,
    driftCounts: driftCounts,
    tier1Counts: tier1Counts,
  );
}
