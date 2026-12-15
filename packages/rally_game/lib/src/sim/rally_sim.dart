import 'dart:math' as math;

import 'rally_car.dart';
import 'rally_catchup.dart';
import 'rally_contact.dart';
import 'rally_items.dart';
import 'rally_rabbit.dart';
import 'rally_ranking.dart';
import 'rally_rules.dart';
import 'rally_seed.dart';
import 'rally_track.dart';
import 'rally_view.dart';
import 'steer.dart';
import 'steering_help.dart';

/// The race world: a track and its cars, the start countdown, laps, the last
/// call and the ranking.
class RallySim {
  /// Give either [playerIds] (all phone slots) or [slots], in slot order: slot
  /// 0 is the front row, left lane. With [countdown] the cars stay frozen for
  /// the first 3 seconds; without it the race starts at once.
  RallySim({
    required this.track,
    List<String>? playerIds,
    List<RallySlot>? slots,
    this.round = 0,
    this.help = SteeringHelp.light,
    this.drift = DriftTiming.normal,
    this.laps = RallyRules.lapsNormal,
    this.timerScale = 1.0,
    this.speed = 1.0,
    this.carSize = 1.0,
    bool countdown = false,
  }) : assert((playerIds == null) != (slots == null), 'give playerIds or slots'),
       seed = rallyHash('${track.id}:$round'),
       _slots = List.unmodifiable(slots ?? [for (final id in playerIds!) RallySlot(id, SlotKind.phone)]),
       phase = countdown ? RallyPhase.countdown : RallyPhase.racing,
       _countdownLeft = countdown ? RallyRules.countdownSeconds.toDouble() : 0 {
    rng = math.Random(seed);
    // The first draw from the race's rng: the rabbit's phase.
    items = RallyItems(track: track, rabbit: RallyRabbit.fromRng(rng), cars: cars, carSize: carSize);
    for (var slot = 0; slot < _slots.length; slot++) {
      cars[_slots[slot].id] = _spawn(_slots[slot].id, slot);
    }
  }

  /// Laps in a kids race.
  static const int kidsLaps = RallyRules.lapsKids;

  // Float slack when a countdown or a timer is meant to hit exactly zero.
  static const double _slack = 1e-9;

  /// Items, obstacles and the rabbit, with each car's own taken list.
  late final RallyItems items;

  /// Player ids from first place to last, in the order [ranking] shows.
  List<String> placeOrder() => [for (final p in ranking()) p.id];

  /// The back half of the field: places ceil(N/2)+1 to N, from the car in
  /// the lead to the last, taken from [ranking].
  List<String> backHalfIds() => rallyBackHalf(ranking());

  final RallyTrack track;

  /// The night's round number; part of the seed.
  final int round;

  /// How much the game helps cars stay on the road.
  final SteeringHelp help;

  /// How soon drifts start and reach tier 1 (the night's Drift setting).
  final DriftTiming drift;

  /// Laps a car must run to finish.
  final int laps;

  /// Multiplies the hard stop (a slower night gets a longer race).
  final double timerScale;

  /// Car speed setting: 1 is the usual pace. Cars cruise and turn this much faster; boosts, drifts, items and
  /// the clocks keep their seconds.
  final double speed;

  /// Car size setting, 1 to 0.5: cars touch closer and every item's reach and the rabbit's half-length shrink with it.
  final double carSize;

  /// Stable seed from track id and round.
  final int seed;

  /// The one seeded random source of the race.
  late final math.Random rng;

  /// Cars by player id, in slot order.
  final Map<String, RallyCar> cars = {};

  final List<RallySlot> _slots;

  /// Where the race is: countdown, racing, or over.
  RallyPhase phase;

  /// Steps simulated so far (integer; finish order uses it).
  int tick = 0;

  /// Seconds simulated so far, the countdown included.
  double time = 0;

  /// Seconds of racing so far (after the countdown).
  double raceTime = 0;

  /// The tick and the racing time each finished car crossed its last line.
  final Map<String, int> finishTicks = {};
  final Map<String, double> finishTimes = {};

  final Set<String> _dropped = {};
  double _countdownLeft;
  double? _lastCallLeft;

  bool get raceOver => phase == RallyPhase.finished;

  /// Seconds of the countdown left; 0 once the race runs.
  double get countdownRemaining => phase == RallyPhase.countdown ? _countdownLeft : 0;

  /// Seconds of the last call left; 0 when it has not started or has ended.
  double get lastCallRemaining => _lastCallLeft ?? 0;

  Map<String, List<RallyCarEvent>> _lastEvents = const {};

  /// The events of each racing car in the last [step], by car id (unmodifiable
  /// lists). Empty during the countdown and once the race is over.
  Map<String, List<RallyCarEvent>> get lastEvents => _lastEvents;

  /// A dropped phone: its car drives on with no steering under Strong help,
  /// still races and still gets the place it finishes in.
  void markDropped(String id) => _dropped.add(id);

  bool isDropped(String id) => _dropped.contains(id);

  SlotKind kindOf(String id) => _slots.firstWhere((s) => s.id == id).kind;

