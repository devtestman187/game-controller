/// A benchmark scene for the map redesign: the real [CityMapView] on a dense eight-player night board. It unlights and
/// relights one lamp every five seconds through the map's own lamp input, so the 0.3 s crossfade of a rebake happens
/// inside the measured windows, and it prints one timing line every ten seconds. Normal builds never mount it: the app
/// entry that shows it checks [cityBenchEnabled].
library;

import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;

import '../../providers.dart' show cityLifeProvider;
import '../city_demo_snapshot.dart';
import '../rules.dart';
import 'city_grid.dart';
import 'city_life_lamps.dart';
import 'city_life_painter.dart' show CityLifePainter;
import 'city_map_view.dart';
import 'city_road_theme.dart';
import 'city_scene.dart' show CitySnapshot;
import 'frame_probe.dart';
import 'frame_stats.dart';

/// Whether the bench is on: build with `--dart-define=CITY_BENCH=true`. Off in every normal build.
const bool cityBenchEnabled = bool.fromEnvironment('CITY_BENCH');

/// The colour slot of each seat: three players on Blue (slot 0), the worst-case crowd.
const _slotBySeat = <int, int>{0: 0, 1: 1, 2: 2, 3: 3, 4: 4, 5: 5, 6: 0, 7: 0};

/// How often the stats line is printed.
const _reportEvery = Duration(seconds: 10);

/// How many maps are stacked and painted: `--dart-define=CITY_BENCH_STRESS=4`. It proves the probe sees added cost;
/// 1 is the real cost.
const int cityBenchStress = int.fromEnvironment('CITY_BENCH_STRESS', defaultValue: 1);

/// Whether the bench draws the day board: `--dart-define=CITY_BENCH_DAY=true` gives the map its daylight flag. Off by
/// default, so the night board stays the one the bench measures.
const bool cityBenchDay = bool.fromEnvironment('CITY_BENCH_DAY');

/// Whether the bench relights faster: `--dart-define=CITY_BENCH_RELIGHT=true` toggles one lamp every two seconds instead
/// of five, so the rebakes (and, by day, the blocker rebakes) show in the stats. Off by default.
const bool cityBenchRelight = bool.fromEnvironment('CITY_BENCH_RELIGHT');

/// How often one lamp is unlit or relit, so a rebake and its crossfade happen during the run.
const _lampToggleEvery = Duration(seconds: 5);
const _lampRelightEvery = Duration(seconds: 2);

/// The one stats line the bench prints: the path name, the stress, then the frame count, mean and p95 in ms, dropped
/// frames, the build and raster p95 in ms, the lamp toggles so far, the worst total frame time since the last line in
/// ms, the day flag and whether the
/// map has its life clock.
String cityBenchLine(
  String path,
  FrameStats stats, {
  int stress = 1,
  Duration buildP95 = Duration.zero,
  Duration rasterP95 = Duration.zero,
  int bakes = 0,
  Duration maxFrame = Duration.zero,
  bool day = false,
  bool clock = false,
}) =>
    'CITY_BENCH path=$path stress=$stress count=${stats.count} avg_ms=${_ms(stats.average)} p95_ms=${_ms(stats.p95)} '
    'dropped=${stats.dropped} build_p95_ms=${_ms(buildP95)} raster_p95_ms=${_ms(rasterP95)} bakes=$bakes '
    'max_ms=${_ms(maxFrame)} day=${day ? 1 : 0} clock=${clock ? 'on' : 'off'}';

String _ms(Duration d) => (d.inMicroseconds / Duration.microsecondsPerMillisecond).toStringAsFixed(2);

/// Whether the map under [context] has its life clock: the life layer's painter holds one. The clock exists only when
/// life is on, not calm and Effects is on, so a still map has none. Walks the subtree; no hook on the map is needed.
bool cityBenchHasClock(BuildContext context) {
  var hasClock = false;
  void visit(Element element) {
    final painter = element.widget is CustomPaint ? (element.widget as CustomPaint).painter : null;
    if (painter is CityLifePainter && painter.clock != null) hasClock = true;
    element.visitChildren(visit);
  }

  (context as Element).visitChildren(visit);
  return hasClock;
}

