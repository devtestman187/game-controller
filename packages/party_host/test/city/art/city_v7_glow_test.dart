import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider, lookSettingsProvider, prefsProvider;
import 'package:party_host/src/city/art/city_glow_field.dart';
import 'package:party_host/src/city/art/city_house_sprites_provider.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_prop_sprites.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toy_look/toy_look.dart';

import 'city_art_support.dart';

/// Slice 2D: the v7 light pools (18 lamps, 12 posts, the plaza glow) in the glow field, under the light caps.

const _grid = 13;
const _tpt = 4;
const _w = _grid * _tpt;
const _manifestPath = '../../assets/images/city/props/manifest.json';
const _size = Size(960, 540);

bool _nonePale(int tx, int ty) => false;

List<CityPropPlacement> _placements() {
  final json = jsonDecode(File(_manifestPath).readAsStringSync()) as Map<String, Object?>;
  return [for (final p in json['placements']! as List<Object?>) CityPropPlacement.fromJson(p! as Map<String, Object?>)];
}

/// Alpha byte of the texel that holds the grid point ([gx], [gy]).
int _alpha(Uint8List bytes, double gx, double gy) => bytes[((gy * _tpt).floor() * _w + (gx * _tpt).floor()) * 4 + 3];

void main() {
  group('the v7 lamp list', () {
    final lamps = cityV7GlowLamps(_placements());
    final plaza = lamps.where((l) => l.radiusTiles == 2.6).toList();
    final posts = lamps.where((l) => l.strength == 0.4).toList();
    final street = lamps.where((l) => l.radiusTiles == 1.2 && l.strength == 0.9).toList();

    test('18 lamps, 12 posts and one plaza glow, nothing else', () {
      expect(street, hasLength(18));
      expect(posts, hasLength(12));
      expect(plaza, hasLength(1));
      expect(lamps, hasLength(31));
    });

    test('the plaza glow: centre (6.5, 6.5), radius 2.6 tiles, strength 0.55, colour (255, 214, 150)', () {
      expect(plaza.single.gx, 6.5);
      expect(plaza.single.gy, 6.5);
      expect(plaza.single.strength, 0.55);
      expect(plaza.single.hue.toARGB32(), 0xFFFFD696);
    });

    test('a lamp sits at its placement with radius 1.2 and strength 0.9; a post with strength 0.4', () {
      final first = street.firstWhere((l) => l.gx == 8.8 && l.gy == 2.5);
      expect(first.radiusTiles, 1.2);
      expect(first.strength, 0.9);
      final post = posts.firstWhere((l) => l.gx == 5.17 && l.gy == 5.17);
      expect(post.strength, 0.4);
      expect(post.radiusTiles, 1.2);
    });
  });

  group('pools in the field', () {
    final lamps = cityV7GlowLamps(_placements());

    test('a pool stops at its own radius: 2.6 for the plaza, 1.2 for a lamp', () {
      final plaza = lamps.singleWhere((l) => l.radiusTiles == 2.6);
      final alone = buildGlowField(lit: [plaza], isPale: _nonePale);
      expect(_alpha(alone, 8.625, 6.625), greaterThan(0), reason: '2.1 tiles from the plaza centre: inside');
      expect(_alpha(alone, 9.375, 6.625), 0, reason: '2.9 tiles: outside');

      final lamp = lamps.firstWhere((l) => l.gx == 8.8 && l.gy == 2.5);
      final one = buildGlowField(lit: [lamp], isPale: _nonePale);
      expect(_alpha(one, 8.875, 3.125), greaterThan(0), reason: '0.6 tiles from a lamp: inside');
      expect(_alpha(one, 8.875, 3.875), 0, reason: '1.4 tiles: outside');
    });

    test('peak strength per kind: lamp 0.9 (byte 220), post 0.4 (101), plaza 0.55 (138)', () {
      // Centre texels, smoothstep falloff worked by hand: 0.9 * 0.9594, 0.4 * 0.9918, 0.55 * 0.9868 of 255.
      final lamp = lamps.firstWhere((l) => l.gx == 8.8 && l.gy == 2.5);
      final post = lamps.firstWhere((l) => l.gx == 5.17 && l.gy == 5.17);
      final plaza = lamps.singleWhere((l) => l.radiusTiles == 2.6);
      expect(_alpha(buildGlowField(lit: [lamp], isPale: _nonePale), 8.875, 2.625), closeTo(220, 2));
      expect(_alpha(buildGlowField(lit: [post], isPale: _nonePale), 5.125, 5.125), closeTo(101, 2));
      expect(_alpha(buildGlowField(lit: [plaza], isPale: _nonePale), 6.625, 6.625), closeTo(138, 2));
    });

    test('all pools together hold the caps: lift 33 (20 on pale ground), no colour byte over 235', () {
      final bytes = buildGlowField(
        lit: lamps,
        isPale: (tx, ty) => cityPaleCells.contains((gx: tx, gy: ty)),
        caps: cityGlowCaps,
      );
      var lit = 0;
      for (var iy = 0; iy < _w; iy++) {
        for (var ix = 0; ix < _w; ix++) {
          final o = (iy * _w + ix) * 4;
          final pale = cityPaleCells.contains((gx: ix ~/ _tpt, gy: iy ~/ _tpt));
          final cap = pale ? 20 : 33; // 0.08 and 0.13 of 255, rounded
          expect(bytes[o + 3], lessThanOrEqualTo(cap), reason: 'alpha at texel $ix,$iy');
          for (var c = 0; c < 3; c++) {
            expect(bytes[o + c], lessThanOrEqualTo(235));
            expect(bytes[o + c], lessThanOrEqualTo(bytes[o + 3]), reason: 'premultiplied colour never passes alpha');
          }
          if (bytes[o + 3] > 0) lit++;
        }
      }
      expect(lit, greaterThan(300), reason: 'the pools are there');
    });

    test('the lit key is the same for any order and changes with a pool size', () {
      final shuffled = [...lamps.reversed];
      expect(glowLitKey(shuffled), glowLitKey(lamps));
      final bigger = [
        for (final l in lamps)
          GlowLamp(
            gx: l.gx,
            gy: l.gy,
            hue: l.hue,
            seat: l.seat,
            tileIndex: l.tileIndex,
            radiusTiles: (l.radiusTiles ?? 1.2) + 0.1,
            strength: l.strength,
          ),
      ];
      expect(glowLitKey(bigger), isNot(glowLitKey(lamps)));
    });

    test('a lamp with no own radius or strength gives the same bytes as before', () {
      const plain = GlowLamp(gx: 3.5, gy: 3.5, hue: ui.Color(0xFFFF8A2A), seat: 0, tileIndex: 0);
      final bytes = buildGlowField(lit: [plain], isPale: _nonePale);
      // Field defaults: radius 1.2, strength 0.9; centre texel (3.625, 3.625) is 0.177 tiles away.
      expect(_alpha(bytes, 3.625, 3.625), closeTo(215, 3));
      expect(_alpha(bytes, 3.625, 4.875), 0, reason: '1.375 tiles: outside the default 1.2');
    });
  });

  group('in the map view', () {
    Future<void> pump(WidgetTester tester, {required bool dusk, required bool newLook}) async {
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
                    // Nothing built, so today's lamps light no pool: every pool counted here is a v7 one.
                    snapshot: cityDemoSnapshot(builtPerRoad: {}, lobbyPlayerIds: ['p0']),
                    daylight: !dusk,
                    dusk: dusk,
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
    }

    int rebuilds(WidgetTester tester) => (tester.state(find.byType(CityMapView)) as dynamic).glowRebuildCount as int;

    testWidgets('night, New look, props loaded: the v7 pools are built once; a rebuild does not repeat it', (
      tester,
    ) async {
      await pump(tester, dusk: true, newLook: true);
      expect(rebuilds(tester), 1, reason: 'one field for the whole lit set');
      tester.element(find.byType(CityMapView)).markNeedsBuild();
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump();
      expect(rebuilds(tester), 1, reason: 'the same lit set rebuilds nothing');
    });

    testWidgets('day with the New look: no pools', (tester) async {
      await pump(tester, dusk: false, newLook: true);
      expect(rebuilds(tester), 0);
    });

    testWidgets('night with the New look off: no v7 pools', (tester) async {
      await pump(tester, dusk: true, newLook: false);
      expect(rebuilds(tester), 0, reason: 'the props never load, so no v7 pools');
    });

    testWidgets('the pools draw ABOVE the dusk tint: they ride in the overlay layer, after the tint in the stack', (
      tester,
    ) async {
      await pump(tester, dusk: true, newLook: true);
      final elements = tester.allElements.toList();
      final tint = elements.indexWhere((e) => e.widget.key == cityDuskTintKey);
      final overlay = elements.indexWhere(
        (e) => e.widget is CustomPaint && (e.widget as CustomPaint).painter is CityOverlayPainter,
      );
      expect(tint, greaterThanOrEqualTo(0));
      expect(overlay, greaterThan(tint), reason: 'the built layer with the pools is in the overlay, above the tint');
      final built =
          ((tester.widgetList<CustomPaint>(find.byType(CustomPaint)).map((p) => p.painter))
                  .whereType<CityOverlayPainter>()
                  .first)
              .builtImage;
      expect(built, isNotNull, reason: 'the baked layer that carries the pools is shown');
    });
  });
}
