import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider;
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';

import '../../support/all_looks.dart';
import 'city_art_support.dart';

/// Map redesign batch 2f, job f2: the daylight board bakes no ground pools (no glow lamps by day), and the built layer
/// still rebakes when the glow list goes empty (night to day, or the last lamp unlit).

const _size = Size(960, 540);

/// Counts the bakes and keeps the last image; it stands in for the real raster and delegates to it.
class _Raster {
  int started = 0;
  int finished = 0;
  ui.Image? last;

  Future<ui.Image> call(ui.Picture picture, int width, int height) async {
    started++;
    final image = await picture.toImage(width, height);
    finished++;
    last = image;
    return image;
  }
}

Future<void> _show(
  WidgetTester tester,
  CitySnapshot snapshot,
  _Raster raster, {
  bool reset = true,
  bool daylight = false,
  double Function(String roadId, int tileIndex)? lampLit,
}) async {
  if (reset) await tester.pumpWidget(const SizedBox.shrink());
  await pumpHostLook(
    tester,
    HostLook.tv,
    overrides: [cityLifeProvider.overrideWithValue(false)],
    screen: Center(
      child: SizedBox.fromSize(
        size: _size,
        child: CityMapView(snapshot: snapshot, daylight: daylight, builtLayerRaster: raster.call, lampLit: lampLit),
      ),
    ),
  );
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1.0;
  tester.element(find.byType(CityMapView)).markNeedsBuild();
  await tester.pump();
  if (reset) {
    final painter = tester
        .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
        .map((paint) => paint.painter)
        .whereType<CityPainter>()
        .first;
    await untilBuilt(tester, painter.cache, _size, () {});
  }
  await tester.pump();
}

/// Lets bakes (and the glow field) land: real time passes, then a frame shows the result. Waits for [bakes] bakes.
Future<void> _settle(WidgetTester tester, _Raster raster, int bakes) async {
  for (var i = 0; i < 80; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await tester.pump();
    if (raster.started >= bakes && raster.finished == raster.started && i >= 4) return;
  }
}

int _glowRebuilds(WidgetTester tester) => (tester.state(find.byType(CityMapView)) as dynamic).glowRebuildCount as int;

CitySnapshot _snap(int builtOnSeat0) => cityDemoSnapshot(builtPerRoad: {0: builtOnSeat0}, lobbyPlayerIds: ['p0']);

void main() {
  testWidgets('a daylight board with lit seated lamps computes no glow pools', (tester) async {
    final raster = _Raster();
    await _show(tester, _snap(6), raster, daylight: true);
    await _settle(tester, raster, 1);
    expect(raster.started, 1, reason: 'the day board still bakes its built tiles');
    expect(_glowRebuilds(tester), 0, reason: 'no glow field by day');
  });

  testWidgets('night with lit lamps does compute the glow field (guard for the test above)', (tester) async {
    final raster = _Raster();
    await _show(tester, _snap(6), raster);
    await _settle(tester, raster, 1);
    expect(_glowRebuilds(tester), greaterThan(0));
  });

  testWidgets('night with lit lamps, then daylight: the layer rebakes and the image is replaced', (tester) async {
    final raster = _Raster();
    await _show(tester, _snap(6), raster);
    await _settle(tester, raster, 1);
    final nightImage = raster.last;
    final before = raster.started;
    expect(nightImage, isNotNull);
    await _show(tester, _snap(6), raster, reset: false, daylight: true);
    await _settle(tester, raster, before + 1);
    expect(raster.started, before + 1);
    expect(raster.finished, raster.started);
    expect(identical(raster.last, nightImage), isFalse);
  });

  testWidgets('night with lit lamps, then all lamps unlit with the built tiles kept: the glow follows, no rebake', (
    tester,
  ) async {
    final raster = _Raster();
    await _show(tester, _snap(6), raster);
    await _settle(tester, raster, 1);
    final before = raster.started;
    final glowBefore = _glowRebuilds(tester);
    // Built tiles stay at 6; only the lit set empties (the lamp override reads every lamp as unlit).
    await _show(tester, _snap(6), raster, reset: false, lampLit: (roadId, tileIndex) => 0);
    await _settle(tester, raster, before + 1);
    expect(raster.started, before, reason: 'the lit lamps are not in the bake key: the glow is drawn live');
    expect(raster.finished, raster.started);
    expect(_glowRebuilds(tester), glowBefore, reason: 'no lamp is lit, so no pool is asked for');
  });
}
