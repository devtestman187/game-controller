import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider, lookSettingsProvider, prefsProvider;
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_house_sprites.dart';
import 'package:party_host/src/city/art/city_house_sprites_provider.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toy_look/toy_look.dart';

import 'city_art_support.dart';
import 'house_sprites_test.dart' show fixtureSprites;

/// The New look switch turns off in the same frame as a camera step: the freed sprite images must never be drawn.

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

Widget _scope(SharedPreferences prefs, Widget child, {Future<CityHouseSprites> Function()? loader}) => ProviderScope(
  overrides: [
    prefsProvider.overrideWithValue(prefs),
    cityLifeProvider.overrideWithValue(false),
    cityHouseSpriteLoaderProvider.overrideWithValue(loader ?? fixtureSprites),
  ],
  child: child,
);

/// The fixture sprites, with the two images they hold (the day set's and the night set's) added to [images].
Future<CityHouseSprites> _recorded(List<ui.Image> images) async {
  final sprites = await fixtureSprites();
  images
    ..add(sprites.spriteFor('cog-hill', 0, daylight: true)!.image)
    ..add(sprites.spriteFor('cog-hill', 0, daylight: false)!.image);
  return sprites;
}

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
  _container(tester).read(lookSettingsProvider.notifier).setNewLook(true);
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

/// Mounts the map. With [on] the switch is turned on and the sprites must load; without it the map stays on the painter.
Future<void> _mount(
  WidgetTester tester, {
  required bool dusk,
  required CityCamera camera,
  bool on = true,
  Future<CityHouseSprites> Function()? loader,
}) async {
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    _scope(
      prefs,
      _map(dusk: dusk, camera: camera),
      loader: loader,
    ),
  );
  await _settled(tester);
  if (!on) return;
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
      _container(tester).read(lookSettingsProvider.notifier).setNewLook(false);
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
      _container(tester).read(lookSettingsProvider.notifier).setNewLook(false);
      await tester.pump();
      expect(tester.takeException(), isNull);
      await _settled(tester);
      expect(tester.takeException(), isNull);
      expect(_still(tester).houseSprites, isNull);
      final settled = await _frame(tester);

      await _mountOff(tester, dusk: dusk, camera: _camera(1.7));
      expect(await _frame(tester), orderedEquals(settled));
    });

    testWidgets('$label: switch off after the sprites load, every loaded image is disposed', (tester) async {
      final images = <ui.Image>[];
      await _mount(tester, dusk: dusk, camera: _camera(1.6), loader: () => _recorded(images));
      expect(images, hasLength(2), reason: 'the fixture: a day image and a night image');
      expect(images.map((image) => image.debugDisposed), everyElement(isFalse), reason: 'held while the switch is on');

      _container(tester).read(lookSettingsProvider.notifier).setNewLook(false);
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(_still(tester).houseSprites, isNull);
      expect(images.map((image) => image.debugDisposed), everyElement(isTrue), reason: 'freed on switch off');
    });

    testWidgets('$label: switch off while loading, the images that arrive are disposed and never drawn', (
      tester,
    ) async {
      final gate = Completer<CityHouseSprites>();
      final images = <ui.Image>[];
      await _mount(tester, dusk: dusk, camera: _camera(1.6), on: false, loader: () => gate.future);
      _container(tester).read(lookSettingsProvider.notifier).setNewLook(true);
      await tester.pump();
      _container(tester).read(lookSettingsProvider.notifier).setNewLook(false);
      await tester.pump();

      // The load that was started under the switch finishes now, after the switch went off.
      final sprites = (await tester.runAsync(() => _recorded(images)))!;
      gate.complete(sprites);
      await tester.runAsync(() => _container(tester).read(cityHouseSpritesProvider.future));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(_still(tester).houseSprites, isNull);
      expect(images, hasLength(2));
      expect(images.map((image) => image.debugDisposed), everyElement(isTrue), reason: 'disposed on arrival');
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
