import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider, lookSettingsProvider, prefsProvider;
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_house_sprites_provider.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toy_look/toy_look.dart';

import 'city_art_support.dart';
import 'house_sprites_test.dart' show fixtureSprites;

/// The New houses switch turns off in the same frame as a camera step: the freed sprite images must never be drawn.

const _size = Size(960, 540);
final _boundaryKey = GlobalKey();

Widget _map({required bool dusk, CityCamera? camera}) => ToyLookScope(
  look: ToyLook.build(palette: ToyPalette.sunny, tv: false),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: Center(
      child: RepaintBoundary(
        key: _boundaryKey,
        child: SizedBox.fromSize(
          size: _size,
          child: CityMapView(snapshot: cityDemoSnapshot(), dusk: dusk, camera: camera),
        ),
      ),
    ),
  ),
);

Widget _scope(SharedPreferences prefs, Widget child) => ProviderScope(
  overrides: [
    prefsProvider.overrideWithValue(prefs),
    cityLifeProvider.overrideWithValue(false),
    cityHouseSpriteLoaderProvider.overrideWithValue(fixtureSprites),
  ],
  child: child,
);

CityPainter _still(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
    .map((paint) => paint.painter)
    .whereType<CityPainter>()
    .first;

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(CityMapView)));

Future<void> _settled(WidgetTester tester) async {
  await tester.pump();
  await untilBuilt(tester, _still(tester).cache, _size, () {});
  await tester.pump();
}

Future<void> _switchOn(WidgetTester tester) async {
  final cache = _still(tester).cache;
  final done = Completer<void>();
  void onBuilt() {
    if (!done.isCompleted) done.complete();
  }

  cache.addListener(onBuilt);
  _container(tester).read(lookSettingsProvider.notifier).setNewHouses(true);
  await tester.runAsync(
    () => _container(tester).read(cityHouseSpritesProvider.future).then<void>((_) {}, onError: (_) {}),
  );
  await tester.pump();
  await tester.runAsync(() => done.future.timeout(untilBuiltTimeout));
  cache.removeListener(onBuilt);
  await tester.pump();
}

Future<Uint8List> _frame(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_boundaryKey));
  return (await tester.runAsync(() async {
    final image = await boundary.toImage();
    return (await image.toByteData())!.buffer.asUint8List();
  }))!;
}

CityCamera _camera(double zoom) {
  final block = cityDistrictBlocks['cog-hill']!;
  final stage = CityLayout.compute(size: _size, board: cityDemoSnapshot().board, rules: cityDemoSnapshot().rules).stage;
  return CityCamera(
    tileWidth: stage.unit * cityTileUnits * zoom,
    focus: cityCellCentreUnits((gx: block.gx, gy: block.gy)),
    at: const Offset(380, 300),
  );
}

Future<void> _mount(WidgetTester tester, {required bool dusk, required CityCamera camera}) async {
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(_scope(prefs, _map(dusk: dusk, camera: camera)));
  await _settled(tester);
  await _switchOn(tester);
  expect(_still(tester).houseSprites, isNotNull, reason: 'guard: the sprites are loaded');
}

Future<void> _remount(WidgetTester tester, {required bool dusk, required CityCamera camera}) async {
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(_scope(prefs, _map(dusk: dusk, camera: camera)));
}

void main() {
  for (final dusk in [true, false]) {
    final label = dusk ? 'night' : 'day';
    testWidgets('$label: switch off, then a camera step, in one frame', (tester) async {
      await _mount(tester, dusk: dusk, camera: _camera(1.6));
      _container(tester).read(lookSettingsProvider.notifier).setNewHouses(false);
      await _remount(tester, dusk: dusk, camera: _camera(1.7));
      expect(tester.takeException(), isNull);
      await _settled(tester);
      expect(tester.takeException(), isNull);
      expect(_still(tester).houseSprites, isNull);
      final settled = await _frame(tester);

      // The reference: the same camera, the switch never on.
      await _mountOff(tester, dusk: dusk, camera: _camera(1.7));
      expect(await _frame(tester), orderedEquals(settled));
    });

    testWidgets('$label: a camera step, then switch off, in one frame', (tester) async {
      await _mount(tester, dusk: dusk, camera: _camera(1.6));
      await _remount(tester, dusk: dusk, camera: _camera(1.7));
      _container(tester).read(lookSettingsProvider.notifier).setNewHouses(false);
      await tester.pump();
      expect(tester.takeException(), isNull);
      await _settled(tester);
      expect(tester.takeException(), isNull);
      expect(_still(tester).houseSprites, isNull);
      final settled = await _frame(tester);

      await _mountOff(tester, dusk: dusk, camera: _camera(1.7));
      expect(await _frame(tester), orderedEquals(settled));
    });
  }
}

Future<void> _mountOff(WidgetTester tester, {required bool dusk, required CityCamera camera}) async {
  await tester.pumpWidget(const SizedBox());
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(_scope(prefs, _map(dusk: dusk, camera: camera)));
  await _settled(tester);
}
