import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider;
import 'package:party_host/src/city/art/city_grid.dart' show cityRoadIds;
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_lamps.dart';
import 'package:party_host/src/city/art/city_life_painter.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_road_theme.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/art/city_slot_map.dart' show citySeatSlots;
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:party_host/src/city/rules.dart';

import '../../support/all_looks.dart';
import 'city_art_support.dart';

/// Map redesign 4x1: by day the settled sun blockers (a lit lamp of a seated road, past its flare) come from one baked
/// image, so a frame paints no blocker or shadow path for them. A lamp still lighting up, or unlit, stays live.

const _bench = Size(1280, 800);
const _phone = Size(400, 240);
final _boundaryKey = GlobalKey();

CitySnapshot _snapshot() => cityDemoSnapshot(
  builtPerRoad: {for (var seat = 0; seat < 8; seat++) seat: CityRules.standard.roadLength - 1},
  lobbyPlayerIds: [for (var seat = 0; seat < 8; seat++) 'p$seat'],
);

/// Stands in for the real blocker raster: counts the bakes started and finished. With [gated] each bake waits for
/// [release], so a test controls the order in which they land.
class _Raster {
  _Raster({this.gated = false, this.never = false});
  final bool gated;
  final bool never;
  int started = 0;
  int finished = 0;
  final images = <ui.Image>[];
  final gates = <Completer<void>>[];

  Future<ui.Image> call(ui.Picture picture, int width, int height) async {
    started++;
    if (never) return Completer<ui.Image>().future;
    final image = await picture.toImage(width, height);
    images.add(image);
    final gate = Completer<void>();
    gates.add(gate);
    if (gated) await gate.future;
    finished++;
    return image;
  }
}

/// Never reports a lit lamp as lit except through [lampLit]; the notifier rebuilds the map in place.
Future<ValueNotifier<LampLitFn?>> _pump(
  WidgetTester tester,
  _Raster raster, {
  Size size = _bench,
  bool day = true,
  bool life = false,
  LampLitFn? lampLit,
}) async {
  final lamp = ValueNotifier<LampLitFn?>(lampLit);
  final snapshot = _snapshot();
  await tester.pumpWidget(const SizedBox.shrink());
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  await pumpHostLook(
    tester,
    HostLook.tv,
    size: size,
    stillSky: !life,
    overrides: [cityLifeProvider.overrideWithValue(life)],
    screen: Center(
      child: RepaintBoundary(
        key: _boundaryKey,
        child: SizedBox.fromSize(
          size: size,
          child: ValueListenableBuilder<LampLitFn?>(
            valueListenable: lamp,
            builder: (context, value, _) =>
                CityMapView(snapshot: snapshot, daylight: day, lampLit: value, blockerRaster: raster.call),
          ),
        ),
      ),
    ),
  );
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  tester.element(find.byType(CityMapView)).markNeedsBuild();
  await tester.pump();
  final painter = tester
      .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
      .map((paint) => paint.painter)
      .whereType<CityPainter>()
      .first;
  await untilBuilt(tester, painter.cache, size, () {});
  await tester.pump();
  return lamp;
}

typedef LampLitFn = double Function(String roadId, int tileIndex);

CityLifePainter _life(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
    .map((paint) => paint.painter)
    .whereType<CityLifePainter>()
    .single;

/// Lets bakes land: real time passes, then a frame shows the result.
Future<void> _settle(WidgetTester tester, {int frames = 12}) async {
  for (var i = 0; i < frames; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await tester.pump();
  }
}

Future<({Uint8List rgba, int width, int height})> _pixels(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_boundaryKey));
  final result = await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = (await image.toByteData())!;
    return (rgba: data.buffer.asUint8List(), width: image.width, height: image.height);
  });
  return result!;
}

/// A canvas that counts the calls the life painter makes.
class _CountingCanvas implements Canvas {
  final counts = <Symbol, int>{};

  int count(Symbol name) => counts[name] ?? 0;

  @override
  Float64List getTransform() => Matrix4.identity().storage;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    counts[invocation.memberName] = (counts[invocation.memberName] ?? 0) + 1;
    return null;
  }
}

LampLitFn _allLitBut(String roadId, int tile) =>
    (r, i) => r == roadId && i == tile ? 0 : 1;

