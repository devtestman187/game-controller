import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_bench_scene.dart';
import 'package:party_host/src/city/art/city_life_lamps.dart' show cityLampSpots;
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/art/frame_stats.dart';
import 'package:party_host/src/look_providers.dart' show LookSettingsNotifier, lookSettingsProvider;
import 'package:party_host/src/look_settings.dart' show LookSettings;

import '../../support/all_looks.dart';

/// The saved look settings with Effects off, as a player who turned them off sees them.
class _EffectsOff extends LookSettingsNotifier {
  @override
  LookSettings build() => super.build().copyWith(effects: false);
}

/// The benchmark scene: off in normal builds, it runs the real map on the dense board, and one probe line.

const _tv = Size(1920, 1080);

Future<void> _pump(WidgetTester tester, {bool day = false}) async {
  await pumpHostLook(
    tester,
    HostLook.tv,
    stillSky: false,
    size: _tv,
    screen: CityBenchScene(day: day),
  );
  tester.view.physicalSize = _tv;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pump();
}

CityOverlayPainter _overlay(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
    .map((paint) => paint.painter)
    .whereType<CityOverlayPainter>()
    .single;

/// Lets decodes and bakes land: real time passes, then a frame shows the result. Stops once [done] holds.
Future<void> _settleUntil(WidgetTester tester, bool Function() done) async {
  for (var i = 0; i < 60; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await tester.pump();
    if (done()) return;
  }
}

/// The alpha of every drawImageRect of [image] the overlay makes.
List<double> _alphasOf(CityOverlayPainter painter, ui.Image image) {
  final canvas = _ImageCanvas();
  painter.paint(canvas, _tv);
  return [
    for (final draw in canvas.imageDraws)
      if (identical(draw.image, image)) draw.paint.color.a,
  ];
}

class _ImageCanvas implements Canvas {
  final imageDraws = <({ui.Image image, ui.Paint paint})>[];

  @override
  Float64List getTransform() => Matrix4.identity().storage;

  @override
  void drawImageRect(ui.Image image, Rect src, Rect dst, ui.Paint paint) =>
      imageDraws.add((image: image, paint: paint));

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  test('the bench is off unless a define turns it on', () {
    expect(cityBenchEnabled, isFalse);
  });

  testWidgets('the bench mounts the real map on the dense board without errors', (tester) async {
    await _pump(tester);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    expect(find.byType(CityMapView), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the day scene maps with daylight on, the default scene with it off', (tester) async {
    await _pump(tester, day: true);
    expect(tester.widget<CityMapView>(find.byType(CityMapView)).daylight, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());

    await _pump(tester);
    expect(tester.widget<CityMapView>(find.byType(CityMapView)).daylight, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a lamp toggle in the bench rebuilds the glow and starts no crossfade: the glow is not baked', (
    tester,
  ) async {
    await _pump(tester);
    await _settleUntil(tester, () => _overlay(tester).builtImage != null && _overlay(tester).glow != null);
    expect(_overlay(tester).builtImage, isNotNull, reason: 'the first bake landed');
    expect(_overlay(tester).fadeFrom, isNull, reason: 'the first bake just appears');
    int glowRebuilds() => (tester.state(find.byType(CityMapView)) as dynamic).glowRebuildCount as int;
    final glowBefore = glowRebuilds();
    final firstGlow = _overlay(tester).glow;

    // The bench unlights one lamp every five seconds, through the real map: the glow field follows, the bake does not.
    await tester.pump(const Duration(seconds: 5));
    await _settleUntil(tester, () => !identical(_overlay(tester).glow, firstGlow));
    expect(glowRebuilds(), greaterThan(glowBefore), reason: 'the toggle rebuilt the glow field');
    expect(_overlay(tester).glow, isNot(same(firstGlow)), reason: 'the overlay draws the new glow image');
    expect(_overlay(tester).fadeFrom, isNull, reason: 'the toggle baked nothing, so there is no crossfade');
    expect(_alphasOf(_overlay(tester), _overlay(tester).builtImage!), [1.0]);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('the probe line has one fixed format', () {
    const stats = FrameStats(
      count: 42,
      average: Duration(microseconds: 12500),
      p95: Duration(microseconds: 25000),
      dropped: 3,
    );
    expect(
      cityBenchLine(
        'new',
        stats,
        stress: 4,
        buildP95: const Duration(microseconds: 3250),
        rasterP95: const Duration(microseconds: 18000),
        bakes: 2,
        maxFrame: const Duration(microseconds: 41500),
        day: true,
        clock: true,
      ),
      'CITY_BENCH path=new stress=4 count=42 avg_ms=12.50 p95_ms=25.00 dropped=3 build_p95_ms=3.25 '
      'raster_p95_ms=18.00 bakes=2 max_ms=41.50 day=1 clock=on',
    );
    expect(
      cityBenchLine('old', stats),
      'CITY_BENCH path=old stress=1 count=42 avg_ms=12.50 p95_ms=25.00 dropped=3 build_p95_ms=0.00 '
      'raster_p95_ms=0.00 bakes=0 max_ms=0.00 day=0 clock=off',
    );
  });

  testWidgets('the default providers give the bench a map with a life clock: the stats line says clock=on', (
    tester,
  ) async {
    await _pump(tester);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull, reason: 'the bench does not fail when the map has its clock');
    final scene = tester.element(find.byType(CityBenchScene));
    expect(cityBenchHasClock(scene), isTrue, reason: 'the map under the default providers runs its clock');
    expect(
      cityBenchLine(
        'real',
        const FrameStats(count: 0, average: Duration.zero, p95: Duration.zero, dropped: 0),
        clock: cityBenchHasClock(scene),
      ),
      endsWith(' clock=on'),
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('with Effects off the map has no clock, and the bench fails loudly', (tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await pumpHostLook(
      tester,
      HostLook.tv,
      stillSky: false,
      size: _tv,
      overrides: [lookSettingsProvider.overrideWith(_EffectsOff.new)],
      screen: const CityBenchScene(day: true),
    );
    tester.view.physicalSize = _tv;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pump();
    final error = tester.takeException();
    expect(error, isA<StateError>());
    expect((error! as StateError).message, contains('CITY_BENCH error=no-clock'));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('the stress define defaults to one', () {
    expect(cityBenchStress, 1);
  });

  test('the day define defaults to off', () {
    expect(cityBenchDay, isFalse);
  });

  test('the relight define defaults to off', () {
    expect(cityBenchRelight, isFalse);
  });

  testWidgets('with relight on, a lamp is toggled every two seconds, not five', (tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await pumpHostLook(
      tester,
      HostLook.tv,
      stillSky: false,
      size: _tv,
      screen: const CityBenchScene(day: true, relight: true),
    );
    tester.view.physicalSize = _tv;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pump();
    bool anyUnlit() {
      final lit = tester.widget<CityMapView>(find.byType(CityMapView)).lampLit!;
      return cityLampSpots().any((s) => lit(s.roadId, s.tileIndex) == 0);
    }

    expect(anyUnlit(), isFalse);
    await tester.pump(const Duration(milliseconds: 2100));
    expect(anyUnlit(), isTrue, reason: 'off after two seconds');
    await tester.pump(const Duration(milliseconds: 2000));
    expect(anyUnlit(), isFalse, reason: 'on again after two more');
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('without relight a lamp is still lit after two seconds', (tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await pumpHostLook(tester, HostLook.tv, stillSky: false, size: _tv, screen: const CityBenchScene(day: true));
    tester.view.physicalSize = _tv;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 2100));
    final lit = tester.widget<CityMapView>(find.byType(CityMapView)).lampLit!;
    expect(cityLampSpots().any((s) => lit(s.roadId, s.tileIndex) == 0), isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
