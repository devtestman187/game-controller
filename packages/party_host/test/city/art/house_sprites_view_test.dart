import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider, lookSettingsProvider, prefsProvider;
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_house_sprites.dart';
import 'package:party_host/src/city/art/city_house_sprites_provider.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_painter.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toy_look/toy_look.dart';

import 'city_art_support.dart';
import 'house_sprites_test.dart' show fixtureSprites;

/// Slice B1 through the widget: CityMapView reads the sprites provider itself. The fixture day set is solid red and the
/// night set solid blue (house_sprites_test.dart), so a pixel on the first cog-hill house names the set drawn.

const _size = Size(960, 540);
final _boundaryKey = GlobalKey();

ToyLook _look() => ToyLook.build(palette: ToyPalette.sunny, tv: false);

/// The map's daylight flag; a test flips it to rebuild the same view with the other value.
late ValueNotifier<bool> _daylight;

Widget _map({required bool daylight}) {
  _daylight = ValueNotifier(daylight);
  addTearDown(_daylight.dispose);
  return ToyLookScope(
    look: _look(),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: RepaintBoundary(
          key: _boundaryKey,
          child: SizedBox.fromSize(
            size: _size,
            child: ValueListenableBuilder<bool>(
              valueListenable: _daylight,
              builder: (context, day, _) => CityMapView(snapshot: cityDemoSnapshot(), daylight: day),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Mounts the map. [scope] false has no ProviderScope at all: the map as it was before the sprites existed.
Future<void> _pump(
  WidgetTester tester, {
  required bool daylight,
  bool scope = true,
  Future<CityHouseSprites> Function()? loader,
}) async {
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  if (!scope) {
    await tester.pumpWidget(_map(daylight: daylight));
  } else {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          cityLifeProvider.overrideWithValue(false),
          if (loader != null) cityHouseSpriteLoaderProvider.overrideWithValue(loader),
        ],
        child: _map(daylight: daylight),
      ),
    );
  }
  await _settled(tester);
}

CityPainter _still(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
    .map((paint) => paint.painter)
    .whereType<CityPainter>()
    .first;

CityLifePainter _life(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
    .map((paint) => paint.painter)
    .whereType<CityLifePainter>()
    .first;

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(CityMapView)));

/// Runs [trigger], then waits for the still layer's cache to finish the build it starts.
Future<void> _afterBuild(WidgetTester tester, Future<void> Function() trigger) async {
  final cache = _still(tester).cache;
  final done = Completer<void>();
  void onBuilt() {
    if (!done.isCompleted) done.complete();
  }

  cache.addListener(onBuilt);
  await trigger();
  await tester.runAsync(() => done.future.timeout(untilBuiltTimeout));
  cache.removeListener(onBuilt);
  await tester.pump();
}

Future<void> _settled(WidgetTester tester) async {
  await tester.pump();
  await untilBuilt(tester, _still(tester).cache, _size, () {});
  await tester.pump();
}

Future<void> _switchOn(WidgetTester tester) async {
  _container(tester).read(lookSettingsProvider.notifier).setNewHouses(true);
  await tester.runAsync(
    () => _container(tester).read(cityHouseSpritesProvider.future).then<void>((_) {}, onError: (_) {}),
  );
  await tester.pump();
}

Future<Uint8List> _frame(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_boundaryKey));
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage();
    return (await image.toByteData())!.buffer.asUint8List();
  });
  return bytes!;
}

/// The colour of the middle of the first cog-hill house's image (see house_sprites_test.dart), at this view's scale.
(int, int, int) _house(Uint8List rgba) {
  final layout = CityLayout.compute(size: _size, board: cityDemoSnapshot().board, rules: cityDemoSnapshot().rules);
  final block = cityDistrictBlocks['cog-hill']!;
  final centre = layout.stage.centreOf((gx: block.gx, gy: block.gy));
  // The image's middle row sits (128/2 - 100) image px below the anchor row, at 1 tile width = 384 image px.
  final tileWidth = layout.stage.unit * 129.5;
  final y = centre.dy + (64 - 100) * tileWidth / 384;
  final i = (y.round() * _size.width.round() + centre.dx.round()) * 4;
  return (rgba[i], rgba[i + 1], rgba[i + 2]);
}

void main() {
  for (final daylight in [true, false]) {
    final name = daylight ? 'day' : 'night';

    testWidgets('switch off at $name: the frame is the map as it was, and nothing loads', (tester) async {
      await _pump(tester, daylight: daylight, scope: false);
      final before = await _frame(tester);

      var loads = 0;
      await _pump(
        tester,
        daylight: daylight,
        loader: () async {
          loads++;
          return fixtureSprites();
        },
      );
      expect(_still(tester).houseSprites, isNull);
      expect(await _frame(tester), orderedEquals(before));
      expect(loads, 0);
    });
  }

  testWidgets('switch on: day draws the day set, night the night set, and a daylight flip swaps them', (tester) async {
    await _pump(tester, daylight: true, loader: fixtureSprites);
    expect(_house(await _frame(tester)), isNot((255, 0, 0)), reason: 'painted houses until the sprites load');

    await _afterBuild(tester, () => _switchOn(tester));
    expect(_still(tester).houseSprites, isNotNull);
    expect(_house(await _frame(tester)), (255, 0, 0), reason: 'day set by day');

    // A flip gives the view a new cache: ask for it after the rebuild, and wait for its build.
    _daylight.value = false;
    await tester.pump();
    await _settled(tester);
    expect(_house(await _frame(tester)), (0, 0, 255), reason: 'night set by night');
  });

  testWidgets('glows and smoke are off only while the sprites are loaded', (tester) async {
    await _pump(tester, daylight: false, loader: fixtureSprites);
    expect(_life(tester).spritesLoaded, isFalse, reason: 'switch off');

    await _afterBuild(tester, () => _switchOn(tester));
    expect(_life(tester).spritesLoaded, isTrue, reason: 'loaded');

    await _afterBuild(tester, () async {
      _container(tester).read(lookSettingsProvider.notifier).setNewHouses(false);
      await tester.pump();
    });
    expect(_life(tester).spritesLoaded, isFalse, reason: 'switch off again');
    expect(_still(tester).houseSprites, isNull);
  });

  testWidgets('switch on while loading: the painter draws, the glows stay, until the sprites arrive', (tester) async {
    final gate = Completer<CityHouseSprites>();
    await _pump(tester, daylight: false, loader: () => gate.future);
    _container(tester).read(lookSettingsProvider.notifier).setNewHouses(true);
    await tester.pump();
    expect(_still(tester).houseSprites, isNull);
    expect(_life(tester).spritesLoaded, isFalse);

    await _afterBuild(tester, () async {
      gate.complete(fixtureSprites());
      await tester.runAsync(() => _container(tester).read(cityHouseSpritesProvider.future));
      await tester.pump();
    });
    expect(_life(tester).spritesLoaded, isTrue);
  });

  testWidgets('a failed load falls back to the painter, with its glows', (tester) async {
    await _pump(tester, daylight: false, scope: false);
    final plain = await _frame(tester);

    await _pump(tester, daylight: false, loader: () async => throw StateError('the sprites are gone'));
    await _switchOn(tester);
    expect(_container(tester).read(cityHouseSpritesProvider).hasError, isTrue);
    expect(_still(tester).houseSprites, isNull);
    expect(_life(tester).spritesLoaded, isFalse);
    expect(await _frame(tester), orderedEquals(plain), reason: 'the night map as it was, windows lit');
  });
}
