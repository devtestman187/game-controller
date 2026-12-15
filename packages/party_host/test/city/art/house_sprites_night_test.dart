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

/// Slice B2: at night with the house sprites loaded, the dusk tint has the houses cut out of it, so the baked night
/// lighting is not darkened twice. The fixture night set is solid blue (house_sprites_test.dart): a pixel on a house names
/// whether the tint lies over it. A day-and-night pair of solid sprites at one colour is built here for the lift test.

const _size = Size(960, 540);
final _boundaryKey = GlobalKey();

ToyLook _look() => ToyLook.build(palette: ToyPalette.sunny, tv: false);

Widget _map({required bool dusk, bool lights = false, CityCamera? camera}) => ToyLookScope(
  look: _look(),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: Center(
      child: RepaintBoundary(
        key: _boundaryKey,
        child: SizedBox.fromSize(
          size: _size,
          child: CityMapView(snapshot: cityDemoSnapshot(), dusk: dusk, lights: lights, camera: camera),
        ),
      ),
    ),
  ),
);

/// Mounts the night map. [scope] false has no ProviderScope: the map as it was before the sprites existed.
Future<void> _pump(
  WidgetTester tester, {
  required bool dusk,
  bool lights = false,
  CityCamera? camera,
  bool scope = true,
  Future<CityHouseSprites> Function()? loader,
}) async {
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final map = _map(dusk: dusk, lights: lights, camera: camera);
  if (!scope) {
    await tester.pumpWidget(map);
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
        child: map,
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

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(CityMapView)));

Future<void> _settled(WidgetTester tester) async {
  await tester.pump();
  await untilBuilt(tester, _still(tester).cache, _size, () {});
  await tester.pump();
}

/// Turns the switch on and waits for the sprites and for the still layer's rebuild with them.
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
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage();
    return (await image.toByteData())!.buffer.asUint8List();
  });
  return bytes!;
}

(int, int, int) _px(Uint8List rgba, int x, int y) {
  final i = (y * _size.width.round() + x) * 4;
  return (rgba[i], rgba[i + 1], rgba[i + 2]);
}

/// Where the fixture sprite of the house on [cell] lands: its anchor (64, 100) on the tile centre, 384 image px to a
/// tile width, 128 px square (the spec's math, written out here rather than asked of the code).
Rect _spriteRect(CityLayout layout, CityCell cell) {
  final scale = cityTileUnits * layout.stage.unit / 384;
  final centre = layout.stage.centreOf(cell);
  return Rect.fromLTWH(centre.dx - 64 * scale, centre.dy - 100 * scale, 128 * scale, 128 * scale);
}

CityLayout _layout({CityCamera? camera}) =>
    CityLayout.compute(size: _size, board: cityDemoSnapshot().board, rules: cityDemoSnapshot().rules, camera: camera);

/// The first cog-hill house's rect on [layout].
Rect _firstHouse(CityLayout layout) {
  final block = cityDistrictBlocks['cog-hill']!;
  return _spriteRect(layout, (gx: block.gx, gy: block.gy));
}

/// A pan and a zoom: tiles 1.6 times as wide as the whole-map stage's, the first cog-hill house shown left of the middle.
CityCamera _camera() {
  final block = cityDistrictBlocks['cog-hill']!;
  return CityCamera(
    tileWidth: _layout().stage.unit * cityTileUnits * 1.6,
    focus: cityCellCentreUnits((gx: block.gx, gy: block.gy)),
    at: const Offset(380, 300),
  );
}

Future<ui.Image> _solid(Color colour) async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(const Rect.fromLTWH(0, 0, 128, 128), Paint()..color = colour);
  final picture = recorder.endRecording();
  final image = await picture.toImage(128, 128);
  picture.dispose();
  return image;
}

/// Day and night sets of 16 solid [colour] sprites, anchor (64, 100), 384 px to a tile width.
Future<CityHouseSprites> _solidSprites(Color colour) async {
  final image = await _solid(colour);
  final keys = [
    for (final district in ['cog', 'pepper', 'lantern', 'plum'])
      for (var i = 0; i < 4; i++) '${district}_$i',
  ];
  return CityHouseSprites(
    day: {for (final k in keys) k: (image: image, anchor: const Offset(64, 100))},
    night: {for (final k in keys) k: (image: image, anchor: const Offset(64, 100))},
    tilePx: 384,
  );
}

/// The blend of [tint] over [ground] (opaque), per channel, rounded.
(int, int, int) _tinted((int, int, int) ground, Color tint) {
  int mix(int g, double t) => (t * 255 * tint.a + g * (1 - tint.a)).round();
  return (mix(ground.$1, tint.r), mix(ground.$2, tint.g), mix(ground.$3, tint.b));
}

void expectNear((int, int, int) actual, (int, int, int) expected, {int by = 2, String? reason}) {
  expect(
    (actual.$1 - expected.$1).abs() <= by &&
        (actual.$2 - expected.$2).abs() <= by &&
        (actual.$3 - expected.$3).abs() <= by,
    isTrue,
    reason: '${reason ?? 'pixel'}: $actual is not within $by of $expected',
  );
}

