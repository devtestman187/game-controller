import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider;
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart' show cityRoadTileCount;
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_road_theme.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';

import '../../support/all_looks.dart';
import 'city_art_support.dart';

/// Map redesign 2b: built tiles of seated roads are painted through the map view's baked built layer (pattern fill and a
/// darker edge line); unseated or unbuilt roads and the owner's stud stay as they were.

const _size = Size(960, 540);
const _studColour = Color(0xFFFF00FF);
final _boundaryKey = GlobalKey();

/// Counts the bakes the view starts and finishes; it stands in for the real raster and delegates to it.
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
  bool daylight = false,
}) async {
  if (reset) await tester.pumpWidget(const SizedBox.shrink());
  await pumpHostLook(
    tester,
    HostLook.tv,
    overrides: [cityLifeProvider.overrideWithValue(false)],
    screen: Center(
      child: RepaintBoundary(
        key: _boundaryKey,
        child: SizedBox.fromSize(
          size: _size,
          child: CityMapView(
            snapshot: snapshot,
            daylight: daylight,
            colorOf: (_) => _studColour,
            builtLayerRaster: raster.call,
          ),
        ),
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

/// Lets bakes land: real time passes for the raster, then a frame shows the result.
Future<void> _settle(WidgetTester tester, _Raster raster) async {
  for (var i = 0; i < 40; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await tester.pump();
    if (raster.started > 0 && raster.finished == raster.started && i >= 2) return;
  }
}

Future<({Uint8List rgba, int width})> _pixels(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_boundaryKey));
  final result = await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = (await image.toByteData())!;
    return (rgba: data.buffer.asUint8List(), width: image.width);
  });
  return result!;
}

Color _at(({Uint8List rgba, int width}) img, Offset p) {
  final i = (p.dy.round() * img.width + p.dx.round()) * 4;
  return Color.fromARGB(255, img.rgba[i], img.rgba[i + 1], img.rgba[i + 2]);
}

/// The summed channel difference of two colours, 0 to 765.
int _dist255(Color a, Color b) => ((a.r - b.r).abs() * 255 + (a.g - b.g).abs() * 255 + (a.b - b.b).abs() * 255).round();

CityStage _stage(CitySnapshot snapshot) =>
    CityLayout.compute(size: _size, board: snapshot.board, rules: snapshot.rules).stage;

CitySnapshot _snap(int builtOnSeat0) => cityDemoSnapshot(builtPerRoad: {0: builtOnSeat0}, lobbyPlayerIds: ['p0']);

void main() {
  testWidgets('a key change rebakes once; the same key does not rebake', (tester) async {
    final raster = _Raster();
    await _show(tester, _snap(2), raster);
    await _settle(tester, raster);
    expect(raster.started, 1);

    // The same snapshot again, and a plain rebuild: same key, no new bake.
    await _show(tester, _snap(2), raster, reset: false);
    await _settle(tester, raster);
    tester.element(find.byType(CityMapView)).markNeedsBuild();
    await tester.pump();
    await _settle(tester, raster);
    expect(raster.started, 1);

    // One more built tile: one more bake.
    await _show(tester, _snap(3), raster, reset: false);
    await _settle(tester, raster);
    expect(raster.started, 2);
    expect(raster.finished, 2);
  });

  testWidgets('a seated built tile shows the road pattern and a darker edge, not plain cream', (tester) async {
    final raster = _Raster();
    final snapshot = _snap(3);
    await _show(tester, snapshot, raster);
    await _settle(tester, raster);
    final img = await _pixels(tester);
    final stage = _stage(snapshot);
    final theme = cityRoadThemes({0: 0})[0]!;
    final cells = cityRoadCells[cityRoadIds[0]]!;

    // Sample the diamond of the middle built tile on a grid: the theme's main colour must show somewhere.
    final diamond = stage.diamond(cells[1]);
    final centre = stage.centreOf(cells[1]);
    var hitsMain = 0;
    for (var dx = -0.4; dx <= 0.4; dx += 0.1) {
      for (var dy = -0.4; dy <= 0.4; dy += 0.1) {
        final p = centre + Offset(dx * (diamond[1].dx - diamond[3].dx) / 2, dy * (diamond[2].dy - diamond[0].dy) / 2);
        if (_dist255(_at(img, p), theme.main) < 12) hitsMain++;
      }
    }
    expect(hitsMain, greaterThan(0), reason: 'the road colour of the theme is missing from the built tile');

    // The edge the last built tile shares with its unbuilt neighbour is the theme's dark line.
    final last = cells[2];
    final next = stage.centreOf(cells[3]);
    final corners = stage.diamond(last);
    final mids = [for (var i = 0; i < 4; i++) (corners[i] + corners[(i + 1) % 4]) / 2];
    mids.sort((a, b) => (a - next).distance.compareTo((b - next).distance));
    var nearDark = 1 << 30;
    for (var dx = -2; dx <= 2; dx++) {
      for (var dy = -2; dy <= 2; dy++) {
        final d = _dist255(_at(img, mids.first + Offset(dx.toDouble(), dy.toDouble())), theme.dark);
        if (d < nearDark) nearDark = d;
      }
    }
    expect(nearDark, lessThan(30), reason: 'no dark edge line at the built tile border');
  });

  testWidgets('an unseated road paints exactly as before', (tester) async {
    final raster = _Raster();
    final seated = _snap(3);
    await _show(tester, seated, raster);
    await _settle(tester, raster);
    final withLayer = await _pixels(tester);

    // The baseline: the same board with nobody seated (nothing baked, the m17 paint everywhere).
    final empty = cityDemoSnapshot();
    final baseRaster = _Raster();
    await _show(tester, empty, baseRaster);
    await _settle(tester, baseRaster);
    final baseline = await _pixels(tester);

    final stage = _stage(seated);
    for (final seat in [3, 5, 7]) {
      final cells = cityRoadCells[cityRoadIds[seat]]!;
      for (var i = 0; i < cityRoadTileCount; i++) {
        final centre = stage.centreOf(cells[i]);
        for (final shift in const [Offset.zero, Offset(10, 0), Offset(-10, 0), Offset(0, 5), Offset(0, -5)]) {
          expect(_at(withLayer, centre + shift), _at(baseline, centre + shift), reason: 'seat $seat tile $i changed');
        }
      }
    }
  });

  testWidgets('the owner stud is still drawn on a seated built tile', (tester) async {
    final raster = _Raster();
    final snapshot = _snap(3);
    await _show(tester, snapshot, raster);
    await _settle(tester, raster);
    final img = await _pixels(tester);
    final stage = _stage(snapshot);
    final centre = stage.centreOf(cityRoadCells[cityRoadIds[0]]![1]);
    var studPixels = 0;
    for (var dx = -4; dx <= 4; dx++) {
      for (var dy = -2; dy <= 2; dy++) {
        final c = _at(img, centre + Offset(dx.toDouble(), dy.toDouble()));
        if (_dist255(c, _studColour) < 200) studPixels++;
      }
    }
    expect(studPixels, greaterThan(3), reason: 'the stud colour is missing at the tile centre');
  });

  testWidgets('daylight changes the key and rebakes', (tester) async {
    final raster = _Raster();
    await _show(tester, _snap(2), raster);
    await _settle(tester, raster);
    expect(raster.started, 1);
    await _show(tester, _snap(2), raster, reset: false, daylight: true);
    await _settle(tester, raster);
    expect(raster.started, 2);
  });
}
