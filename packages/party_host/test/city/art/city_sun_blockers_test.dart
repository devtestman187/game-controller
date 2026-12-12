import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_lamps.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_road_theme.dart';
import 'package:party_host/src/city/art/city_sun_blockers.dart';
import 'package:party_host/src/city/rules.dart';

import 'city_art_support.dart';
import 'city_look_support.dart';

/// Map redesign 4d2: by day every lamp on a built tile shows its player's sun blocker (theme colour, cream rim) in place
/// of a lit head: no head glow, a plain violet shadow. The 8 blocker shapes differ. Expected values are literals.

const _grass = Color(0xFF5CCB5F);
const _box = 120;

class _Pix {
  _Pix(this.rgba, this.width, this.height);
  final Uint8List rgba;
  final int width;
  final int height;
  (int, int, int, int) at(int x, int y) {
    final i = (y * width + x) * 4;
    return (rgba[i], rgba[i + 1], rgba[i + 2], rgba[i + 3]);
  }
}

Future<_Pix> _raster(WidgetTester tester, void Function(Canvas) draw, int w, int h, {Color? ground}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  if (ground != null) canvas.drawRect(Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), Paint()..color = ground);
  draw(canvas);
  final picture = recorder.endRecording();
  final image = await tester.runAsync(() => picture.toImage(w, h));
  final data = await tester.runAsync(() => image!.toByteData());
  final out = _Pix(Uint8List.fromList(data!.buffer.asUint8List()), w, h);
  image!.dispose();
  picture.dispose();
  return out;
}

double _dist((int, int, int, int) c, Color k) {
  final r = (k.r * 255).round(), g = (k.g * 255).round(), b = (k.b * 255).round();
  return ((c.$1 - r).abs() + (c.$2 - g).abs() + (c.$3 - b).abs()) / 3;
}

CityLayout _layout() => CityLayout.compute(size: tvSize, board: standardBoard(), rules: CityRules.standard);

