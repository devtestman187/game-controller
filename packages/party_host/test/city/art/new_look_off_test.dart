import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider, lookSettingsProvider, prefsProvider;
import 'package:party_host/src/city/art/city_house_sprites_provider.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toy_look/toy_look.dart';

import 'city_art_support.dart';
import 'house_sprites_test.dart' show fixtureSprites;

/// The switch-off promise over the whole map (New look, slice B). With the switch off, or on and then off again, the
/// frame is the frame the map drew before the switch existed, by day and by night. The switch-on flip also changes the
/// big-tree sprite key (and only that key, with no lit lamps).

const _size = Size(960, 540);
final _boundaryKey = GlobalKey();

ToyLook _look() => ToyLook.build(palette: ToyPalette.sunny, tv: false);

/// Two seated players and one away token (seat 2, built road): one absent pawn among the present ones.
final _snapshot = cityDemoSnapshot(builtPerRoad: {0: 3, 2: 2}, lobbyPlayerIds: ['p0', 'p1']);

/// Mounts the whole map (still layer, dusk tint, life layer, overlay). [scope] false has no ProviderScope at all.
Future<void> _pump(WidgetTester tester, {required bool dusk, bool scope = true}) async {
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  _built = _Raster();
  _blockers = _Raster();
  final map = ToyLookScope(
    look: _look(),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: RepaintBoundary(
          key: _boundaryKey,
          child: SizedBox.fromSize(
            size: _size,
            child: CityMapView(
              snapshot: _snapshot,
              daylight: !dusk,
              dusk: dusk,
              builtLayerRaster: _built.call,
              blockerRaster: _blockers.call,
            ),
          ),
        ),
      ),
    ),
  );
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
          cityHouseSpriteLoaderProvider.overrideWithValue(fixtureSprites),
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

int _treeBuilds(WidgetTester tester) => (tester.state(find.byType(CityMapView)) as dynamic).treeSpriteBuildCount as int;

int _glowBuilds(WidgetTester tester) => (tester.state(find.byType(CityMapView)) as dynamic).glowRebuildCount as int;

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

  bool get idle => started == finished;
}

/// One counter per baked layer of the mounted map; [_settled] waits until both are idle and the glow has landed.
_Raster _built = _Raster();
_Raster _blockers = _Raster();

Future<void> _settled(WidgetTester tester) async {
  await tester.pump();
  await untilBuilt(tester, _still(tester).cache, _size, () {});
  await tester.pump();
  // The built layer and the glow bake their images off the frame loop, and the new layer fades in over the old one. A
  // frame taken before they land differs by a rounding step at night, so both sides wait the same: poll the bakes in
  // real time (bounded, about 10 s at most), then let the fade run in fake time. The compare after it stays exact.
  var quietPolls = 0;
  for (var i = 0; i < 200 && quietPolls < 3; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    final glowDone = (tester.state(find.byType(CityMapView)) as dynamic).glowBakeFinished as bool;
    quietPolls = (_built.idle && _blockers.idle && glowDone) ? quietPolls + 1 : 0;
  }
  expect(quietPolls, 3, reason: 'the bakes finished within the bound');
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(seconds: 1));
  }
}

/// Turns the switch to [on] and waits for the sprites (when on) to load and the view to take them.
Future<void> _setSwitch(WidgetTester tester, {required bool on}) async {
  _container(tester).read(lookSettingsProvider.notifier).setNewLook(on);
  if (on) {
    await tester.runAsync(
      () => _container(tester).read(cityHouseSpritesProvider.future).then<void>((_) {}, onError: (_) {}),
    );
  }
  await tester.pump();
  await _settled(tester);
}

Future<Uint8List> _frame(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_boundaryKey));
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage();
    return (await image.toByteData())!.buffer.asUint8List();
  });
  return bytes!;
}

void main() {
  for (final dusk in [false, true]) {
    final name = dusk ? 'night' : 'day';

    testWidgets('$name: the switch off is the frame the map drew before the switch', (tester) async {
      await _pump(tester, dusk: dusk, scope: false);
      final before = await _frame(tester);

      await _pump(tester, dusk: dusk);
      final asToday = await _frame(tester);
      await _setSwitch(tester, on: false);
      expect(await _frame(tester), orderedEquals(before), reason: 'the switch is off by default');
      expect(asToday, orderedEquals(before));
    });

    testWidgets('$name: switch on, then off again, draws the never-on frame', (tester) async {
      await _pump(tester, dusk: dusk);
      final neverOn = await _frame(tester);

      await _setSwitch(tester, on: true);
      await _setSwitch(tester, on: false);
      expect(await _frame(tester), orderedEquals(neverOn));
    });
  }

  testWidgets('the switch flip changes the tree-sprite key once; identical frames rebuild nothing', (tester) async {
    await _pump(tester, dusk: true);
    final glowBefore = _glowBuilds(tester);
    final treesBefore = _treeBuilds(tester);

    await _setSwitch(tester, on: true);
    expect(_treeBuilds(tester), treesBefore + 1, reason: 'the switch is in the tree-sprite key');

    final treesOn = _treeBuilds(tester);
    tester.element(find.byType(CityMapView)).markNeedsBuild();
    await _settled(tester);
    expect(_treeBuilds(tester), treesOn, reason: 'the same frame keeps its sprites');
    expect(_glowBuilds(tester), glowBefore, reason: 'no lit lamps, no glow field');
  });
}
