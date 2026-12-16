// Probe for the Wind-Up Rally look (test): how long the engine takes to build and raster the same eight-car CPU race
// frames with the New look (test) switch off and on. It measures only; the ratio case fails when it cannot measure
// (no frames), never on the ratio. The CLAY_FRAMES case (New look on, 20 s) also fails when a p90 is over 16.7 ms.
//
// Run it per AVD with the emulator night, which takes the test file from the environment:
//
//   EMU_NIGHT_TEST_FILE=tv_test_app/integration_test/rally_look_probe_emu_test.dart bash tools/emu-night.sh [--avd NAME]
//
// or on the Windows desktop, from tv_test_app:
//
//   flutter test integration_test/rally_look_probe_emu_test.dart -d windows
//
// The CLAY_FRAMES case expects a phone-size device or AVD (the phone host, portrait): it paints the clay board at the
// device's own view size and pixel ratio, with the follow camera on the leading car, and prints
// `CLAY_REBUILDS ground=<n> scenery=<n>` after the window (it fails when either is over 3). The ratio case keeps its
// fixed 960x540 view.
//
// Read the result with the Grep tool, pattern `RALLY LOOK PROBE`: one line,
// `RALLY LOOK PROBE ratio on/off median=<x> p95=<y> decoded_mb=<z>` (the two ratios are on over off, of the engine's
// build plus raster ms per frame; decoded_mb is the art's decoded memory). Pattern `CLAY_FRAMES` gives the New look's
// build and raster p50 and p90 in ms, over 20 s.
//
// The scene: eight computer cars on loopA, recorded once from the sim, then replayed frame by frame through the real
// board painter, the same frames for both modes. The art is the real City props manifest, decoded by loadRallyArt.
import 'dart:math' as math;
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
const _clayFrames = 20 * 60; // 20 s at 60 frames a second
const _frameBudgetMs = 16.7;
const _maxRebuilds = 3;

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

/// The 90th percentile of [values] by the nearest-rank rule: the value at rank ceil(0.9 n) of the sorted list.
double _p90Of(List<double> values) {
  if (values.isEmpty) throw StateError('no frames were measured');
  final sorted = [...values]..sort();
  return sorted[math.max(0, (0.9 * sorted.length).ceil() - 1)];
}

/// Replays [views] up to index [end] with [art] (null is the switch off) and returns the engine's timings for the
/// frames after the warm-up.
Future<List<ui.FrameTiming>> _replay(WidgetTester tester, List<RallyView> views, RallyArt? art, int end) async {
  final timings = <ui.FrameTiming>[];
  var counting = false;
  void onTimings(List<ui.FrameTiming> batch) {
    if (!counting) return;
    timings.addAll(batch);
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
    for (var i = _warmupFrames; i < end; i++) {
      _frame.value = (views[i], art);
      await tester.pump();
    }
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1500)));
    counting = false;
  } finally {
    binding.removeTimingsCallback(onTimings);
  }
  return timings;
}

/// The tile point of the leading car (place 1) in [view]: where the follow camera looks.
Offset _leaderOf(RallyView view) {
  final lead = view.cars.reduce((a, b) => b.place > 0 && (a.place == 0 || b.place < a.place) ? b : a);
  return Offset(lead.x, lead.y);
}

/// Replays [views] on the clay board, the camera on the leading car each frame, and returns the engine's timings for
/// the frames after the warm-up.
Future<List<ui.FrameTiming>> _replayClay(
  WidgetTester tester,
  List<RallyView> views,
  ValueNotifier<(RallyView, Offset)?> frame,
) async {
  final timings = <ui.FrameTiming>[];
  var counting = false;
  void onTimings(List<ui.FrameTiming> batch) {
    if (!counting) return;
    timings.addAll(batch);
  }

  final binding = WidgetsBinding.instance;
  binding.addTimingsCallback(onTimings);
  try {
    for (var i = 0; i < _warmupFrames; i++) {
      frame.value = (views[i], _leaderOf(views[i]));
      await tester.pump();
    }
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    counting = true;
    for (var i = _warmupFrames; i < views.length; i++) {
      frame.value = (views[i], _leaderOf(views[i]));
      await tester.pump();
    }
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1500)));
    counting = false;
  } finally {
    binding.removeTimingsCallback(onTimings);
  }
  return timings;
}

/// Replays [views] with [art] (null is the switch off) and returns each frame's build plus raster ms from the engine.
Future<List<double>> _run(WidgetTester tester, List<RallyView> views, RallyArt? art) async {
  final timings = await _replay(tester, views, art, _warmupFrames + _measuredFrames);
  return [for (final t in timings) (t.buildDuration + t.rasterDuration).inMicroseconds / 1000];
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

  testWidgets('rally look clay frames: clay phone-host board, 20 s, build and raster p50 and p90', (tester) async {
    // The device's own view size and pixel ratio: no override. No art: the clay look draws no sprites.
    final ratio = tester.view.devicePixelRatio;
    final views = _recordRace(_warmupFrames + _clayFrames);
    final kit = RallyClayKit();
    final clayFrame = ValueNotifier<(RallyView, Offset)?>(null);
    final List<ui.FrameTiming> timings;
    try {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: ValueListenableBuilder<(RallyView, Offset)?>(
            valueListenable: clayFrame,
            builder: (context, frame, _) => frame == null
                ? const SizedBox.shrink()
                : SizedBox.expand(
                    child: CustomPaint(
                      size: Size.infinite,
                      // The phone host's padRects and hudRects come from the app; no helper or constant provides
                      // them, so none are passed here (the free area is the whole view).
                      painter: RallyBoardPainter(
                        view: frame.$1,
                        looks: _looks,
                        clay: true,
                        clayKit: kit,
                        devicePixelRatio: ratio,
                        cameraFocus: frame.$2,
                      ),
                    ),
                  ),
          ),
        ),
      );
      timings = await _replayClay(tester, views, clayFrame);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      clayFrame.dispose();
    }
    final groundRebuilds = kit.groundRebuilds;
    final sceneryRebuilds = kit.sceneryRebuilds;
    kit.dispose();
    expect(timings, isNotEmpty, reason: 'the New look pass measured no frames');
    final build = [for (final t in timings) t.buildDuration.inMicroseconds / 1000];
    final raster = [for (final t in timings) t.rasterDuration.inMicroseconds / 1000];
    final buildP90 = _p90Of(build);
    final rasterP90 = _p90Of(raster);
    // ignore: avoid_print
    print(
      'CLAY_FRAMES build_p50=${medianOf(build).toStringAsFixed(2)} build_p90=${buildP90.toStringAsFixed(2)} '
      'raster_p50=${medianOf(raster).toStringAsFixed(2)} raster_p90=${rasterP90.toStringAsFixed(2)}',
    );
    expect(buildP90, lessThanOrEqualTo(_frameBudgetMs), reason: 'build p90 is over $_frameBudgetMs ms');
    expect(rasterP90, lessThanOrEqualTo(_frameBudgetMs), reason: 'raster p90 is over $_frameBudgetMs ms');
    // ignore: avoid_print
    print('CLAY_REBUILDS ground=$groundRebuilds scenery=$sceneryRebuilds');
    expect(groundRebuilds, lessThanOrEqualTo(_maxRebuilds), reason: 'the clay ground rebuilt over $_maxRebuilds times');
    expect(
      sceneryRebuilds,
      lessThanOrEqualTo(_maxRebuilds),
      reason: 'the clay scenery rebuilt over $_maxRebuilds times',
    );
  });
}