void main() {
  const theme = CityRoadTheme(0, RoadPattern.chevrons);

  group('the 8 blocker shapes', () {
    final masks = <SunBlocker, List<bool>>{};

    testWidgets('each blocker draws theme colour with a cream rim around its middle', (tester) async {
      for (final blocker in SunBlocker.values) {
        final pix = await _raster(
          tester,
          (c) => paintCitySunBlocker(c, blocker, const Offset(60, 60), 30, theme),
          _box,
          _box,
        );
        var main = 0, cream = 0, covered = 0;
        final mask = <bool>[];
        for (var y = 0; y < _box; y++) {
          for (var x = 0; x < _box; x++) {
            final p = pix.at(x, y);
            final on = p.$4 > 128;
            mask.add(on);
            if (!on) continue;
            covered++;
            if (_dist(p, theme.main) < 20) main++;
            if (_dist(p, theme.cream) < 20) cream++;
          }
        }
        masks[blocker] = mask;
        expect(covered, greaterThan(500), reason: '${blocker.name} covers a real area');
        expect(main, greaterThan(150), reason: '${blocker.name} is mostly the theme colour');
        expect(cream, greaterThan(40), reason: '${blocker.name} has a cream rim');
        expect(pix.at(60, 60).$4, greaterThan(200), reason: '${blocker.name} covers the lamp head spot');
      }
    });

    testWidgets('every pair of the 8 shapes differs by at least 12 percent of its union', (tester) async {
      for (final blocker in SunBlocker.values) {
        final pix = await _raster(
          tester,
          (c) => paintCitySunBlocker(c, blocker, const Offset(60, 60), 30, theme),
          _box,
          _box,
        );
        masks[blocker] = [
          for (var y = 0; y < _box; y++)
            for (var x = 0; x < _box; x++) pix.at(x, y).$4 > 128,
        ];
      }
      final all = SunBlocker.values;
      for (var a = 0; a < all.length; a++) {
        for (var b = a + 1; b < all.length; b++) {
          var diff = 0, union = 0;
          for (var i = 0; i < _box * _box; i++) {
            final p = masks[all[a]]![i], q = masks[all[b]]![i];
            if (p || q) union++;
            if (p != q) diff++;
          }
          expect(diff / union, greaterThan(0.12), reason: '${all[a].name} vs ${all[b].name}: $diff of $union');
        }
      }
    });

    test('the blocker follows the road pattern in the order of the 8 patterns', () {
      expect(
        [for (final p in RoadPattern.values) CityRoadTheme(0, p).blocker],
        [
          SunBlocker.parasol,
          SunBlocker.awning,
          SunBlocker.pagoda,
          SunBlocker.sail,
          SunBlocker.flowerUmbrella,
          SunBlocker.sunHat,
          SunBlocker.kite,
          SunBlocker.tent,
        ],
      );
    });
  });

  group('the lamp painter by day', () {
    final layout = _layout();
    final themes = {for (var s = 0; s < 8; s++) s: CityRoadTheme(s % 6, RoadPattern.values[s])};
    final built = {for (final r in cityRoadIds) r: 6};
    List<CityLampShape> frame() => cityLampFrame(0, layout, built, const {}, themes: themes);

    testWidgets('a lit themed lamp shows the theme colour on its head and no gold lamp light', (tester) async {
      final lamps = frame();
      final w = tvSize.width.ceil(), h = tvSize.height.ceil();
      final pix = await _raster(tester, (c) => paintCityLamps(c, layout, lamps, daylight: true), w, h);
      final tile = layout.tileSize;
      var good = 0;
      for (final lamp in lamps) {
        var mainCount = 0, total = 0;
        final reach = (0.1 * tile).round();
        for (var dy = -reach; dy <= reach; dy++) {
          for (var dx = -reach; dx <= reach; dx++) {
            if (dx * dx + dy * dy > reach * reach) continue;
            final p = pix.at(lamp.head.dx.round() + dx, lamp.head.dy.round() + dy);
            total++;
            if (_dist(p, lamp.theme!.main) < 25) mainCount++;
          }
        }
        if (mainCount / total > 0.2) good++;
      }
      expect(good, lamps.length, reason: 'every head spot is the blocker in the theme colour');
    });

    testWidgets('a day lamp draws no radial glow shader', (tester) async {
      final rec = _ShaderRecorder();
      paintCityLamps(rec, layout, frame(), daylight: true);
      expect(rec.shaded, 0, reason: 'no glow gradient by day');
      final night = _ShaderRecorder();
      paintCityLamps(night, layout, frame());
      expect(night.shaded, greaterThan(0), reason: 'guard: night still draws the head glow');
    });

    testWidgets('the blocker shadow is the plain 35 percent violet, over the grass', (tester) async {
      final lamps = frame();
      final w = tvSize.width.ceil(), h = tvSize.height.ceil();
      final pix = await _raster(tester, (c) => paintCityLamps(c, layout, lamps, daylight: true), w, h, ground: _grass);
      // #3B3A8C at 35% over #5CCB5F, per channel: base * 0.651 + shadow * 0.349.
      const want = (80, 152, 111);
      var shade = 0;
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final p = pix.at(x, y);
          if ((p.$1 - want.$1).abs() <= 3 && (p.$2 - want.$2).abs() <= 3 && (p.$3 - want.$3).abs() <= 3) shade++;
        }
      }
      expect(shade, greaterThan(200), reason: 'violet shadow pixels over the grass');
    });

    testWidgets('night paints the same lamps as before: head glow, pole, cream head, light centre', (tester) async {
      final lamps = frame();
      final rec = _ShaderRecorder();
      paintCityLamps(rec, layout, lamps);
      expect(rec.circles, lamps.length * 3, reason: 'glow, head and centre per lit lamp');
    });
  });

  group('the dense day board', () {
    testWidgets('no gold or lamp-colour glow ring around the heads, and the blockers are on the heads', (tester) async {
      final lit = await renderLook(
        tester,
        (snapshot, daylight) => CityMapView(snapshot: snapshot, daylight: daylight, slotOf: denseLookSlotOf),
        daylight: true,
      );
      final dark = await renderLook(
        tester,
        (snapshot, daylight) =>
            CityMapView(snapshot: snapshot, daylight: daylight, slotOf: denseLookSlotOf, lampLit: (_, _) => 0),
        daylight: true,
      );
      final layout = CityLayout.compute(
        size: lookSize,
        board: denseLookSnapshot().board,
        rules: denseLookSnapshot().rules,
      );
      final themes = cityRoadThemes({for (var s = 0; s < 8; s++) s: lookColourSlots[s] - 1});
      final built = {for (var s = 0; s < 8; s++) cityRoadIds[s]: lookBuilt[s]!};
      final lamps = [
        for (final l in cityLampFrame(0, layout, built, const {}, themes: themes))
          if (l.lit) l,
      ];
      expect(lamps.length, greaterThan(10));
      final tile = layout.tileSize;
      var onHead = 0;
      for (final lamp in lamps) {
        // The ring just beyond the canopy and its rim, over the top half of the head: nothing but ground and trees.
        for (var k = 0; k < 12; k++) {
          final a = -math.pi * (k + 0.5) / 12;
          final p = lamp.head + Offset.fromDirection(a, 0.3 * tile);
          final x = lit.at(p), y = dark.at(p);
          final d = (x.$1 - y.$1).abs() + (x.$2 - y.$2).abs() + (x.$3 - y.$3).abs();
          expect(d, lessThan(12), reason: 'no glow light on the ring of ${lamp.roadId}:${lamp.tileIndex}');
        }
        var mainCount = 0, total = 0;
        final reach = (0.1 * tile).round();
        for (var dy = -reach; dy <= reach; dy++) {
          for (var dx = -reach; dx <= reach; dx++) {
            if (dx * dx + dy * dy > reach * reach) continue;
            final c = lit.at(lamp.head + Offset(dx.toDouble(), dy.toDouble()));
            total++;
            if (_dist((c.$1, c.$2, c.$3, 255), lamp.theme!.main) < 28) mainCount++;
          }
        }
        if (mainCount / total > 0.2) onHead++;
      }
      expect(onHead / lamps.length, greaterThan(0.75), reason: 'the lit heads show the theme colour by day');
    });
  });
}

/// Counts what a lamp frame draws.
class _ShaderRecorder implements ui.Canvas {
  int shaded = 0;
  int circles = 0;

  @override
  void drawCircle(ui.Offset c, double radius, ui.Paint paint) {
    circles++;
    if (paint.shader != null) shaded++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
