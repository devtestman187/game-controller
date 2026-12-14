/// A benchmark scene for Wind-Up Rally: the real [RallyViewer] on loopA with eight bot cars racing, and one timing line
/// printed every ten seconds. Normal builds never mount it: the app entry that shows it checks [rallyBenchEnabled].
/// The bots here are a small deterministic line follower, so the scene needs no test code. Rally has one board, so the
/// bench has one cell.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:party_host/party_host.dart' show FrameProbe, FrameStats;
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

/// Whether the bench is on: build with `--dart-define=RALLY_BENCH=true`. Off in every normal build.
const bool rallyBenchEnabled = bool.fromEnvironment('RALLY_BENCH');

/// Whether the bench draws the day board: `--dart-define=RALLY_BENCH_DAY=true`. Off by default, so the night board stays
/// the one the bench measures.
const bool rallyBenchDay = bool.fromEnvironment('RALLY_BENCH_DAY');

/// How often the stats line is printed.
const _reportEvery = Duration(seconds: 10);

/// The most sim time one tick may advance, so a slow frame never makes the cars jump.
const _maxStep = 0.05;

/// How many cars race: the full grid.
const _carCount = 8;

/// The one stats line the bench prints: the path name, the cars, then the frame count, mean and p95 in ms, dropped
/// frames, the build and raster p95 in ms and the worst total frame time since the last line in ms.
String rallyBenchLine(
  FrameStats stats, {
  String path = 'real',
  int cars = _carCount,
  Duration buildP95 = Duration.zero,
  Duration rasterP95 = Duration.zero,
  Duration maxFrame = Duration.zero,
}) =>
    'RALLY_BENCH path=$path cars=$cars count=${stats.count} avg_ms=${_ms(stats.average)} p95_ms=${_ms(stats.p95)} '
    'dropped=${stats.dropped} build_p95_ms=${_ms(buildP95)} raster_p95_ms=${_ms(rasterP95)} max_ms=${_ms(maxFrame)}';

String _ms(Duration d) => (d.inMicroseconds / Duration.microsecondsPerMillisecond).toStringAsFixed(2);

/// The steer that points [car] at the road [lookahead] tiles ahead of it. Same car state in, same steer out.
Steer _lineSteer(RallyCar car, RallyTrack track, {double lookahead = 1.2, double deadband = 0.08}) {
  final here = track.nearestProgress(car.x, car.y);
  final target = track.pointAt(here + lookahead);
  var error = (math.atan2(target.dy - car.y, target.dx - car.x) - car.heading) % (2 * math.pi);
  if (error > math.pi) error -= 2 * math.pi;
  if (error > deadband) return Steer.right;
  if (error < -deadband) return Steer.left;
  return Steer.none;
}

/// Eight bot cars racing on the real rally viewer.
class RallyBenchScene extends StatefulWidget {
  /// Creates the scene. It must sit under a toy look scope, as the viewer does.
  const RallyBenchScene({super.key});

  @override
  State<RallyBenchScene> createState() => _RallyBenchSceneState();
}

class _RallyBenchSceneState extends State<RallyBenchScene> with SingleTickerProviderStateMixin {
  static final List<String> _ids = [for (var i = 1; i <= _carCount; i++) 'p$i'];
  final FrameProbe _probe = FrameProbe();
  final FrameProbe _buildProbe = FrameProbe();
  final FrameProbe _rasterProbe = FrameProbe();
  Duration _maxFrame = Duration.zero;
  Timer? _report;
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  int _round = 0;
  late RallySim _sim = _newSim();
  late RallyFrame _frame = RallyFrame.of(_sim.view);

  RallySim _newSim() => RallySim(track: RallyTrack.loopA, playerIds: _ids, round: _round);

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    _report = Timer.periodic(_reportEvery, (_) => _print());
    _ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration elapsed) {
    final dt = math.min((elapsed - _last).inMicroseconds / Duration.microsecondsPerSecond, _maxStep);
    _last = elapsed;
    if (dt <= 0) return;
    if (_sim.raceOver) {
      _round++;
      _sim = _newSim();
    }
    _sim.step(dt, {for (final car in _sim.cars.values) car.id: _lineSteer(car, _sim.track)});
    setState(() => _frame = RallyFrame.of(_sim.view));
  }

  void _onTimings(List<FrameTiming> timings) {
    for (final timing in timings) {
      if (timing.totalSpan > _maxFrame) _maxFrame = timing.totalSpan;
      _probe.add(timing.totalSpan);
      _buildProbe.add(timing.buildDuration);
      _rasterProbe.add(timing.rasterDuration);
    }
  }

  void _print() {
    // ignore: avoid_print
    print(
      rallyBenchLine(
        _probe.stats,
        buildP95: _buildProbe.stats.p95,
        rasterP95: _rasterProbe.stats.p95,
        maxFrame: _maxFrame,
      ),
    );
    _maxFrame = Duration.zero;
  }

  @override
  void dispose() {
    _report?.cancel();
    _ticker.dispose();
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ToyBoardTime(
    // The bench pins its board, so the clock never decides which one it measures.
    time: rallyBenchDay ? ToyTime.day : ToyTime.night,
    child: rallyModule
        .createViewer(const {})
        // The viewer's context record (game_kit's ViewContext), built here so the app needs no game_kit dependency.
        .build(context, _frame, (
          roster: {for (var i = 0; i < _carCount; i++) _ids[i]: (number: i + 1, name: 'Player ${i + 1}')},
          playerId: null,
          wholeMatch: false,
          padRects: const <Rect>[],
          hudRects: const <Rect>[],
          pxPerMm: 1.0,
          characters: const {},
        )),
  );
}
