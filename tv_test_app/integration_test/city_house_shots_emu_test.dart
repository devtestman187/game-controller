// Pictures and frame timing of the City Rush look sprites (owner request, Dec 15): the map with the New look (test)
// switch off and on, by day and at night, mid-ease and mid-round, then the frame build and raster times of a 2 s camera
// pan at night with the switch off and on. It measures and prints; it fails only when a picture cannot be taken.
//
// On the host machine (Windows), in tv_test_app:
//
//   flutter test integration_test/city_house_shots_emu_test.dart -d windows
//
// On an emulator, with the emulator night, which takes the test file from the environment:
//
//   EMU_NIGHT_TEST_FILE=tv_test_app/integration_test/city_house_shots_emu_test.dart bash tools/emu-night.sh [--avd NAME]
//
// Each picture is written as <temporary folder>/house_shots/<name>.png and printed as a `HOUSE SHOT name=...` line, then
// as base64 between `HOUSE SHOT BEGIN <name>` and `HOUSE SHOT END <name>` lines (chunks of at most 900 characters), so a
// device log carries the file off the device. Rebuild the PNGs from a log on the host with
//
//   dart run tv_test_app/test/support/house_shots_decode.dart <log> <outdir>
//
// Night here is the map with the dusk tint (the house cut-out mounted) over the night art; day is the daylight art.
// The `round-*` shots are the map with players' tokens and built roads on it (the demo snapshot), the switch on.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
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
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toy_look/toy_look.dart';

import '../../packages/party_host/test/city/art/city_art_support.dart' show untilBuilt;
import '../test/support/ease_probe_stats.dart' show medianOf, p95Of;

const _size = Size(960, 540);
const _chunkChars = 900;

final _camera = ValueNotifier<CityCamera?>(null);
final _shotKey = GlobalKey();

Widget _app({required bool daylight, required bool dusk, required bool round}) => ToyLookScope(
  look: ToyLook.build(palette: ToyPalette.sunny, tv: false),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: Center(
      child: RepaintBoundary(
        key: _shotKey,
        child: SizedBox.fromSize(
          size: _size,
          child: ValueListenableBuilder<CityCamera?>(
            valueListenable: _camera,
            builder: (context, camera, _) => CityMapView(
              snapshot: round
                  ? cityDemoSnapshot(
                      builtPerRoad: const {0: 7, 1: 5, 2: 9, 3: 4, 4: 6, 5: 3},
                      lobbyPlayerIds: const ['p0', 'p1', 'p2'],
                    )
                  : cityDemoSnapshot(),
              daylight: daylight,
              dusk: dusk,
              camera: camera,
            ),
          ),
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

CityCamera get _whole => cityWholeCamera(size: _size, visible: Offset.zero & _size, tileWidth: _size.width / 14);

CityCamera _zoomed(CityCamera whole, {required int cell}) => CityCamera(
  tileWidth: whole.tileWidth * 2.5,
  focus: cityCellCentreUnits((gx: cell, gy: cell)),
  at: whole.at,
  visible: whole.visible,
);

/// Mounts the map; with [on] the New look switch is turned on and all three sprite groups (houses, props, pawns) are
/// decoded. Returns the decoded bytes of the three groups together.
Future<int> _mount(
  WidgetTester tester, {
  required bool daylight,
  required bool dusk,
  required bool on,
  bool round = false,
}) async {
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  _camera.value = _whole;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [prefsProvider.overrideWithValue(prefs), cityLifeProvider.overrideWithValue(false)],
      child: _app(daylight: daylight, dusk: dusk, round: round),
    ),
  );
  var decoded = 0;
  if (on) {
    final container = ProviderScope.containerOf(tester.element(find.byType(CityMapView)));
    container.read(lookSettingsProvider.notifier).setNewLook(true);
    final houses = await tester.runAsync(() => container.read(cityHouseSpritesProvider.future));
    final props = await tester.runAsync(() => container.read(cityPropSpritesProvider.future));
    final pawns = await tester.runAsync(() => container.read(cityPawnSpritesProvider.future));
    await tester.pump();
    decoded = (houses?.decodedBytes ?? 0) + (props?.decodedBytes ?? 0) + (pawns?.decodedBytes ?? 0);
  }
  return decoded;
}

Future<void> _waitStill(WidgetTester tester) async {
  await tester.pump();
  await untilBuilt(tester, _cache(tester), _size, () {});
  await tester.pump();
}

/// Takes the picture of the mounted map, writes it and prints it.
Future<void> _shot(WidgetTester tester, String name) async {
  final boundary = _shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final ratio = tester.view.devicePixelRatio;
  final png = await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: ratio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final bytes = data!.buffer.asUint8List();
    // The file is a convenience; the base64 lines below carry the picture, so a folder that cannot be written is no failure.
    var where = 'unwritten';
    try {
      final dir = Directory('${(await getTemporaryDirectory()).path}/house_shots')..createSync(recursive: true);
      where = (File('${dir.path}/$name.png')..writeAsBytesSync(bytes)).absolute.path;
    } on FileSystemException catch (error) {
      where = 'unwritten(${error.osError?.errorCode})';
    }
    // ignore: avoid_print
    print('HOUSE SHOT name=$name path=$where w=${image.width} h=${image.height}');
    return bytes;
  });
  final text = base64Encode(png!);
  // ignore: avoid_print
  print('HOUSE SHOT BEGIN $name');
  for (var i = 0; i < text.length; i += _chunkChars) {
    // ignore: avoid_print
    print(text.substring(i, i + _chunkChars > text.length ? text.length : i + _chunkChars));
  }
  // ignore: avoid_print
  print('HOUSE SHOT END $name');
}

