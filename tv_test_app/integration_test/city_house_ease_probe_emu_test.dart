// Probe for the City Rush look (test) sprites: how long the map's still layer takes to rebuild at each step of the
// 600 ms map-shop camera ease, and how many MB the decoded sprites take (houses plus props), with the New look (test)
// switch off and on. It measures only; it fails when it cannot measure (no frames), never on the ratio.
//
// Run it per AVD with the emulator night, which takes the test file from the environment:
//
//   EMU_NIGHT_TEST_FILE=tv_test_app/integration_test/city_house_ease_probe_emu_test.dart bash tools/emu-night.sh [--avd NAME]
//
// The log is tv_test_app/build/emu/emu-night.log. Read the result with the Grep tool, pattern `EASE PROBE`: one line per
// mode and time of day, then one `EASE PROBE ratio on/off median=<x>` line per time of day (a follow-up is worth it
// only when a median ratio is above 1.5 on an AVD).
//
// How a step is measured: the camera is stepped through the ease curve the map shop uses (map_shop_body.dart, 36 steps
// of 600 ms at 60 fps); each step is one build of the view, which gives the still layer a new cache (city_map_view.dart,
// _keepCacheFor). The time is from just before that build to the moment the new cache has its image: the picture's
// recording plus the engine's raster. No lib code is touched; the sprites are the real WebP assets of game_assets.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider, lookSettingsProvider, prefsProvider;
import 'package:party_host/src/city/art/city_camera_solver.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_house_sprites_provider.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toy_look/toy_look.dart';

import '../../packages/party_host/test/city/art/city_art_support.dart' show untilBuilt;
import '../test/support/ease_probe_stats.dart';

const _size = Size(960, 540);
const _steps = 36;

final _camera = ValueNotifier<CityCamera?>(null);

Widget _app(bool daylight) => ToyLookScope(
  look: ToyLook.build(palette: ToyPalette.sunny, tv: false),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: Center(
      child: SizedBox.fromSize(
        size: _size,
        child: ValueListenableBuilder<CityCamera?>(
          valueListenable: _camera,
          builder: (context, camera, _) =>
              CityMapView(snapshot: cityDemoSnapshot(), daylight: daylight, camera: camera),
        ),
      ),
    ),
  ),
);

CityStaticCache _cache(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
    .map((paint) => paint.painter)
    .whereType<CityPainter>()
    .first
    .cache;

/// One ease: steps the camera from the whole-city shot to a zoomed one and returns the per-step still-layer ms.
Future<List<double>> _ease(WidgetTester tester) async {
  final whole = cityWholeCamera(size: _size, visible: Offset.zero & _size, tileWidth: _size.width / 14);
  final zoomed = CityCamera(
    tileWidth: whole.tileWidth * 2.5,
    focus: cityCellCentreUnits((gx: 3, gy: 3)),
    at: whole.at,
    visible: whole.visible,
  );
  _camera.value = whole;
  await tester.pump();
  await untilBuilt(tester, _cache(tester), _size, () {});
  final ms = <double>[];
  for (var i = 1; i <= _steps; i++) {
    final eased = Curves.easeOutCubic.transform(i / _steps);
    final clock = Stopwatch()..start();
    _camera.value = CityCamera.lerp(whole, zoomed, eased);
    await tester.pump();
    await untilBuilt(tester, _cache(tester), _size, () {});
    clock.stop();
    ms.add(clock.elapsedMicroseconds / 1000);
  }
  return ms;
}

Future<({List<double> ms, int decodedBytes, int propsBytes})> _measure(
  WidgetTester tester, {
  required bool daylight,
  required bool on,
}) async {
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  _camera.value = null;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [prefsProvider.overrideWithValue(prefs), cityLifeProvider.overrideWithValue(false)],
      child: _app(daylight),
    ),
  );
  final container = ProviderScope.containerOf(tester.element(find.byType(CityMapView)));
  var decoded = 0;
  var propsDecoded = 0;
  if (on) {
    container.read(lookSettingsProvider.notifier).setNewLook(true);
    final houses = await tester.runAsync(() => container.read(cityHouseSpritesProvider.future));
    final props = await tester.runAsync(() => container.read(cityPropSpritesProvider.future));
    await tester.pump();
    propsDecoded = props?.decodedBytes ?? 0;
    decoded = (houses?.decodedBytes ?? 0) + propsDecoded;
  }
  await _ease(tester); // a warm-up ease, not counted: first draws compile shaders and warm the code.
  final ms = await _ease(tester);
  await tester.pumpWidget(const SizedBox.shrink());
  return (ms: ms, decodedBytes: decoded, propsBytes: propsDecoded);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  for (final daylight in [false, true]) {
    final time = daylight ? 'day' : 'night';
    testWidgets('ease probe at $time: still-layer rebuild ms and decoded MB, switch off then on', (tester) async {
      final off = await _measure(tester, daylight: daylight, on: false);
      final on = await _measure(tester, daylight: daylight, on: true);
      expect(off.ms, isNotEmpty, reason: 'the off ease measured no frames');
      expect(on.ms, isNotEmpty, reason: 'the on ease measured no frames');
      final offMedian = medianOf(off.ms);
      final onMedian = medianOf(on.ms);
      for (final (mode, run, median) in [('off', off, offMedian), ('on', on, onMedian)]) {
        // ignore: avoid_print
        print(
          probeLine(
            mode: mode,
            time: time,
            frames: run.ms.length,
            medianMs: median,
            p95Ms: p95Of(run.ms),
            decodedBytes: run.decodedBytes,
          ),
        );
      }
      // ignore: avoid_print
      // ignore: avoid_print
      print(
        'EASE PROBE mode=on time=$time part=props decoded_mb=${(on.propsBytes / (1024 * 1024)).toStringAsFixed(2)}',
      );
      // ignore: avoid_print
      print('${ratioLine(onMedianMs: onMedian, offMedianMs: offMedian)} time=$time');
    });
  }
}
