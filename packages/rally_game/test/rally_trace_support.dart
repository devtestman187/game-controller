/// Records one headless race of [RallySim] as a JSON trace for the GDScript
/// port to replay.
///
/// Format (one object per file; numbers are full doubles, whole-number fields
/// are written without a decimal point):
/// - `settings`: round, help, drift, laps, timerScale, speed, carSize,
///   countdown, and `cars` (seat ids in slot order) with their `drivers` (for
///   the reader only; a replay uses `inputs`).
/// - `track`: id, length and the item positions `[x, y]` in item order.
/// - `seed`, `dt` (seconds per step), `steps`.
/// - `rng`: every draw from the race's generator, in order. A replay hands
///   these out in place of its own generator. `rabbitFirstStart` is what the
///   first draw gives.
/// - `inputs`: by seat id, one character per step: `L`, `-` or `R`. Character
///   i is the steer passed to step i + 1.
/// - `drops`: `[step, id]`; the phone is marked dropped before that step.
/// - `carFields`: the names of the columns of a car row.
/// - `states`: `{step, tick, time, raceTime, phase, countdown, lastCall, cars}`
///   after `step` steps (0 is the initial state), one row per car in slot
///   order. Every step up to 600 steps, else every 10th and the last.
/// - `events`: `[step, id, name]`, every event of `RallySim.lastEvents`.
/// - `marks`: `[step, id, name]`, worked out from the state before and after
///   each step: bolt, shield, shieldPop, cone, puddle, rabbit, boost1, boost2,
///   catchUp, lap, finish, lastCallStart (id empty).
/// - `end`: allFinished, lastCall or hardStop. `finishTicks`: by id.
library;

import 'dart:convert';
import 'dart:math' as math;

import 'package:rally_game/rally_game.dart';

import 'rally_bots.dart';
import 'rally_trace_cases.dart';
import 'rally_trace_driver.dart';
import 'rally_trace_marks.dart';

/// Where the traces live, seen from the package root.
const String traceDirectory = '../../newgame/tests/traces';

// The step time of the recorded races.
const double _dt = 1 / 30;

// Races with more steps than this keep only every [_sparseStride]th state.
const int _denseStepLimit = 600;
const int _sparseStride = 10;

// A race still running after this many steps is stuck (1000 s).
const int _stepGuard = 30000;

const List<String> _carFields = [
  'x', 'y', 'heading', 'speed', 'distance', 'lap', 'place', 'bolts', //
  'boltsThisLap', 'shield', 'driftDir', 'driftSeconds', 'driftTier',
  'boostRemaining', 'slowFactor', 'slowRemaining', 'finished', 'taken',
];

/// The JSON text of a trace.
String encodeTrace(Map<String, Object?> trace) => '${jsonEncode(trace)}\n';

/// Runs the race of [c] to its end and returns its trace.
Map<String, Object?> recordTrace(TraceCase c) => _Recording(c).run();

class _Recording {
  _Recording(this.c) : ids = [for (var i = 0; i < c.drivers.length; i++) 'p${i + 1}'] {
    sim = RallySim(
      track: RallyTrack.loopA,
      playerIds: ids,
      round: c.round,
      help: c.help,
      drift: c.drift,
      laps: c.laps,
      timerScale: c.timerScale,
      speed: c.speed,
      carSize: c.carSize,
      countdown: c.countdown,
    );
    bots = {for (var i = 0; i < ids.length; i++) ids[i]: ?_bot(c.drivers[i], c.round * 100 + i)};
    inputs = {for (final id in ids) id: StringBuffer()};
  }

  final TraceCase c;
  final List<String> ids;
  late final RallySim sim;
  late final Map<String, RallyInputSource> bots;
  late final Map<String, StringBuffer> inputs;
  final List<Map<String, Object?>> states = [];
  final List<List<Object>> events = [];
  final List<List<Object>> marks = [];
  int steps = 0;

  static RallyInputSource? _bot(Driver driver, int seed) => switch (driver) {
    Driver.expert => RallyBot.expert(seed),
    Driver.holder => RallyBot.holder(seed),
    Driver.beginner => RallyBot.beginner(seed),
    Driver.hazards => HazardDriver({RallyItemKind.puddle, RallyItemKind.cone, RallyItemKind.shield}),
    Driver.hazardsNoShield => HazardDriver({RallyItemKind.puddle, RallyItemKind.cone}),
    Driver.idle => null,
  };