/// A 2 s back-and-forth camera pan with real time between frames; returns the build and raster ms of the frames.
Future<({List<double> build, List<double> raster})> _pan(WidgetTester tester) async {
  final a = _zoomed(_whole, cell: 3);
  final b = _zoomed(_whole, cell: 7);
  final build = <double>[];
  final raster = <double>[];
  void onTimings(List<FrameTiming> timings) {
    for (final timing in timings) {
      build.add(timing.buildDuration.inMicroseconds / 1000);
      raster.add(timing.rasterDuration.inMicroseconds / 1000);
    }
  }

  SchedulerBinding.instance.addTimingsCallback(onTimings);
  try {
    final clock = Stopwatch()..start();
    while (clock.elapsedMilliseconds < 2000) {
      final phase = (clock.elapsedMilliseconds % 1000) / 1000; // 0..1, twice in 2 s
      final t = phase < 0.5 ? phase * 2 : (1 - phase) * 2;
      _camera.value = CityCamera.lerp(a, b, Curves.easeInOut.transform(t));
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 12)));
    }
    // The engine reports timings in batches a little after the frames; wait for the last batch.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 600)));
  } finally {
    SchedulerBinding.instance.removeTimingsCallback(onTimings);
  }
  return (build: build, raster: raster);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  for (final shot in <({String name, bool daylight, bool dusk, bool on, bool round})>[
    (name: 'day-off', daylight: true, dusk: false, on: false, round: false),
    (name: 'day-on', daylight: true, dusk: false, on: true, round: false),
    (name: 'night-off', daylight: false, dusk: false, on: false, round: false),
    (name: 'night-on', daylight: false, dusk: false, on: true, round: false),
    (name: 'round-day-on', daylight: true, dusk: false, on: true, round: true),
    (name: 'round-night-on', daylight: false, dusk: true, on: true, round: true),
  ]) {
    testWidgets('house shot ${shot.name}', (tester) async {
      await _mount(tester, daylight: shot.daylight, dusk: shot.dusk, on: shot.on, round: shot.round);
      await _waitStill(tester);
      await _shot(tester, shot.name);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('house shot night-on-midease', (tester) async {
    await _mount(tester, daylight: false, dusk: true, on: true);
    await _waitStill(tester);
    // Halfway through the 600 ms ease from the overview to a zoomed district: the new camera is mounted and the still
    // layer is not waited for, so the shot shows what a player sees mid-ease.
    final whole = _whole;
    _camera.value = CityCamera.lerp(whole, _zoomed(whole, cell: 3), Curves.easeOutCubic.transform(0.5));
    await tester.pump();
    await _shot(tester, 'night-on-midease');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('house frame timing at night, switch off then on', (tester) async {
    // ignore: avoid_print
    print('HOUSE MODE debug=$kDebugMode profile=$kProfileMode release=$kReleaseMode');
    final median = <String, double>{};
    for (final on in [false, true]) {
      final mode = on ? 'on' : 'off';
      final decoded = await _mount(tester, daylight: false, dusk: true, on: on);
      await _waitStill(tester);
      await _pan(tester); // a warm-up pan, not counted: first draws compile shaders and warm the code.
      final run = await _pan(tester);
      if (on) {
        // ignore: avoid_print
        print('HOUSE MEM decoded_mb=${(decoded / (1024 * 1024)).toStringAsFixed(2)}');
      }
      if (run.raster.isEmpty) {
        // ignore: avoid_print
        print(
          'HOUSE FRAMES unavailable reason=no FrameTiming entries reached the callback in this test mode (mode=$mode)',
        );
      } else {
        median[mode] = medianOf(run.raster);
        // ignore: avoid_print
        print(
          'HOUSE FRAMES mode=$mode time=night n=${run.raster.length} '
          'build_med_ms=${medianOf(run.build).toStringAsFixed(2)} build_p95_ms=${p95Of(run.build).toStringAsFixed(2)} '
          'raster_med_ms=${medianOf(run.raster).toStringAsFixed(2)} raster_p95_ms=${p95Of(run.raster).toStringAsFixed(2)}',
        );
      }
      await tester.pumpWidget(const SizedBox.shrink());
    }
    final off = median['off'];
    final on = median['on'];
    if (off != null && on != null) {
      // ignore: avoid_print
      print('HOUSE FRAMES ratio raster_med=${off <= 0 ? 'n/a' : (on / off).toStringAsFixed(2)}');
    }
  });
}