  RallyCar _spawn(String id, int slot) {
    final row = slot ~/ 2;
    final lane = slot.isEven ? -1.0 : 1.0;
    final progress = -(RallyRules.gridFirstRowTiles + row * RallyRules.gridRowSpacingTiles);
    final p = track.pointAt(progress);
    final t = track.tangentAt(progress);
    // The right of the heading is (-ty, tx).
    final lateral = lane * RallyRules.gridLaneOffsetTiles;
    return RallyCar(
      id: id,
      x: p.dx - t.dy * lateral,
      y: p.dy + t.dx * lateral,
      heading: math.atan2(t.dy, t.dx),
      cruiseFactor: speed,
    );
  }

  /// Steps every car; a player missing from [steering] gets [Steer.none]. In
  /// the countdown cars stay frozen and steering is ignored. A finished car
  /// stays where it finished.
  void step(double dt, Map<String, Steer> steering) {
    _lastEvents = const {};
    if (raceOver) return;
    tick++;
    if (phase == RallyPhase.countdown) {
      time += dt;
      _countdownLeft -= dt;
      if (_countdownLeft <= _slack) {
        _countdownLeft = 0;
        phase = RallyPhase.racing;
      }
      return;
    }
    final lastCall = _lastCallLeft;
    if (lastCall != null) _lastCallLeft = math.max(0, lastCall - dt);
    final back = backHalfIds().toSet();
    final running = [
      for (final car in cars.values)
        if (!car.finished) car,
    ];
    final events = <String, List<RallyCarEvent>>{};
    for (final car in running) {
      car.driftChargeFactor = rallyChargeFactor(back.contains(car.id));
      car.driftTiming = drift;
      if (_dropped.contains(car.id)) {
        events[car.id] = [...car.step(dt, Steer.none, track, SteeringHelp.strong)];
      } else {
        events[car.id] = [...car.step(dt, steering[car.id] ?? Steer.none, track, help)];
      }
    }
    separateCars(running, carSize: carSize);
    time += dt;
    raceTime += dt;
    for (final car in running) {
      items.of(car.id).update(dt, time, backHalf: back.contains(car.id));
      events[car.id]!.addAll(items.of(car.id).events);
      if (car.trackDistance(track) > 0) items.of(car.id).lapStarted();
      if (car.lapsCompleted >= laps) _finish(car);
    }
    _lastEvents = {for (final e in events.entries) e.key: List.unmodifiable(e.value)};
    final left = _lastCallLeft;
    // Every car (CPU cars too) has finished: the race is over on this tick.
    final allFinished = cars.isNotEmpty && cars.values.every((car) => car.finished);
    if (allFinished) {
      phase = RallyPhase.finished;
      _lastCallLeft = 0;
    } else if ((left != null && left <= _slack) || raceTime >= RallyRules.hardStopSeconds * timerScale - _slack) {
      phase = RallyPhase.finished;
      _lastCallLeft = 0;
    }
  }

  void _finish(RallyCar car) {
    car.finished = true;
    finishTicks[car.id] = tick;
    finishTimes[car.id] = raceTime;
    _lastCallLeft ??= RallyRules.lastCallSeconds.toDouble();
  }

  /// Everyone's place, first to last. Places are unique 1..N.
  List<RallyPlace> ranking() {
    final inputs = <RankInput>[];
    var slot = 0;
    for (final car in cars.values) {
      inputs.add(
        RankInput(
          id: car.id,
          slot: slot++,
          distance: car.raceDistance(track),
          bolts: car.bolts,
          finishedTick: finishTicks[car.id],
        ),
      );
    }
    return rankCars(inputs);
  }

  /// The places of human (phone) slots only, each with its real place in
  /// [ranking]; a CPU takes its place but is not listed.
  List<RallyPlace> humanPlaces() => [
    for (final p in ranking())
      if (kindOf(p.id) == SlotKind.phone) p,
  ];

  /// A read-only snapshot of what players can see.
  RallyView get view {
    final places = {for (final p in ranking()) p.id: p.place};
    return RallyView(
      track: track,
      time: time,
      phase: phase,
      countdownRemaining: countdownRemaining,
      laps: laps,
      carSize: carSize,
      lastCallRemaining: lastCallRemaining,
      rabbitWarningRemaining: items.rabbit.warningRemainingAt(time),
      rabbitActive: items.rabbit.activeAt(time),
      cars: [
        for (final c in cars.values)
          RallyCarView(
            bolts: c.bolts,
            boltsThisLap: c.boltsThisLap,
            hasShield: c.hasShield,
            slowFactor: items.of(c.id).slowFactor,
            slowRemaining: items.of(c.id).slowRemaining,
            takenItems: (items.of(c.id).takenItems.toList()..sort()),
            id: c.id,
            x: c.x,
            y: c.y,
            heading: c.heading,
            speed: c.speed,
            driftTier: c.driftTier,
            driftCharge: c.driftCharge,
            drifting: c.drifting,
            boostRemaining: c.boostRemaining,
            progress: track.nearestProgress(c.x, c.y),
            lap: c.lapsCompleted,
            finished: c.finished,
            place: places[c.id]!,
            dropped: _dropped.contains(c.id),
            kind: kindOf(c.id),
          ),
      ],
    );
  }
}
