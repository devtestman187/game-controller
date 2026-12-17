import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider, lookSettingsProvider, prefsProvider;
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_house_sprites.dart';
import 'package:party_host/src/city/art/city_house_sprites_provider.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_pawn_sprites.dart';
import 'package:party_host/src/city/art/city_prop_sprites.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toy_look/toy_look.dart';

/// The sprite providers are families keyed by (time of day, decode size): a dusk swap keeps drawing the old set until the
/// new one lands and then frees it; a camera glide from the fit to the opening zoom never asks for a second size.

final _keys = [
  for (final district in ['cog', 'pepper', 'lantern', 'plum'])
    for (var i = 0; i < 4; i++) '${district}_$i',
];

Future<ui.Image> _solid(Color colour) async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(const Rect.fromLTWH(0, 0, 8, 8), Paint()..color = colour);
  final picture = recorder.endRecording();
  final image = await picture.toImage(8, 8);
  picture.dispose();
  return image;
}

/// Houses with one set only: the [daylight] one holds [image], the other is empty (as the loader does for one time of day).
CityHouseSprites _houses(ui.Image image, {required bool daylight}) {
  final Map<String, CityHouseSprite> set = {for (final key in _keys) key: (image: image, anchor: const Offset(4, 4))};
  return CityHouseSprites(day: daylight ? set : const {}, night: daylight ? const {} : set, tilePx: 384);
}

Widget _app(ValueListenable<bool> daylight, {ValueListenable<CityCamera?>? camera}) => ToyLookScope(
  look: ToyLook.build(palette: ToyPalette.sunny, tv: false),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: ValueListenableBuilder<bool>(
      valueListenable: daylight,
      builder: (context, day, _) => ValueListenableBuilder<CityCamera?>(
        valueListenable: camera ?? ValueNotifier<CityCamera?>(null),
        builder: (context, cam, _) => CityMapView(snapshot: cityDemoSnapshot(), daylight: day, camera: cam),
      ),
    ),
  ),
);

CityPainter _still(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
    .map((paint) => paint.painter)
    .whereType<CityPainter>()
    .first;

Future<void> _frames(WidgetTester tester, [int n = 4]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

/// Mounts [app] with the keyed loaders given and turns the New look on.
Future<void> _mount(
  WidgetTester tester,
  Widget app, {
  required Size physical,
  required double ratio,
  required Future<CityHouseSprites> Function(CitySpriteKey) houses,
  required Future<CityPropSprites> Function(CitySpriteKey) props,
  required Future<CityPawnSprites> Function(CitySpriteKey) pawns,
}) async {
  tester.view.physicalSize = physical;
  tester.view.devicePixelRatio = ratio;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        cityLifeProvider.overrideWithValue(false),
        cityHouseSpriteKeyLoaderProvider.overrideWithValue(houses),
        cityPropSpriteKeyLoaderProvider.overrideWithValue(props),
        cityPawnSpriteKeyLoaderProvider.overrideWithValue(pawns),
      ],
      child: app,
    ),
  );
  await tester.pump();
  ProviderScope.containerOf(tester.element(find.byType(CityMapView)))
      .read(lookSettingsProvider.notifier)
      .setNewLook(true);
  await _frames(tester);
}

void main() {
  testWidgets('dusk: the old set keeps drawing until the new one lands, then it is freed after a frame', (
    tester,
  ) async {
    final dayImage = (await tester.runAsync(() => _solid(const Color(0xFFFF0000))))!;
    final nightImage = (await tester.runAsync(() => _solid(const Color(0xFF0000FF))))!;
    final nightGate = Completer<CityHouseSprites>();
    final asked = <CitySpriteKey>[];
    final daylight = ValueNotifier<bool>(true);
    addTearDown(daylight.dispose);

    await _mount(
      tester,
      _app(daylight),
      physical: const Size(2868, 1320),
      ratio: 3,
      houses: (key) {
        asked.add(key);
        return key.daylight! ? Future.value(_houses(dayImage, daylight: true)) : nightGate.future;
      },
      props: (_) => Completer<CityPropSprites>().future,
      pawns: (_) => Completer<CityPawnSprites>().future,
    );
    expect(asked.map((key) => key.daylight), [true], reason: 'by day only the day set is asked for');
    expect(_still(tester).houseSprites!.spriteFor('cog-hill', 0, daylight: true)!.image, same(dayImage));

    daylight.value = false;
    await _frames(tester);
    expect(asked.map((key) => key.daylight), [true, false], reason: 'dusk asks for the night set');
    final during = _still(tester).houseSprites;
    expect(during, isNotNull, reason: 'no flash to the painter houses while the night set loads');
    expect(
      during!.spriteFor('cog-hill', 0, daylight: false)?.image,
      same(dayImage),
      reason: 'the old set is still what is drawn',
    );
    expect(dayImage.debugDisposed, isFalse, reason: 'the old set is held until the new one lands');

    nightGate.complete(_houses(nightImage, daylight: false));
    await _frames(tester, 2);
    expect(_still(tester).houseSprites!.spriteFor('cog-hill', 0, daylight: false)!.image, same(nightImage));
    await _frames(tester);
    expect(dayImage.debugDisposed, isTrue, reason: 'the old set is freed after a frame');
    expect(nightImage.debugDisposed, isFalse, reason: 'the new set stays');
  });

  testWidgets('a camera glide from the fit to the opening zoom asks for one size per group, at least the widest tile', (
    tester,
  ) async {
    final image = (await tester.runAsync(() => _solid(const Color(0xFF00FF00))))!;
    final houses = <CitySpriteKey>[], props = <CitySpriteKey>[], pawns = <CitySpriteKey>[];
    final daylight = ValueNotifier<bool>(true);
    final camera = ValueNotifier<CityCamera?>(null);
    addTearDown(daylight.dispose);
    addTearDown(camera.dispose);

    // iPhone host: 956 x 440 logical at 3x. The fit tile is 129.5 x 0.40741 = 52.76 logical; the opening zoom is 1.2 times
    // that, 63.3; the map screen's tile is 80 logical = 240 physical, the widest of all: the bucket is 256.
    await _mount(
      tester,
      _app(daylight, camera: camera),
      physical: const Size(2868, 1320),
      ratio: 3,
      houses: (key) {
        houses.add(key);
        return Future.value(_houses(image, daylight: key.daylight!));
      },
      props: (key) {
        props.add(key);
        return Completer<CityPropSprites>().future;
      },
      pawns: (key) {
        pawns.add(key);
        return Completer<CityPawnSprites>().future;
      },
    );
    const fitTile = 129.5 * 440 / 1080;
    for (var step = 1; step <= 5; step++) {
      camera.value = CityCamera(
        tileWidth: fitTile * (1 + 0.2 * step / 5),
        focus: cityCellCentreUnits(const (gx: 10, gy: 10)),
        at: const Offset(478, 220),
      );
      await _frames(tester, 2);
    }
    expect(houses, [(daylight: true, target: 256)]);
    expect(props, [(daylight: true, target: 256)]);
    expect(pawns, [(daylight: null, target: 256)], reason: 'the pawns use both sets');
    expect(houses.single.target!, greaterThanOrEqualTo(240), reason: 'at least the 80 dp tile in physical px');
    expect(houses.single.target!, greaterThanOrEqualTo(fitTile * 1.2 * 3), reason: 'at least the opening zoom tile');
  });
}
