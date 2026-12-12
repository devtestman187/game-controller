/// A benchmark scene for the map redesign (1b): a dense eight-player night board, drawn either as the map paints today
/// (old) or with a prototype layer of road patterns, a lamp glow field and head glows over it (new). It prints one
/// timing line every ten seconds so the two paths can be compared on a device. Normal builds never mount it: the
/// app entry that shows it checks [cityBenchEnabled].
library;

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;

import '../../providers.dart' show cityLifeProvider;
import '../city_demo_snapshot.dart';
import '../rules.dart';
import 'city_glow_field.dart';
import 'city_grid.dart';
import 'city_life_lamps.dart';
import 'city_life_painter.dart' show CityLifeClock;
import 'city_map_view.dart';
import 'city_road_patterns.dart';
import 'city_road_theme.dart';
import 'city_scene.dart' show CitySnapshot;
import 'frame_probe.dart';
import 'frame_stats.dart';

/// Whether the bench is on: build with `--dart-define=CITY_BENCH=true`. Off in every normal build.
const bool cityBenchEnabled = bool.fromEnvironment('CITY_BENCH');

/// Whether the bench starts on the new path: `--dart-define=CITY_BENCH_NEW=true`. The on-screen button flips it.
const bool cityBenchNew = bool.fromEnvironment('CITY_BENCH_NEW');

/// The button that flips old and new, and the key of the prototype layer (present only on the new path).
const cityBenchToggleKey = ValueKey<String>('city-bench-toggle');
const cityBenchLayerKey = ValueKey<String>('city-bench-layer');

/// The colour slot of each seat: three players on Blue (slot 0), the worst-case crowd.
const _slotBySeat = <int, int>{0: 0, 1: 1, 2: 2, 3: 3, 4: 4, 5: 5, 6: 0, 7: 0};

/// How often the stats line is printed.
const _reportEvery = Duration(seconds: 10);

/// The pattern image's side in px, and how many grid units one copy of it covers.
const _patternImagePx = 64.0;
const _patternGridUnits = 2.0;

/// The head glow's radius in tile widths, a bit wider than the real lamp so the cost shows.
const _headGlowTiles = 0.6;
const _poleHeightTiles = 0.4;

/// The one stats line the bench prints: the path name, then the frame count, mean and p95 in ms, and dropped frames.
String cityBenchLine(String path, FrameStats stats) =>
    'CITY_BENCH path=$path count=${stats.count} avg_ms=${_ms(stats.average)} p95_ms=${_ms(stats.p95)} '
    'dropped=${stats.dropped}';

String _ms(Duration d) => (d.inMicroseconds / Duration.microsecondsPerMillisecond).toStringAsFixed(2);

/// The dense night board with a toggle between the old and the new paint path.
class CityBenchScene extends StatefulWidget {
  /// Creates the scene. It must sit under a toy look scope, as the map does.
  const CityBenchScene({super.key});

  @override
  State<CityBenchScene> createState() => _CityBenchSceneState();
}

class _CityBenchSceneState extends State<CityBenchScene> with SingleTickerProviderStateMixin {
  late final CitySnapshot _snapshot = cityDemoSnapshot(
    builtPerRoad: {for (var seat = 0; seat < _slotBySeat.length; seat++) seat: CityRules.standard.roadLength - 1},
    lobbyPlayerIds: [for (var seat = 0; seat < _slotBySeat.length; seat++) 'p$seat'],
  );
  late final Map<int, CityRoadTheme?> _themes = cityRoadThemes(_slotBySeat);
  final CityRoadPatterns _patterns = CityRoadPatterns();
  final GlowFieldImage _glow = GlowFieldImage();
  final CityLifeClock _clock = CityLifeClock();
  late final Ticker _ticker;

