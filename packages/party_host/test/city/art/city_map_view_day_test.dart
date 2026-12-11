import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider;
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_marks.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';

import '../../support/all_looks.dart';
import 'city_art_support.dart';

/// The two title hooks of CityMapView (startseq slice 2b): `daylight`, a sunny palette for the backdrop, the grass and the
/// roads, and `showNames`, the district and Center Plaza name pills. Both default to the map as it was.

const _size = Size(960, 540);
final _boundaryKey = GlobalKey();

Future<void> _pump(WidgetTester tester, {bool? daylight, bool? showNames}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHostLook(
    tester,
    HostLook.tv,
    overrides: [cityLifeProvider.overrideWithValue(false)],
    screen: Center(
      child: RepaintBoundary(
        key: _boundaryKey,
        child: SizedBox.fromSize(
          size: _size,
          child: CityMapView(snapshot: cityDemoSnapshot(), daylight: daylight ?? false, showNames: showNames ?? true),
        ),
      ),
    ),
  );
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1.0;
  tester.element(find.byType(CityMapView)).markNeedsBuild();
  await tester.pump();
  final painter = tester
      .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
      .map((paint) => paint.painter)
      .whereType<CityPainter>()
      .first;
  await untilBuilt(tester, painter.cache, _size, () {});
  await tester.pump();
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

({int r, int g, int b}) _at(({Uint8List rgba, int width}) img, Offset p) {
  final i = (p.dy.round() * img.width + p.dx.round()) * 4;
  return (r: img.rgba[i], g: img.rgba[i + 1], b: img.rgba[i + 2]);
}

CityLayout _layout() {
  final snapshot = cityDemoSnapshot();
  return CityLayout.compute(size: _size, board: snapshot.board, rules: snapshot.rules);
}

void main() {
  testWidgets('the map is the night map unless asked: daylight off, names on', (tester) async {
    await _pump(tester);
    final view = tester.widget<CityMapView>(find.byType(CityMapView));
    expect(view.daylight, isFalse);
    expect(view.showNames, isTrue);
  });

  group('daylight', () {
    testWidgets('a grass tile (on no road, district or prop) is green-dominant', (tester) async {
      await _pump(tester, daylight: true);
      final c = _at(await _pixels(tester), _layout().stage.centreOf((gx: 6, gy: 0)));
      expect(c.g, greaterThan(c.r + 30), reason: '$c');
      expect(c.g, greaterThan(c.b + 30), reason: '$c');
    });

    testWidgets('the backdrop is a sky blue', (tester) async {
      await _pump(tester, daylight: true);
      final c = _at(await _pixels(tester), const Offset(6, 6));
      expect(c.b, greaterThan(c.r + 40), reason: '$c');
      expect(c.b, greaterThan(200), reason: '$c');
      expect(c.g, greaterThan(c.r), reason: '$c');
    });

    testWidgets('a road tile is a light grey: bright, and its channels within 30 of each other', (tester) async {
      await _pump(tester, daylight: true);
      final c = _at(await _pixels(tester), _layout().stage.centreOf(cityRoadCells['cog-hill']![1]));
      final channels = [c.r, c.g, c.b];
      expect(channels.reduce((a, b) => a < b ? a : b), greaterThan(170), reason: '$c');
      expect(channels.reduce((a, b) => a > b ? a : b) - channels.reduce((a, b) => a < b ? a : b), lessThan(30));
    });

    testWidgets('the night map keeps its navy backdrop and board', (tester) async {
      await _pump(tester);
      final img = await _pixels(tester);
      final back = _at(img, const Offset(6, 6));
      expect(back.b, greaterThan(back.g + 20), reason: '$back');
      expect(back.r, lessThan(60), reason: '$back');
      final board = _at(img, _layout().stage.centreOf((gx: 6, gy: 0)));
      expect(board.g, lessThan(board.b - 30), reason: '$board');
    });
  });

  group('showNames', () {
    /// The pixel just inside each pill's left end, the Plaza's first then the four districts'.
    List<Offset> spots() => [
      for (final rect in cityNamePillRects(_layout().stage, phone: false, pixelRatio: 1))
        Offset(rect.left + rect.height * 0.3, rect.center.dy),
    ];

    testWidgets('on: no Plaza pill is drawn, so the Plaza spot shows the map as it does with names off', (
      tester,
    ) async {
      await _pump(tester, daylight: true);
      final named = await _pixels(tester);
      await _pump(tester, daylight: true, showNames: false);
      final bare = await _pixels(tester);
      expect(_at(named, spots().first), _at(bare, spots().first), reason: 'a Plaza pill is drawn at ${spots().first}');
    });

    testWidgets('off: each district pill spot shows the map instead', (tester) async {
      await _pump(tester, daylight: true);
      final named = await _pixels(tester);
      await _pump(tester, daylight: true, showNames: false);
      final bare = await _pixels(tester);
      expect(spots(), hasLength(5));
      for (final spot in spots().skip(1)) {
        expect(_at(bare, spot), isNot(_at(named, spot)), reason: 'a pill is still drawn at $spot');
      }
    });
  });
}
