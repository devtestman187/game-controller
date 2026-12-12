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
import 'city_built_layer.dart';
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

/// How many times the new path paints its per-frame work (the layer image and the head glows):
/// `--dart-define=CITY_BENCH_STRESS=4`. It proves the probe sees added cost; 1 is the real cost.
const int cityBenchStress = int.fromEnvironment('CITY_BENCH_STRESS', defaultValue: 1);

/// How often one lamp is unlit or relit on the new path, so a bake happens during the run.
const _lampToggleEvery = Duration(seconds: 5);

/// The one stats line the bench prints: the path name, the stress, then the frame count, mean and p95 in ms, dropped
/// frames, the build and raster p95 in ms, the bakes so far and the last bake in ms.
String cityBenchLine(
  String path,
  FrameStats stats, {
  int stress = 1,
  Duration buildP95 = Duration.zero,
  Duration rasterP95 = Duration.zero,
  int bakes = 0,
  double bakeMs = 0,
}) =>
    'CITY_BENCH path=$path stress=$stress count=${stats.count} avg_ms=${_ms(stats.average)} p95_ms=${_ms(stats.p95)} '
    'dropped=${stats.dropped} build_p95_ms=${_ms(buildP95)} raster_p95_ms=${_ms(rasterP95)} bakes=$bakes '
    'bake_ms=${bakeMs.toStringAsFixed(2)}';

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
  final CityBuiltLayer _layer = CityBuiltLayer();
  late final Ticker _ticker;

  bool _useNew = cityBenchNew;
  FrameProbe _probe = FrameProbe();
  FrameProbe _buildProbe = FrameProbe();
  FrameProbe _rasterProbe = FrameProbe();
  Timer? _report;
  Timer? _toggle;
  _BenchLayerPainter? _painter;

  /// Counts installed glow images: it stands for the lit lamp set in the layer's key, because the glow image of a
  /// changed set lands a moment after the set changes.
  int _glowVersion = 0;

  /// The lamp that is dark right now (one road's tile 4), or null while all are lit.
  CityLampSpot? _unlit;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_clock.tick)..start();
    _glow.onChanged = () {
      _glowVersion++;
      if (mounted) setState(() {});
    };
    _layer.onChanged = () {
      if (mounted) setState(() {});
    };
    _updateGlow();
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    _report = Timer.periodic(_reportEvery, (_) => _print());
    _toggle = Timer.periodic(_lampToggleEvery, (_) => _toggleLamp());
  }

  /// Unlights one lamp, then relights it five seconds later, and so on; only the new path shows it.
  void _toggleLamp() {
    if (!_useNew || !mounted) return;
    final spots = cityLampSpots();
    _unlit = _unlit != null
        ? null
        : spots.firstWhere((s) => s.roadId == cityRoadIds[0] && s.tileIndex == 4, orElse: () => spots.first);
    _updateGlow();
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
        if (!_isUnlit(spot))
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

  bool _isUnlit(CityLampSpot spot) {
    final unlit = _unlit;
    return unlit != null && unlit.roadId == spot.roadId && unlit.tileIndex == spot.tileIndex;
  }

  void _onTimings(List<FrameTiming> timings) {
    for (final timing in timings) {
      _probe.add(timing.totalSpan);
      _buildProbe.add(timing.buildDuration);
      _rasterProbe.add(timing.rasterDuration);
    }
  }

  void _print() {
    // ignore: avoid_print
    print(
      cityBenchLine(
        _useNew ? 'new' : 'old',
        _probe.stats,
        // ignore: avoid_redundant_argument_values
        stress: cityBenchStress,
        buildP95: _buildProbe.stats.p95,
        rasterP95: _rasterProbe.stats.p95,
        bakes: _useNew ? _layer.bakeCount : 0,
        bakeMs: _useNew ? _layer.lastBakeMs : 0,
      ),
    );
  }

  void _flip() {
    setState(() {
      _useNew = !_useNew;
      // Fresh probes, so the two paths never mix.
      _probe = FrameProbe();
      _buildProbe = FrameProbe();
      _rasterProbe = FrameProbe();
    });
  }

  @override
  void dispose() {
    _report?.cancel();
    _toggle?.cancel();
    _layer.dispose();
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    _ticker.dispose();
    _clock.dispose();
    _glow.dispose();
    _patterns.clear();
    super.dispose();
  }

  _BenchLayerPainter _painterFor(Size size) {
    final kept = _painter;
    if (kept != null && kept.stage.size == size) return kept;
    return _painter = _BenchLayerPainter(
      stage: CityStage.fit(size),
      themes: _themes,
      layer: _layer,
      clock: _clock,
      isUnlit: _isUnlit,
      stress: cityBenchStress < 1 ? 1 : cityBenchStress,
    );
  }

  int get _builtTiles => CityRules.standard.roadLength - 1;

  /// Rebakes the built layer when its key changed; the glow image must have landed first.
  void _bakeIfNeeded(_BenchLayerPainter painter, double devicePixelRatio) {
    if (_glow.image == null) return;
    final size = painter.stage.size;
    final key = cityBuiltLayerKey(
      built: {
        for (var seat = 0; seat < cityRoadIds.length; seat++)
          if (_themes[seat] != null)
            for (var i = 0; i < _builtTiles; i++) '$seat:$i',
      },
      lit: {'glow$_glowVersion'},
      size: size,
      devicePixelRatio: devicePixelRatio,
      daylight: false,
    );
    final shaders = <ui.Shader>[];
    unawaited(
      _layer
          .update(
            key: key,
            size: size,
            devicePixelRatio: devicePixelRatio,
            record: (canvas) => _recordBuiltLayer(
              canvas,
              stage: painter.stage,
              themes: _themes,
              patterns: _patterns,
              glow: _glow,
              builtTiles: _builtTiles,
              shaders: shaders,
            ),
          )
          .whenComplete(() {
            for (final shader in shaders) {
              shader.dispose();
            }
          }),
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
              builder: (context, constraints) {
                final painter = _painterFor(constraints.biggest);
                final ratio = MediaQuery.devicePixelRatioOf(context);
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _bakeIfNeeded(painter, ratio);
                });
                return IgnorePointer(
                  child: RepaintBoundary(
                    key: cityBenchLayerKey,
                    child: CustomPaint(size: constraints.biggest, painter: painter),
                  ),
                );
              },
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

/// The ground-plane transform: grid units to screen px. The stage projection is affine on the ground.
Matrix4 _groundOf(CityStage stage) {
  final o = stage.project(0, 0);
  final ex = stage.project(1, 0) - o;
  final ey = stage.project(0, 1) - o;
  return Matrix4(ex.dx, ex.dy, 0, 0, ey.dx, ey.dy, 0, 0, 0, 0, 1, 0, o.dx, o.dy, 0, 1);
}

Matrix4 _scaledGround(CityStage stage, double gridUnitsPerPx) =>
    _groundOf(stage).multiplied(Matrix4.diagonal3Values(gridUnitsPerPx, gridUnitsPerPx, 1));

/// Records the built layer once: the pattern fill and a darker edge line of every built tile diamond, then the glow
/// field through the ground transform with plain srcOver (the pools are premultiplied, so no screen blend). The
/// pattern shaders made on the way are added to [shaders]; the caller disposes them after the bake.
void _recordBuiltLayer(
  Canvas canvas, {
  required CityStage stage,
  required Map<int, CityRoadTheme?> themes,
  required CityRoadPatterns patterns,
  required GlowFieldImage glow,
  required int builtTiles,
  required List<ui.Shader> shaders,
}) {
  final ground = _scaledGround(stage, _patternGridUnits / _patternImagePx);
  final fill = Paint();
  final edge = Paint()
    ..style = PaintingStyle.stroke
    ..strokeJoin = StrokeJoin.round
    ..strokeWidth = stage.tileWidth * 0.04;
  for (var seat = 0; seat < cityRoadIds.length; seat++) {
    final theme = themes[seat];
    if (theme == null) continue;
    final shader = patterns.shaderFor(theme.pattern, theme, _patternImagePx, ground);
    shaders.add(shader);
    fill.shader = shader;
    edge.color = theme.dark;
    final cells = cityRoadCells[cityRoadIds[seat]]!;
    for (var i = 0; i < builtTiles && i < cells.length; i++) {
      final diamond = ui.Path()..addPolygon(stage.diamond(cells[i]), true);
      canvas.drawPath(diamond, fill);
      canvas.drawPath(diamond, edge);
    }
  }
  final image = glow.image;
  if (image != null) {
    canvas.save();
    canvas.transform(_scaledGround(stage, 1 / glow.texelsPerTile).storage);
    canvas.drawImage(image, Offset.zero, Paint()..filterQuality = FilterQuality.low);
    canvas.restore();
  }
}

/// The per-frame layer: the baked image (one drawImageRect) and the tinted head glows, painted [stress] times.
class _BenchLayerPainter extends CustomPainter {
  _BenchLayerPainter({
    required this.stage,
    required this.themes,
    required this.layer,
    required this.clock,
    required this.isUnlit,
    required this.stress,
  }) : super(repaint: clock);

  final CityStage stage;
  final Map<int, CityRoadTheme?> themes;
  final CityBuiltLayer layer;
  final CityLifeClock clock;
  final bool Function(CityLampSpot spot) isUnlit;
  final int stress;

  @override
  void paint(Canvas canvas, Size size) {
    final image = layer.image;
    final src = image == null ? Rect.zero : Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
    final dst = Offset.zero & size;
    final imagePaint = Paint()..filterQuality = FilterQuality.low;
    final t = clock.value;
    final radiusBase = _headGlowTiles * stage.tileWidth / 2;
    for (var pass = 0; pass < stress; pass++) {
      // (1) The baked pattern fills, edges and glow field.
      if (image != null) canvas.drawImageRect(image, src, dst, imagePaint);
      // (2) A tinted radial head glow per lit lamp, flickering with the map clock.
      for (final spot in cityLampSpots()) {
        if (isUnlit(spot)) continue;
        final seat = citySeatOf(spot.roadId);
        final hue = themes[seat]!.lampHex;
        final g = cityLampGlow(t: t, litSince: null, seed: seat * 3 + spot.tileIndex ~/ 2);
        final head = stage.project(spot.gx, spot.gy, _poleHeightTiles);
        final radius = radiusBase * (g.diameterTiles / cityLampSteadyTiles);
        canvas.drawCircle(
          head,
          radius,
          Paint()
            ..shader = ui.Gradient.radial(head, radius, [hue.withValues(alpha: g.alpha), hue.withValues(alpha: 0)]),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BenchLayerPainter oldDelegate) => true;
}