/// The dense night board on the real map, with one lamp toggling.
class CityBenchScene extends StatefulWidget {
  /// Creates the scene. It must sit under a toy look scope, as the map does. [day] draws the day board; it defaults to
  /// [cityBenchDay].
  const CityBenchScene({super.key, this.day = cityBenchDay, this.relight = cityBenchRelight});

  /// Whether the map is drawn with daylight.
  final bool day;

  /// Whether the lamp toggles every two seconds instead of five.
  final bool relight;

  @override
  State<CityBenchScene> createState() => _CityBenchSceneState();
}

class _CityBenchSceneState extends State<CityBenchScene> {
  late final CitySnapshot _snapshot = cityDemoSnapshot(
    builtPerRoad: {for (var seat = 0; seat < _slotBySeat.length; seat++) seat: CityRules.standard.roadLength - 1},
    lobbyPlayerIds: [for (var seat = 0; seat < _slotBySeat.length; seat++) 'p$seat'],
  );
  late final Map<int, CityRoadTheme?> _themes = cityRoadThemes(_slotBySeat);

  final FrameProbe _probe = FrameProbe();
  final FrameProbe _buildProbe = FrameProbe();
  final FrameProbe _rasterProbe = FrameProbe();
  Timer? _report;
  Timer? _toggle;

  /// The lamp that is dark right now (one road's tile 4), or null while all are lit.
  CityLampSpot? _unlit;

  /// How many times a lamp was unlit or relit so far.
  int _toggles = 0;

  /// Whether the map had its life clock when the first frame was up. A bench without it would time a still map.
  bool _clockOn = false;

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    _report = Timer.periodic(_reportEvery, (_) => _print());
    _toggle = Timer.periodic(widget.relight ? _lampRelightEvery : _lampToggleEvery, (_) => _toggleLamp());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _clockOn = cityBenchHasClock(context);
      if (!_clockOn) {
        throw StateError('CITY_BENCH error=no-clock: the map has no life clock, so it would time a still map');
      }
    });
  }

  /// Unlights one lamp, then relights it five seconds later, and so on. The map gets a new lamp input, so it rebakes.
  void _toggleLamp() {
    if (!mounted) return;
    final spots = cityLampSpots();
    setState(() {
      _toggles++;
      _unlit = _unlit != null
          ? null
          : spots.firstWhere((s) => s.roadId == cityRoadIds[0] && s.tileIndex == 4, orElse: () => spots.first);
    });
  }

  /// A lamp is lit (1) unless it is the dark one (0).
  double _lampLit(String roadId, int tileIndex) {
    final unlit = _unlit;
    return unlit != null && unlit.roadId == roadId && unlit.tileIndex == tileIndex ? 0 : 1;
  }

  /// The worst total frame time since the last printed line.
  Duration _maxFrame = Duration.zero;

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
      cityBenchLine(
        'real',
        _probe.stats,
        // ignore: avoid_redundant_argument_values
        stress: cityBenchStress,
        buildP95: _buildProbe.stats.p95,
        rasterP95: _rasterProbe.stats.p95,
        bakes: _toggles,
        maxFrame: _maxFrame,
        day: widget.day,
        clock: _clockOn,
      ),
    );
    _maxFrame = Duration.zero;
  }

  @override
  void dispose() {
    _report?.cancel();
    _toggle?.cancel();
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [cityLifeProvider.overrideWithValue(true)],
      child: Stack(
        fit: StackFit.expand,
        children: [
          for (var copy = 0; copy < (cityBenchStress < 1 ? 1 : cityBenchStress); copy++)
            CityMapView(
              snapshot: _snapshot,
              dusk: true,
              daylight: widget.day,
              lampLit: _lampLit,
              colorOf: (id) => _themes[int.parse(id.substring(1))]?.main,
            ),
        ],
      ),
    );
  }
}