  bool _useNew = cityBenchNew;
  FrameProbe _probe = FrameProbe();
  Timer? _report;
  _BenchLayerPainter? _painter;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_clock.tick)..start();
    _glow.onChanged = () {
      if (mounted) setState(() {});
    };
    _updateGlow();
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    _report = Timer.periodic(_reportEvery, (_) => _print());
  }

  /// The glow field of all 24 lit lamps, in the hue of each road's theme; pale tiles are the plaza and built road tiles.
  void _updateGlow() {
    final pale = <CityCell>{
      for (final road in cityRoadCells.values) ...road,
      for (var gx = 0; gx < cityGridSide; gx++)
        for (var gy = 0; gy < cityGridSide; gy++)
          if (isCityPlazaCell((gx: gx, gy: gy))) (gx: gx, gy: gy),
    };
    final lit = [
      for (final spot in cityLampSpots())
        GlowLamp(
          gx: spot.gx,
          gy: spot.gy,
          hue: _themes[citySeatOf(spot.roadId)]!.lampHex,
          seat: citySeatOf(spot.roadId),
          tileIndex: spot.tileIndex,
        ),
    ];
    unawaited(_glow.update(lit, (tx, ty) => pale.contains((gx: tx, gy: ty))));
  }

  void _onTimings(List<FrameTiming> timings) {
    for (final timing in timings) {
      _probe.add(timing.totalSpan);
    }
  }

  void _print() {
    // ignore: avoid_print
    print(cityBenchLine(_useNew ? 'new' : 'old', _probe.stats));
  }

  void _flip() {
    setState(() {
      _useNew = !_useNew;
      // A fresh probe, so the two paths never mix.
      _probe = FrameProbe();
    });
  }

  @override
  void dispose() {
    _report?.cancel();
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    _ticker.dispose();
    _clock.dispose();
    _glow.dispose();
    _painter?.dispose();
    _patterns.clear();
    super.dispose();
  }

  _BenchLayerPainter _painterFor(Size size) {
    final kept = _painter;
    if (kept != null && kept.stage.size == size) return kept;
    final old = kept;
    if (old != null) WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    return _painter = _BenchLayerPainter(
      stage: CityStage.fit(size),
      themes: _themes,
      patterns: _patterns,
      glow: _glow,
      clock: _clock,
      builtTiles: CityRules.standard.roadLength - 1,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [cityLifeProvider.overrideWithValue(true)],
      child: Stack(
        fit: StackFit.expand,
        children: [
          CityMapView(
            snapshot: _snapshot,
            dusk: true,
            lampLit: (_, _) => 1.0,
            colorOf: (id) => _themes[int.parse(id.substring(1))]?.main,
          ),
          if (_useNew)
            LayoutBuilder(
              builder: (context, constraints) => IgnorePointer(
                child: RepaintBoundary(
                  key: cityBenchLayerKey,
                  child: CustomPaint(size: constraints.biggest, painter: _painterFor(constraints.biggest)),
                ),
              ),
            ),
          Positioned(
            left: 8,
            top: 8,
            child: GestureDetector(
              key: cityBenchToggleKey,
              behavior: HitTestBehavior.opaque,
              onTap: _flip,
              child: ColoredBox(
                color: const Color(0xCC000000),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    'path: ${_useNew ? 'new' : 'old'}',
                    style: const TextStyle(color: Color(0xFFFFFFFF), fontSize: 24, decoration: TextDecoration.none),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The prototype layer: road pattern fills, the glow field and the lamp head glows, on the map's own stage.
class _BenchLayerPainter extends CustomPainter {
  _BenchLayerPainter({
    required this.stage,
    required this.themes,
    required this.patterns,
    required this.glow,
    required this.clock,
    required this.builtTiles,
  }) : super(repaint: clock);

  final CityStage stage;
  final Map<int, CityRoadTheme?> themes;
  final CityRoadPatterns patterns;
  final GlowFieldImage glow;
  final CityLifeClock clock;
  final int builtTiles;

  final Map<int, ui.Shader> _shaders = {};
  final List<ui.Path> _diamonds = [];
  final List<int> _diamondSeat = [];

  /// The ground-plane transform: grid units to screen px. The stage projection is affine on the ground.
  Matrix4 _ground() {
    final o = stage.project(0, 0);
    final ex = stage.project(1, 0) - o;
    final ey = stage.project(0, 1) - o;
    return Matrix4(ex.dx, ex.dy, 0, 0, ey.dx, ey.dy, 0, 0, 0, 0, 1, 0, o.dx, o.dy, 0, 1);
  }

  Matrix4 _scaled(double gridUnitsPerPx) =>
      _ground().multiplied(Matrix4.diagonal3Values(gridUnitsPerPx, gridUnitsPerPx, 1));

  void _prepare() {
    if (_diamonds.isNotEmpty) return;
    final ground = _scaled(_patternGridUnits / _patternImagePx);
    for (var seat = 0; seat < cityRoadIds.length; seat++) {
      final theme = themes[seat];
      if (theme == null) continue;
      _shaders[seat] = patterns.shaderFor(theme.pattern, theme, _patternImagePx, ground);
      final cells = cityRoadCells[cityRoadIds[seat]]!;
      for (var i = 0; i < builtTiles && i < cells.length; i++) {
        final corners = stage.diamond(cells[i]);
        _diamonds.add(ui.Path()..addPolygon(corners, true));
        _diamondSeat.add(seat);
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    _prepare();
    // (1) The road pattern into every built tile diamond.
    final fill = Paint();
    for (var i = 0; i < _diamonds.length; i++) {
      canvas.drawPath(_diamonds[i], fill..shader = _shaders[_diamondSeat[i]]);
    }
    // (2) The glow field, one image through the ground transform, screen blend, bilinear.
    final image = glow.image;
    if (image != null) {
      canvas.save();
      canvas.transform(_scaled(1 / glow.texelsPerTile).storage);
      canvas.drawImage(
        image,
        Offset.zero,
        Paint()
          ..blendMode = BlendMode.screen
          ..filterQuality = FilterQuality.low,
      );
      canvas.restore();
    }
    // (3) A tinted radial head glow per lamp, flickering with the map clock.
    final t = clock.value;
    final radiusBase = _headGlowTiles * stage.tileWidth / 2;
    for (final spot in cityLampSpots()) {
      final seat = citySeatOf(spot.roadId);
      final hue = themes[seat]!.lampHex;
      final g = cityLampGlow(t: t, litSince: null, seed: seat * 3 + spot.tileIndex ~/ 2);
      final head = stage.project(spot.gx, spot.gy, _poleHeightTiles);
      final radius = radiusBase * (g.diameterTiles / cityLampSteadyTiles);
      canvas.drawCircle(
        head,
        radius,
        Paint()..shader = ui.Gradient.radial(head, radius, [hue.withValues(alpha: g.alpha), hue.withValues(alpha: 0)]),
      );
    }
  }

  void dispose() {
    for (final shader in _shaders.values) {
      shader.dispose();
    }
    _shaders.clear();
  }

  @override
  bool shouldRepaint(_BenchLayerPainter oldDelegate) => true;
}
