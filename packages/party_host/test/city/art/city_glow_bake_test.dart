import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider;
import 'package:party_host/src/city/art/city_grid.dart' show cityRoadIds;
import 'package:party_host/src/city/art/city_life_lamps.dart' show cityLampKey, cityLampSpots;
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';

import '../../support/all_looks.dart';

/// The night title map lights its lamps one by one. The lit lamps are not part of the built layer's bake: the glow is
/// drawn live by the overlay, so lighting a lamp rebuilds the glow field and bakes nothing.

const _size = Size(960, 540);

/// The most bakes the title map may start while every lamp lights: the first sizing bake, and a little headroom.
const _bakeLimit = 4;

class _Raster {
  int started = 0;
  int finished = 0;
  final images = <ui.Image>[];

  Future<ui.Image> call(ui.Picture picture, int width, int height) async {
    started++;
    final image = await picture.toImage(width, height);
    finished++;
    images.add(image.clone());
    return image;
  }
}

final _ticks = ValueNotifier<int>(0);
Set<String> _lit = {};

Future<void> _show(WidgetTester tester, _Raster raster) async {
  _lit = {};
  _ticks.value = 0;
  final seats = cityRoadIds.length;
  final snapshot = cityDemoSnapshot(lobbyPlayerIds: [for (var i = 0; i < seats; i++) 'p$i']);
  await pumpHostLook(
    tester,
    HostLook.tv,
    overrides: [cityLifeProvider.overrideWithValue(false)],
    screen: Center(
      child: SizedBox.fromSize(
        size: _size,
        child: ValueListenableBuilder<int>(
          valueListenable: _ticks,
          builder: (_, _, _) => CityMapView(
            snapshot: snapshot,
            lampLit: (road, tile) => _lit.contains(cityLampKey(road, tile)) ? 1 : 0,
            builtLayerRaster: raster.call,
          ),
        ),
      ),
    ),
  );
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  tester.element(find.byType(CityMapView)).markNeedsBuild();
  await tester.pump();
}

int _glowRebuilds(WidgetTester tester) => (tester.state(find.byType(CityMapView)) as dynamic).glowRebuildCount as int;

/// Lets the glow decode and the bake land: real time passes, then a frame shows the result.
Future<void> _settle(WidgetTester tester, _Raster raster, {int rebuilds = 0}) async {
  for (var i = 0; i < 60; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await tester.pump();
    final glowDone = (tester.state(find.byType(CityMapView)) as dynamic).glowBakeFinished as bool;
    if (i >= 2 && glowDone && raster.finished == raster.started && _glowRebuilds(tester) >= rebuilds) return;
  }
}

CityOverlayPainter _overlay(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
    .map((paint) => paint.painter)
    .whereType<CityOverlayPainter>()
    .single;

Future<void> _light(WidgetTester tester, int count) async {
  _lit = {for (final spot in cityLampSpots().take(count)) cityLampKey(spot.roadId, spot.tileIndex)};
  _ticks.value++;
  await tester.pump();
}

void main() {
  testWidgets('night title map, lamps lighting one by one: the bake count stays at four or less', (tester) async {
    final raster = _Raster();
    await _show(tester, raster);
    await _settle(tester, raster);
    final lamps = cityLampSpots().length;
    expect(lamps, greaterThanOrEqualTo(8), reason: 'enough lamps to show the churn');
    for (var count = 1; count <= lamps; count++) {
      await _light(tester, count);
      await _settle(tester, raster, rebuilds: count);
    }
    expect(_glowRebuilds(tester), greaterThanOrEqualTo(lamps), reason: 'every step changed the lit set');
    expect(raster.started, lessThanOrEqualTo(_bakeLimit));
  });

  testWidgets('a new glow image makes the overlay repaint; the old one stays alive while a painter holds it', (
    tester,
  ) async {
    final raster = _Raster();
    await _show(tester, raster);
    await _settle(tester, raster);
    await _light(tester, 2);
    await _settle(tester, raster, rebuilds: 1);
    final first = _overlay(tester).glow;
    expect(first, isNotNull, reason: 'the lit lamps show as a live glow');
    expect(_overlay(tester).glowMatrix, isNotNull);

    final rebuilds = _glowRebuilds(tester);
    await _light(tester, 6);
    var swapped = false;
    for (var i = 0; i < 60 && !swapped; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
      await tester.pump();
      final painter = _overlay(tester);
      // Whatever the painter holds now is alive and can be drawn.
      expect(painter.glow!.debugDisposed, isFalse, reason: 'frame $i');
      final recorder = ui.PictureRecorder();
      painter.paint(ui.Canvas(recorder), _size);
      recorder.endRecording().dispose();
      swapped = !identical(painter.glow, first);
    }
    expect(swapped, isTrue, reason: 'the new lit set landed a new glow image');
    expect(_glowRebuilds(tester), greaterThan(rebuilds));
    // A frame later the replaced handle is let go.
    await tester.pump();
    await tester.pump();
    expect(first!.debugDisposed, isTrue);
  });

  testWidgets('a lit-set change bakes nothing and the baked image holds no glow', (tester) async {
    final raster = _Raster();
    await _show(tester, raster);
    await _settle(tester, raster);
    await _light(tester, 2);
    await _settle(tester, raster, rebuilds: 1);
    final before = raster.started;
    final rebuilds = _glowRebuilds(tester);
    expect(rebuilds, greaterThanOrEqualTo(1));
    await _light(tester, 5);
    await _settle(tester, raster, rebuilds: rebuilds + 1);
    expect(_glowRebuilds(tester), greaterThan(rebuilds), reason: 'the glow field followed the lit set');
    expect(raster.started, before, reason: 'the glow key is not in the bake key');

    // Nothing is built on the title map, so a bake that draws no glow is fully transparent.
    expect(raster.images, isNotEmpty);
    for (final image in raster.images) {
      final bytes = (await tester.runAsync(() => image.toByteData()))!;
      var opaque = 0;
      for (var i = 3; i < bytes.lengthInBytes; i += 4) {
        if (bytes.getUint8(i) != 0) opaque++;
      }
      expect(opaque, 0, reason: 'the built layer draws no glow image');
    }
  });
}