  Map<String, Object?> run() {
    states.add(_state());
    while (!sim.raceOver) {
      if (steps >= _stepGuard) throw StateError('${c.name} never ends');
      _step();
      // Extra early states are dropped below if the race turns out long.
      if (steps <= _denseStepLimit || steps % _sparseStride == 0 || sim.raceOver) states.add(_state());
    }
    if (steps > _denseStepLimit) {
      states.removeWhere((s) => s['step'] != steps && (s['step']! as int) % _sparseStride != 0);
    }
    return _trace();
  }

  void _step() {
    final dropped = c.drops[steps + 1];
    if (dropped != null) sim.markDropped(dropped);
    final view = sim.view;
    final steering = <String, Steer>{};
    for (final id in ids) {
      final steer = bots[id]?.steerFor(id, view) ?? Steer.none;
      steering[id] = steer;
      inputs[id]!.write(const ['L', '-', 'R'][steer.sign + 1]);
    }
    final before = snapshotCars(sim);
    sim.step(_dt, steering);
    steps++;
    for (final e in sim.lastEvents.entries) {
      events.addAll([
        for (final event in e.value) [steps, e.key, event.name],
      ]);
    }
    marks.addAll([
      for (final (id, name) in marksOfStep(sim, before)) [steps, id, name],
    ]);
  }

  Map<String, Object?> _state() {
    final places = {for (final p in sim.ranking()) p.id: p.place};
    return {
      'step': steps,
      'tick': sim.tick,
      'time': sim.time,
      'raceTime': sim.raceTime,
      'phase': sim.phase.name,
      'countdown': sim.countdownRemaining,
      'lastCall': sim.lastCallRemaining,
      'cars': [for (final id in ids) _row(id, places[id]!)],
    };
  }

  List<Object> _row(String id, int place) {
    final car = sim.cars[id]!;
    final item = sim.items.of(id);
    return [
      car.x, car.y, car.heading, car.speed, car.raceDistance(sim.track), //
      car.lapsCompleted, place, car.bolts, car.boltsThisLap, car.hasShield,
      car.driftDirection.sign, car.driftSeconds, car.driftTier,
      car.boostRemaining, item.slowFactor, item.slowRemaining, car.finished,
      item.takenItems.toList()..sort(),
    ];
  }

  Map<String, Object?> _trace() => {
    'settings': _settings(),
    'track': {
      'id': sim.track.id,
      'length': sim.track.length,
      'items': [
        for (final p in sim.items.positions) [p.dx, p.dy],
      ],
    },
    'seed': sim.seed,
    'dt': _dt,
    'steps': steps,
    'rng': _draws(),
    'rabbitFirstStart': sim.items.rabbit.firstStartSeconds,
    'inputs': {for (final e in inputs.entries) e.key: e.value.toString()},
    'drops': [
      for (final e in c.drops.entries) [e.key, e.value],
    ],
    'carFields': _carFields,
    'states': states,
    'events': events,
    'marks': marks,
    'end': _end(),
    'finishTicks': sim.finishTicks,
  };

  Map<String, Object> _settings() => {
    'round': c.round,
    'help': c.help.name,
    'drift': c.drift.name,
    'laps': c.laps,
    'timerScale': c.timerScale,
    'speed': c.speed,
    'carSize': c.carSize,
    'countdown': c.countdown,
    'cars': ids,
    'drivers': [for (final d in c.drivers) d.name],
  };

  // The sim takes one draw, at the start. Its next value must be the second of
  // a fresh generator, or it drew more than this trace holds.
  List<double> _draws() {
    final same = math.Random(sim.seed);
    final draws = [same.nextDouble()];
    if (sim.rng.nextDouble() != same.nextDouble()) {
      throw StateError('${c.name}: the sim drew more random numbers than the recorder knows');
    }
    return draws;
  }

  String _end() {
    if (sim.cars.values.every((car) => car.finished)) return 'allFinished';
    final hardStop = RallyRules.hardStopSeconds * c.timerScale;
    return sim.raceTime >= hardStop - 1e-9 ? 'hardStop' : 'lastCall';
  }
}
