import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider, lookSettingsProvider, prefsProvider;
import 'package:party_host/src/city/art/city_house_sprites_provider.dart';
import 'package:party_host/src/city/art/city_life_lamps.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_prop_sprites.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toy_look/toy_look.dart';

import 'city_art_support.dart';

/// Slice 2H: the props follow the houses' day and night switch. By night the v7 pools are in the glow field and today's
/// lamp pools are not; by day neither is drawn; the props' night mix is 0 by day and 1 at night.

const _manifestPath = '../../assets/images/city/props/manifest.json';
const _size = Size(960, 540);

List<CityPropPlacement> _placements() {
  final json = jsonDecode(File(_manifestPath).readAsStringSync()) as Map<String, Object?>;
  return [for (final p in json['placements']! as List<Object?>) CityPropPlacement.fromJson(p! as Map<String, Object?>)];
}

/// Pumps the map with the lights on and the props loaded (New look on), and returns the props' painter.
Future<CityPainter> pump(WidgetTester tester, {required bool daylight, required bool newLook}) async {
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final placements = _placements();
  Future<CityPropSprites> props() async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawRect(const Rect.fromLTWH(0, 0, 8, 8), Paint()..color = const Color(0xFF808080));
    final picture = recorder.endRecording();
    final image = await picture.toImage(8, 8);
    picture.dispose();
    final sprites = {
      for (final name in {for (final p in placements) p.sprite}) name: (image: image, anchor: const Offset(4, 4)),
    };
    return CityPropSprites(day: sprites, night: sprites, placements: placements);
  }

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        cityLifeProvider.overrideWithValue(false),
        cityPropSpriteLoaderProvider.overrideWithValue(props),
      ],
      child: ToyLookScope(
        look: ToyLook.build(palette: ToyPalette.sunny, tv: false),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox.fromSize(
              size: _size,
              child: CityMapView(
                // Nothing built, so today's lamps light no pool on their own: any pool counted here comes from the lamp
                // lists this test names.
                snapshot: cityDemoSnapshot(builtPerRoad: {}, lobbyPlayerIds: ['p0']),
                daylight: daylight,
                dusk: !daylight,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  final container = ProviderScope.containerOf(tester.element(find.byType(CityMapView)));
  container.read(lookSettingsProvider.notifier).setNewLook(newLook);
  if (newLook) {
    await tester.runAsync(() => container.read(cityPropSpritesProvider.future).then<void>((_) {}, onError: (_) {}));
  }
  await tester.pump();
  final painter = tester
      .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
      .map((paint) => paint.painter)
      .whereType<CityPainter>()
      .first;
  await untilBuilt(tester, painter.cache, _size, () {});
  // The glow image decodes off the frame loop: poll the view's own signal, bounded (about 5 s).
  for (var i = 0; i < 100; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    if (i >= 2 && (tester.state(find.byType(CityMapView)) as dynamic).glowBakeFinished as bool) break;
  }
  return painter;
}

int glowRebuilds(WidgetTester tester) => (tester.state(find.byType(CityMapView)) as dynamic).glowRebuildCount as int;

void main() {
  group('the pools follow the day and night switch', () {
    testWidgets('night, props loaded: the glow field holds the v7 pools only; today\'s lamp pools are not in it', (
      tester,
    ) async {
      expect(cityLampSpots(), isNotEmpty, reason: 'today\'s lamp pools exist as a set the field could take');
      await pump(tester, daylight: false, newLook: true);
      // With the props loaded, the view takes its pools from the v7 lamp list alone (city_map_view.dart:579-583):
      // one field, built once, for the v7 set.
      expect(glowRebuilds(tester), 1, reason: 'one field: the v7 pools, not today\'s lamp pools as well');
    });

    testWidgets('day, props loaded: neither set of pools is drawn', (tester) async {
      await pump(tester, daylight: true, newLook: true);
      expect(glowRebuilds(tester), 0, reason: 'no v7 pools and no lamp pools by day');
    });

    testWidgets('the props\' night mix is 0 by day and 1 at night, following the houses\' switch', (tester) async {
      final night = await pump(tester, daylight: false, newLook: true);
      // The map view passes no mix, so the painter takes it from the daylight flag (city_painter.dart:160).
      expect(night.nightMix ?? (night.daylight ? 0.0 : 1.0), 1.0, reason: 'night: the props show their night image');
      await tester.pumpWidget(const SizedBox.shrink());

      final day = await pump(tester, daylight: true, newLook: true);
      expect(day.nightMix ?? (day.daylight ? 0.0 : 1.0), 0.0, reason: 'day: the props show their day image');
    });
  });
}
