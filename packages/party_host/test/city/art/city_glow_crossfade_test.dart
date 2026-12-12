import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider;
import 'package:party_host/src/city/art/city_life_lamps.dart' show CityLampLit;
import 'package:party_host/src/city/art/city_life_painter.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/art/city_road_theme.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';

import '../../support/all_looks.dart';

/// Map redesign 2c-b: the glow pools are baked into the built layer (the glow field recomputes only when the lit set
/// changes), the new baked image fades in over 0.3 s (reduced motion: at once), and the lamp heads of seated roads use
/// their road theme's colours.

const _size = Size(960, 540);
const _fadeSeconds = 0.3;

class _Raster {
  int started = 0;
  int finished = 0;

  Future<ui.Image> call(ui.Picture picture, int width, int height) async {
    started++;
    final image = await picture.toImage(width, height);
    finished++;
    return image;
  }
}

Future<void> _show(
  WidgetTester tester,
  CitySnapshot snapshot,
  _Raster raster, {
  bool reset = true,
  bool calm = false,
  CityLampLit? lampLit,
}) async {
  if (!reset) {
    // The same widget gets a new snapshot, so its state (and its baked layer) lives on.
    _feed.value = snapshot;
    await tester.pump();
    return;
  }
  await tester.pumpWidget(const SizedBox.shrink());
  _feed = ValueNotifier(snapshot);
  addTearDown(_feed.dispose);
  await pumpHostLook(
    tester,
    HostLook.tv,
    overrides: [cityLifeProvider.overrideWithValue(false)],
    screen: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: calm),
        child: Center(
          child: SizedBox.fromSize(
            size: _size,
            child: ValueListenableBuilder<CitySnapshot>(
              valueListenable: _feed,
              builder: (_, current, _) =>
                  CityMapView(snapshot: current, lampLit: lampLit, builtLayerRaster: raster.call),
            ),
          ),
        ),
      ),
    ),
  );
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1.0;
  tester.element(find.byType(CityMapView)).markNeedsBuild();
  await tester.pump();
}

late ValueNotifier<CitySnapshot> _feed;

/// Lets glow decodes and bakes land: real time passes, then a frame shows the result.
Future<void> _settle(WidgetTester tester, _Raster raster, {int minBakes = 1}) async {
  for (var i = 0; i < 40; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await tester.pump();
    if (raster.started >= minBakes && raster.finished == raster.started && i >= 3) return;
  }
}

CitySnapshot _snap(int builtOnSeat0) => cityDemoSnapshot(builtPerRoad: {0: builtOnSeat0}, lobbyPlayerIds: ['p0']);

CityOverlayPainter _overlay(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
    .map((paint) => paint.painter)
    .whereType<CityOverlayPainter>()
    .single;

int _glowRebuilds(WidgetTester tester) => (tester.state(find.byType(CityMapView)) as dynamic).glowRebuildCount as int;

/// The paints of every drawImageRect of [image] the overlay makes, as their alpha (0 to 1).
List<double> _alphasOf(CityOverlayPainter painter, ui.Image image) {
  final canvas = _ImageCanvas();
  painter.paint(canvas, _size);
  return [
    for (final draw in canvas.imageDraws)
      if (identical(draw.image, image)) draw.paint.color.a,
  ];
}

/// A canvas that keeps only the drawImageRect calls; every other call is accepted and ignored.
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
  testWidgets('a new baked image fades in over 0.3 s: halfway both images are drawn', (tester) async {
    final raster = _Raster();
    await _show(tester, _snap(1), raster);
    await _settle(tester, raster);
    // The first bake just appears.
    expect(_overlay(tester).builtImage, isNotNull);
    expect(_overlay(tester).fadeFrom, isNull);

    await _show(tester, _snap(3), raster, reset: false);
    await _settle(tester, raster, minBakes: 2);
    final fading = _overlay(tester);
    expect(fading.fadeFrom, isNotNull, reason: 'an old image exists, so the new one fades in');
    final newImage = fading.builtImage!;
    final oldImage = fading.fadeFrom!;
    expect(fading.fade, closeTo(0, 0.01));

    await tester.pump(const Duration(milliseconds: 150));
    final half = _overlay(tester);
    expect(half.fade, closeTo(0.5, 0.05));
    final t = half.fade;
    final oldDraws = _alphasOf(half, half.fadeFrom!);
    final newDraws = _alphasOf(half, half.builtImage!);
    expect(oldDraws, hasLength(1));
    expect(newDraws, hasLength(1));
    expect(oldDraws.single, closeTo(1 - t, 0.02));
    expect(newDraws.single, closeTo(t, 0.02));
    expect(half.builtImage!.width, newImage.width);
    expect(half.fadeFrom!.width, oldImage.width);

    await tester.pump(const Duration(milliseconds: (_fadeSeconds * 1000) ~/ 1 + 100));
    final done = _overlay(tester);
    expect(done.fadeFrom, isNull);
    expect(_alphasOf(done, done.builtImage!), [1.0]);
  });

  testWidgets('with reduced motion the swap is instant', (tester) async {
    final raster = _Raster();
    await _show(tester, _snap(1), raster, calm: true);
    await _settle(tester, raster);
    await _show(tester, _snap(3), raster, reset: false, calm: true);
    await _settle(tester, raster, minBakes: 2);
    final painter = _overlay(tester);
    expect(painter.builtImage, isNotNull);
    expect(painter.fadeFrom, isNull);
    expect(_alphasOf(painter, painter.builtImage!), [1.0]);
  });

  testWidgets('the glow field recomputes only when the lit set changes', (tester) async {
    final raster = _Raster();
    double allLit(String road, int tile) => 1;
    await _show(tester, _snap(2), raster, lampLit: allLit);
    await _settle(tester, raster);
    final first = _glowRebuilds(tester);
    expect(first, 1);

    // A plain rebuild, and a built-only change with the same lit set: no new glow field.
    tester.element(find.byType(CityMapView)).markNeedsBuild();
    await tester.pump();
    await _show(tester, _snap(3), raster, reset: false, lampLit: allLit);
    await _settle(tester, raster, minBakes: 2);
    expect(raster.started, 2, reason: 'the built change rebakes');
    expect(_glowRebuilds(tester), first);
  });

  testWidgets('a changed lit set recomputes the glow field', (tester) async {
    final raster = _Raster();
    await _show(tester, _snap(1), raster);
    await _settle(tester, raster);
    final before = _glowRebuilds(tester);
    // The fifth tile lights the lamp beside it (road 0 has lamps at tiles 0 and 4).
    await _show(tester, _snap(5), raster, reset: false);
    await _settle(tester, raster, minBakes: 2);
    expect(_glowRebuilds(tester), greaterThan(before));
  });

  testWidgets('the lamp heads of seated roads use their theme colours in the map view', (tester) async {
    final raster = _Raster();
    await _show(tester, _snap(2), raster);
    await _settle(tester, raster);
    final life = tester
        .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
        .map((paint) => paint.painter)
        .whereType<CityLifePainter>()
        .single;
    final expected = cityRoadThemes({0: 0})[0]!;
    expect(life.themes, isNotNull);
    expect(life.themes![0]?.lampHex, expected.lampHex);
    expect(life.themes![0]?.slot, expected.slot);
  });
}