void main() {
  testWidgets('a settled day board of 16 lamps is one bake and paints no blocker or shadow path per frame', (
    tester,
  ) async {
    final raster = _Raster();
    await _pump(tester, raster);
    await _settle(tester);
    expect(raster.started, 1, reason: 'one bake for the whole settled set');
    final painter = _life(tester);
    final baked = painter.baked;
    expect(baked, isNotNull);
    expect(baked!.covered, hasLength(16));

    // The same painter without the baked image: every lamp paints its shadow (one clip each) live.
    final live = CityLifePainter(
      layout: painter.layout,
      clock: painter.clock,
      built: painter.built,
      litSince: painter.litSince,
      look: painter.look,
      lampLit: painter.lampLit,
      themes: painter.themes,
      daylight: true,
      structures: painter.structures,
    );
    final withBake = _CountingCanvas();
    final withoutBake = _CountingCanvas();
    painter.paint(withBake, _bench);
    live.paint(withoutBake, _bench);
    // 16 lamps (the map's lamp spots), one shadow clip each: the live board has 16 more clips than the baked one, and
    // the blockers' rim and body paths and the 16 poles are gone too.
    expect(withoutBake.count(#clipPath) - withBake.count(#clipPath), 16);
    expect(withoutBake.count(#drawLine) - withBake.count(#drawLine), 16);
    expect(withoutBake.count(#drawPath) - withBake.count(#drawPath), greaterThanOrEqualTo(16 * 3));
    expect(withBake.count(#drawImage), 1, reason: 'the baked image is drawn once');
  });

  for (final size in [_bench, _phone]) {
    testWidgets('the baked day board matches the live one at ${size.width.toInt()} px', (tester) async {
      final baked = _Raster();
      await _pump(tester, baked, size: size);
      await _settle(tester);
      expect(_life(tester).baked, isNotNull, reason: 'the bake landed');
      final a = await _pixels(tester);

      final live = _Raster(never: true);
      await _pump(tester, live, size: size);
      await _settle(tester);
      expect(_life(tester).baked, isNull, reason: 'no image yet: the blockers paint live');
      final b = await _pixels(tester);

      expect(a.width, b.width);
      var off = 0;
      for (var i = 0; i < a.rgba.length; i += 4) {
        final d = [
          (a.rgba[i] - b.rgba[i]).abs(),
          (a.rgba[i + 1] - b.rgba[i + 1]).abs(),
          (a.rgba[i + 2] - b.rgba[i + 2]).abs(),
        ].reduce((x, y) => x > y ? x : y);
        if (d > 6) off++;
      }
      // Tolerance: under 0.02 percent of the pixels may differ by more than 6 of 255 in any channel.
      expect(off / (a.rgba.length / 4), lessThan(0.0002));
    });
  }

  testWidgets('a lamp lighting up stays live, then joins the bake exactly once when settled', (tester) async {
    final raster = _Raster();
    final lamp = await _pump(tester, raster, life: true, lampLit: _allLitBut(cityRoadIds[0], 4));
    await tester.pump(const Duration(milliseconds: 100));
    await _settle(tester);
    expect(raster.started, 1);
    expect(_life(tester).baked!.covered, hasLength(15));
    expect(_life(tester).baked!.covered, isNot(contains(cityLampKey(cityRoadIds[0], 4))));

    lamp.value = (r, i) => 1;
    await tester.pump(const Duration(milliseconds: 100));
    await _settle(tester, frames: 4);
    expect(raster.started, 1, reason: 'a lamp in its flare changes nothing the bake holds');
    expect(_life(tester).baked!.covered, isNot(contains(cityLampKey(cityRoadIds[0], 4))), reason: 'still live');

    await tester.pump(const Duration(milliseconds: 1000));
    await _settle(tester);
    expect(raster.started, 2, reason: 'it joined once, when its flare was over');
    expect(_life(tester).baked!.covered, hasLength(16));
    await tester.pump(const Duration(seconds: 2));
    await _settle(tester, frames: 4);
    expect(raster.started, 2, reason: 'and no more');
  });

  testWidgets('an older bake that finishes after a newer key is dropped', (tester) async {
    final raster = _Raster(gated: true);
    final lamp = await _pump(tester, raster);
    await _settle(tester, frames: 4);
    expect(raster.started, 1);
    lamp.value = _allLitBut(cityRoadIds[0], 4);
    await tester.pump();
    await _settle(tester, frames: 4);
    expect(raster.started, 2);

    // The newer bake lands first, then the older one.
    raster.gates[1].complete();
    await _settle(tester, frames: 4);
    expect(_life(tester).baked!.covered, hasLength(15));
    raster.gates[0].complete();
    await _settle(tester, frames: 4);
    expect(_life(tester).baked!.covered, hasLength(15), reason: 'the older image never shows');
    expect(raster.images[0].debugDisposed, isTrue, reason: 'it is thrown away');
  });

  testWidgets('a stale image is not shown: the blockers go live until the new bake lands', (tester) async {
    final raster = _Raster(gated: true);
    final lamp = await _pump(tester, raster);
    await _settle(tester, frames: 4);
    raster.gates[0].complete();
    await _settle(tester, frames: 4);
    expect(_life(tester).baked, isNotNull);
    lamp.value = _allLitBut(cityRoadIds[0], 4);
    await tester.pump();
    await _settle(tester, frames: 4);
    expect(_life(tester).baked, isNull, reason: 'the key changed and the new image is not there yet');
    raster.gates[1].complete();
    await _settle(tester, frames: 4);
    expect(_life(tester).baked!.covered, hasLength(15));
  });

  testWidgets('by night there is no bake and the lamps paint as before', (tester) async {
    final raster = _Raster();
    await _pump(tester, raster, day: false);
    await _settle(tester);
    expect(raster.started, 0);
    expect(_life(tester).baked, isNull);
  });

  test('paintCityLamps skips the lamps it is told are baked, and only by day', () {
    final snapshot = _snapshot();
    final layout = CityLayout.compute(size: _bench, board: snapshot.board, rules: snapshot.rules);
    final themes = cityRoadThemes(citySeatSlots(snapshot));
    final lamps = cityLampFrame(0, layout, cityLampBuilt(CityScene.from(snapshot)), const {}, themes: themes);
    final keys = {for (final l in lamps) cityLampKey(l.roadId, l.tileIndex)};
    expect(keys, hasLength(16));
    final live = _CountingCanvas();
    paintCityLamps(live, layout, lamps, daylight: true);
    final skipped = _CountingCanvas();
    paintCityLamps(skipped, layout, lamps, daylight: true, bakedLamps: keys);
    expect(live.count(#clipPath), 16);
    expect(skipped.count(#clipPath), 0);
    expect(skipped.count(#drawLine), 0);
    expect(skipped.count(#drawPath), 0);
    // By night the set is ignored.
    final night = _CountingCanvas();
    paintCityLamps(night, layout, lamps, bakedLamps: keys);
    expect(night.count(#drawLine), 16);
  });
}
