// Probe for the Wind-Up Rally look (test): how long the engine takes to build and raster the same eight-car CPU race
// frames with the New look (test) switch off and on. It measures only; it fails when it cannot measure (no frames),
// never on the ratio.
//
// Run it per AVD with the emulator night, which takes the test file from the environment:
//
//   EMU_NIGHT_TEST_FILE=tv_test_app/integration_test/rally_look_probe_emu_test.dart bash tools/emu-night.sh [--avd NAME]
//
// or on the Windows desktop, from tv_test_app:
//
//   flutter test integration_test/rally_look_probe_emu_test.dart -d windows
//
// Read the result with the Grep tool, pattern `RALLY LOOK PROBE`: one line,
// `RALLY LOOK PROBE ratio on/off median=<x> p95=<y> decoded_mb=<z>` (the two ratios are on over off, of the engine's
// build plus raster ms per frame; decoded_mb is the art's decoded memory).
//
// The scene: eight computer cars on loopA, recorded once from the sim, then replayed frame by frame through the real
// board painter, the same frames for both modes. The art is the real City props manifest, decoded by loadRallyArt.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:party_host/party_host.dart' show loadRallyArt;
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart' show ToyAccessory;

import '../test/support/ease_probe_stats.dart';

const _size = Size(960, 540);
const _warmupFrames = 60;
const _measuredFrames = 240;

/// The race, recorded: [count] views, 1/60 s apart, of eight computer cars.
List<RallyView> _recordRace(int count) {
  final sim = RallySim(track: RallyTrack.loopA, slots: [for (var i = 0; i < 8; i++) RallySlot('cpu$i', SlotKind.cpu)]);
  final views = <RallyView>[];
  for (var i = 0; i < count; i++) {
    sim.step(1 / 60, const {});
    views.add(sim.view);
  }
  return views;
}

final _looks = {
  for (var i = 0; i < 8; i++)
    'cpu$i': RallyCarLook(
      body: Color(0xFF3060E0 + i * 0x101010),
      accessory: ToyAccessory.values[i % ToyAccessory.values.length],
      cpu: true,
    ),
};

final _frame = ValueNotifier<(RallyView, RallyArt?)?>(null);

Widget _app() => Directionality(
  textDirection: TextDirection.ltr,
  child: Center(
    child: SizedBox.fromSize(
      size: _size,
      child: ValueListenableBuilder<(RallyView, RallyArt?)?>(
        valueListenable: _frame,
        builder: (context, frame, _) => frame == null
            ? const SizedBox.shrink()
            : CustomPaint(
                size: _size,
                painter: RallyBoardPainter(view: frame.$1, looks: _looks, art: frame.$2),
              ),
      ),
    ),
  ),
);

/// Replays [views] with [art] (null is the switch off) and returns each frame's build plus raster ms from the engine.
Future<List<double>> _run(WidgetTester tester, List<RallyView> views, RallyArt? art) async {
  final ms = <double>[];
  var counting = false;
  void onTimings(List<ui.FrameTiming> timings) {
    if (!counting) return;
    for (final t in timings) {
      ms.add((t.buildDuration + t.rasterDuration).inMicroseconds / 1000);
    }
  }

  final binding = WidgetsBinding.instance;
  binding.addTimingsCallback(onTimings);
  try {
    for (var i = 0; i < _warmupFrames; i++) {
      _frame.value = (views[i], art);
      await tester.pump();
    }
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    counting = true;
    for (var i = _warmupFrames; i < _warmupFrames + _measuredFrames; i++) {
      _frame.value = (views[i], art);
      await tester.pump();
    }
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1500)));
    counting = false;
  } finally {
    binding.removeTimingsCallback(onTimings);
  }
  return ms;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('rally look probe: eight CPU cars on loopA, switch off then on', (tester) async {
    tester.view.physicalSize = _size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final views = _recordRace(_warmupFrames + _measuredFrames);
    await tester.pumpWidget(_app());
    final off = await _run(tester, views, null);
    final art = await tester.runAsync(loadRallyArt);
    expect(art, isNotNull, reason: 'the Rally art did not load');
    final decodedMb = (art!.decodedBytes / (1024 * 1024)).toStringAsFixed(2);
    final List<double> on;
    try {
      on = await _run(tester, views, art);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      art.dispose();
    }
    await tester.pumpWidget(const SizedBox.shrink());
    expect(off, isNotEmpty, reason: 'the off pass measured no frames');
    expect(on, isNotEmpty, reason: 'the on pass measured no frames');
    String ratio(double onValue, double offValue) => offValue <= 0 ? 'n/a' : (onValue / offValue).toStringAsFixed(2);
    // ignore: avoid_print
    print(
      'RALLY LOOK PROBE ratio on/off median=${ratio(medianOf(on), medianOf(off))} '
      'p95=${ratio(p95Of(on), p95Of(off))} decoded_mb=$decodedMb',
    );
  });
}