void main() {
  testWidgets('night with sprites loaded: a window pixel is the sprite pixel, untinted', (tester) async {
    await _pump(tester, dusk: true, loader: fixtureSprites);
    await _switchOn(tester);
    final rect = _firstHouse(_layout());
    final rgba = await _frame(tester);
    expect(_px(rgba, rect.center.dx.round(), rect.center.dy.round()), (0, 0, 255));
    expect(_px(rgba, rect.left.round() + 3, rect.center.dy.round()), (0, 0, 255), reason: 'just inside the edge');
    expect(_px(rgba, rect.left.round() - 3, rect.center.dy.round()), isNot((0, 0, 255)), reason: 'just outside');
  });

  testWidgets('a ground pixel next to a house edge is today\'s tinted ground', (tester) async {
    await _pump(tester, dusk: false, loader: fixtureSprites);
    await _switchOn(tester);
    final rect = _firstHouse(_layout());
    final x = rect.left.round() - 3, y = rect.center.dy.round();
    final untinted = _px(await _frame(tester), x, y);

    await _pump(tester, dusk: true, loader: fixtureSprites);
    await _switchOn(tester);
    expectNear(_px(await _frame(tester), x, y), _tinted(untinted, cityDuskTint), reason: 'ground beside the house');
  });

  testWidgets('the cut still lines up after a pan and a zoom', (tester) async {
    final camera = _camera();
    await _pump(tester, dusk: true, camera: camera, loader: fixtureSprites);
    await _switchOn(tester);
    final rect = _firstHouse(_layout(camera: camera));
    expect(rect.width, greaterThan(_firstHouse(_layout()).width * 1.5), reason: 'guard: the camera zoomed in');
    expect(rect.right, lessThan(_size.width), reason: 'guard: the house is on screen');
    final rgba = await _frame(tester);
    final y = rect.center.dy.round();
    expect(_px(rgba, rect.center.dx.round(), y), (0, 0, 255));
    expect(_px(rgba, rect.left.round() + 3, y), (0, 0, 255), reason: 'just inside the left edge');
    expect(_px(rgba, rect.right.round() - 3, y), (0, 0, 255), reason: 'just inside the right edge');
    expect(_px(rgba, rect.left.round() - 3, y), isNot((0, 0, 255)), reason: 'just outside the left edge');
    expect(_px(rgba, rect.right.round() + 3, y), isNot((0, 0, 255)), reason: 'just outside the right edge');
  });

  testWidgets('switch off at night: the same widget tree and pixels as before the sprites existed', (tester) async {
    await _pump(tester, dusk: true, scope: false);
    final before = await _frame(tester);

    await _pump(tester, dusk: true, loader: fixtureSprites);
    expect(_still(tester).houseSprites, isNull);
    expect(await _frame(tester), orderedEquals(before));
    final tint = find.byKey(cityDuskTintKey);
    expect(
      find.descendant(of: tint, matching: find.byType(ColoredBox)),
      findsOneWidget,
      reason: 'the plain tint box',
    );
    expect(find.descendant(of: tint, matching: find.byType(RepaintBoundary)), findsNothing);
  });

  testWidgets('switch on at night: the tint is a cut-out painter, not the plain box', (tester) async {
    await _pump(tester, dusk: true, loader: fixtureSprites);
    await _switchOn(tester);
    final tint = find.byKey(cityDuskTintKey);
    expect(tint, findsOneWidget);
    expect(find.descendant(of: tint, matching: find.byType(ColoredBox)), findsNothing);
  });

  for (final art in [
    (name: 'bright', colour: const Color(0xFF0000FF)),
    (name: 'mid', colour: const Color(0xFF00005A)),
  ]) {
    testWidgets(
      'night frame with lights on: ${art.name} sprite pixels lift at most 0.25 V, at most 3 levels past 235',
      timeout: const Timeout(Duration(seconds: 100)),
      (tester) async {
        Future<Uint8List> render({required bool lights}) async {
          await _pump(tester, dusk: true, lights: lights, loader: () => _solidSprites(art.colour));
          await _switchOn(tester);
          for (var i = 0; i < 6; i++) {
            await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
            await tester.pump(const Duration(milliseconds: 100));
          }
          await tester.pump(const Duration(milliseconds: 600));
          return _frame(tester);
        }

        final unlit = await render(lights: false);
        final lit = await render(lights: true);
        final layout = _layout();
        var changedAnywhere = 0;
        for (var i = 0; i < _size.width.round() * _size.height.round(); i++) {
          if (lit[i * 4] != unlit[i * 4] || lit[i * 4 + 1] != unlit[i * 4 + 1] || lit[i * 4 + 2] != unlit[i * 4 + 2]) {
            changedAnywhere++;
          }
        }
        expect(changedAnywhere, greaterThan(0), reason: 'guard: the lights change the frame somewhere');
        var checked = 0;
        var maxLiftV = 0.0;
        var maxLiftLevels = 0;
        for (final block in cityDistrictBlocks.values) {
          for (final offset in const [(0, 0), (1, 0), (0, 1), (1, 1)]) {
            final rect = _spriteRect(layout, (gx: block.gx + offset.$1, gy: block.gy + offset.$2)).deflate(2);
            for (var y = rect.top.ceil(); y < rect.bottom.floor(); y++) {
              for (var x = rect.left.ceil(); x < rect.right.floor(); x++) {
                final o = (y * _size.width.round() + x) * 4;
                int v(Uint8List b) => [b[o], b[o + 1], b[o + 2]].reduce((a, c) => a > c ? a : c);
                final lift = v(lit) - v(unlit);
                checked++;
                if (lift / 255 > maxLiftV) maxLiftV = lift / 255;
                if (v(unlit) > 235 && lift > maxLiftLevels) maxLiftLevels = lift;
              }
            }
          }
        }
        expect(checked, greaterThan(1000), reason: 'guard: house pixels were compared');
        expect(maxLiftV, lessThanOrEqualTo(0.25), reason: 'no sprite pixel lifts more than 0.25 V');
        expect(maxLiftLevels, lessThanOrEqualTo(3), reason: 'art past 235 lifts at most 3 levels');
      },
    );
  }
}
