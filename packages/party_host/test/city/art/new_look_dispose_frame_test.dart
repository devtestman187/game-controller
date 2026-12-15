import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider, lookSettingsProvider, prefsProvider;
import 'package:party_host/src/city/art/city_house_sprites_provider.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_pawn_sprites.dart';
import 'package:party_host/src/city/art/city_prop_sprites.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toy_look/toy_look.dart';

import 'house_sprites_test.dart' show fixtureSprites;

/// Batch 4E, condition C1: when New look goes off, the houses, props and pawns free their images the moment the switch
/// flips, while the map's painters of the frame on screen may still hold them. A paint that lands before the map has
/// rebuilt must not draw a freed image (a debug assert, or an error).

const _manifestPath = '../../assets/images/city/props/manifest.json';
const _size = Size(960, 540);
const _colors = ['blue', 'orange', 'purple', 'teal', 'pink', 'yellow'];
const _accessories = ['ears', 'antenna', 'bow', 'cap', 'tuft', 'crown'];
const _faces = ['smile', 'blink', 'happy', 'oops'];

Future<ui.Image> _dot() async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(const Rect.fromLTWH(0, 0, 8, 8), Paint()..color = const Color(0xFF808080));
  final picture = recorder.endRecording();
  final image = await picture.toImage(8, 8);
  picture.dispose();
  return image;
}

Future<CityPawnSprites> _pawns() async {
  final image = await _dot();
  const rect = Rect.fromLTWH(190, 296, 8, 8);
  final set = <String, CityPawnSprite>{};
  void put(String key) => set[key] = (image: image, rect: rect);
  put('shadow');
  for (final c in _colors) {
    put('body_$c');
    put('acc_ears_$c');
  }
  for (final f in _faces) {
    put('face_$f');
  }
  put('acc_cap');
  return CityPawnSprites(
    day: Map.of(set),
    night: {...set, 'lantern': (image: image, rect: rect)},
    colors: _colors,
    accessories: _accessories,
    faces: _faces,
  );
}

Future<CityPropSprites> _props() async {
  final image = await _dot();
  final json = jsonDecode(File(_manifestPath).readAsStringSync()) as Map<String, Object?>;
  final placements = [
    for (final p in json['placements']! as List<Object?>) CityPropPlacement.fromJson(p! as Map<String, Object?>),
  ];
  final sprites = {
    for (final name in {for (final p in placements) p.sprite}) name: (image: image, anchor: const Offset(4, 4)),
  };
  return CityPropSprites(day: sprites, night: sprites, placements: placements);
}

/// Every painter the map hands to a CustomPaint (painter and foreground painter).
List<CustomPainter> _painters(WidgetTester tester) => [
  for (final paint in tester.widgetList<CustomPaint>(
    find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)),
  ))
    ...[paint.painter, paint.foregroundPainter].whereType<CustomPainter>(),
];

void main() {
  testWidgets(
    'switch off with the life ticker running: no frame, and no paint before the rebuild, draws a freed image',
    (tester) async {
      tester.view.physicalSize = _size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            prefsProvider.overrideWithValue(prefs),
            cityLifeProvider.overrideWithValue(true),
            cityHouseSpriteLoaderProvider.overrideWithValue(fixtureSprites),
            cityPropSpriteLoaderProvider.overrideWithValue(_props),
            cityPawnSpriteLoaderProvider.overrideWithValue(_pawns),
          ],
          child: ToyLookScope(
            look: ToyLook.build(palette: ToyPalette.sunny, tv: false),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Center(
                child: SizedBox.fromSize(
                  size: _size,
                  child: CityMapView(
                    snapshot: cityDemoSnapshot(builtPerRoad: {0: 3, 2: 2}, lobbyPlayerIds: ['p0', 'p1']),
                    dusk: true,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final container = ProviderScope.containerOf(tester.element(find.byType(CityMapView)));
      container.read(lookSettingsProvider.notifier).setNewLook(true);
      await tester.runAsync(() async {
        for (final load in [
          container.read(cityHouseSpritesProvider.future),
          container.read(cityPropSpritesProvider.future),
          container.read(cityPawnSpritesProvider.future),
        ]) {
          await load.then<void>((_) {}, onError: (_) {});
        }
      });
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(container.read(cityPawnSpritesProvider).value, isNotNull, reason: 'the pawns are loaded and on screen');
      final onScreen = _painters(tester);
      expect(onScreen, isNotEmpty);

      container.read(lookSettingsProvider.notifier).setNewLook(false);
      // The switch has flipped and the map has not rebuilt: a paint of the painters on screen now must not throw.
      for (final painter in onScreen) {
        final recorder = ui.PictureRecorder();
        painter.paint(ui.Canvas(recorder), _size);
        recorder.endRecording().dispose();
      }
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull);
      expect(container.read(cityPawnSpritesProvider).value, isNull, reason: 'off: nothing held');
    },
  );
}
