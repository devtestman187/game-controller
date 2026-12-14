import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider;
import 'package:party_host/src/city/art/city_big_trees.dart';
import 'package:party_host/src/city/art/city_glow_field.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_life_lamps.dart';
import 'package:party_host/src/city/art/city_life_plants.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_sparkles.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';

import '../../support/all_looks.dart';
import 'city_art_support.dart';
import 'city_light_record_support.dart';

/// L2 slice 5a: the City night lights on the budget (docs/design/lighting.md, section 2 item 4 and section 2b). The
/// expected numbers are written out here from the standard, not read from the code under test.

const _grid = 13;
const _tpt = 4;
const _size = Size(960, 540);

/// The pale ground of the map: every road cell and the plaza.
bool _pale(int tx, int ty) =>
    isCityPlazaCell((gx: tx, gy: ty)) || cityRoadCells.values.any((road) => road.contains((gx: tx, gy: ty)));

/// All 16 lamps lit, each in its own bright hue so the pools overlap in the crowded corners.
List<GlowLamp> _allLamps() {
  const hues = [ui.Color(0xFFFFFFFF), ui.Color(0xFFFFD23F), ui.Color(0xFF7DF9FF), ui.Color(0xFFFF7AC8)];
  final spots = cityLampSpots();
  return [
    for (var i = 0; i < spots.length; i++)
      GlowLamp(
        gx: spots[i].gx,
        gy: spots[i].gy,
        hue: hues[i % hues.length],
        seat: citySeatOf(spots[i].roadId),
        tileIndex: spots[i].tileIndex,
      ),
  ];
}

class _Raster {
  int started = 0;
  int finished = 0;

  Future<ui.Image> call(ui.Picture picture, int width, int height) async {
    started++;
    final image = await picture.toImage(width, height);
    finished++;
    return image;
  }
}

Future<void> _show(WidgetTester tester, _Raster raster, {required bool lights, required bool daylight}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHostLook(
    tester,
    HostLook.tv,
    overrides: [cityLifeProvider.overrideWithValue(false)],
    screen: Center(
      child: SizedBox.fromSize(
        size: _size,
        child: CityMapView(
          snapshot: cityDemoSnapshot(builtPerRoad: {0: 6}, lobbyPlayerIds: ['p0']),
          daylight: daylight,
          lights: lights,
          builtLayerRaster: raster.call,
        ),
      ),
    ),
  );
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1.0;
  tester.element(find.byType(CityMapView)).markNeedsBuild();
  await tester.pump();
  final painter = tester
      .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
      .map((paint) => paint.painter)
      .whereType<CityPainter>()
      .first;
  await untilBuilt(tester, painter.cache, _size, () {});
  await tester.pump();
  for (var i = 0; i < 80; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await tester.pump();
    if (raster.started >= 1 && raster.finished == raster.started && i >= 4) return;
  }
}

int _glowRebuilds(WidgetTester tester) => (tester.state(find.byType(CityMapView)) as dynamic).glowRebuildCount as int;

void main() {
  test('the City pools stay under the caps: alpha 33 anywhere, 20 on pale tiles, channels 235', () {
    final bytes = buildGlowField(lit: _allLamps(), isPale: _pale, caps: cityGlowCaps);
    expect(bytes.length, _grid * _tpt * _grid * _tpt * 4);
    var maxAlpha = 0;
    for (var i = 0; i < bytes.length; i += 4) {
      final texel = i ~/ 4;
      final tx = (texel % (_grid * _tpt)) ~/ _tpt;
      final ty = (texel ~/ (_grid * _tpt)) ~/ _tpt;
      final alpha = bytes[i + 3];
      expect(alpha, lessThanOrEqualTo(_pale(tx, ty) ? 20 : 33), reason: 'texel $texel (tile $tx,$ty)');
      expect([bytes[i], bytes[i + 1], bytes[i + 2]].every((c) => c <= 235), isTrue, reason: 'texel $texel');
      if (alpha > maxAlpha) maxAlpha = alpha;
    }
    expect(maxAlpha, greaterThan(10), reason: 'the pools are still there');
  });

  test('the City caps are 0.13 and 0.08 with channels at 235', () {
    expect(cityGlowCaps.maxLift, 0.13);
    expect(cityGlowCaps.paleMaxLift, 0.08);
    expect(cityGlowCaps.channelMax, 235);
  });

  test('the halo alphas: tree flower 0.06, sparkle 0.06, berry 0.12, lantern 0.07', () {
    expect(cityBigFlowerHaloAlpha, 0.06);
    expect(citySparkleHaloShare, 0.06);
    expect(cityBerryGlowAlpha, 0.12);
    expect(cityLanternHaloAlpha, 0.07);
  });

  group('the life layer at night', () {
    test('the berry halo is 12 percent and no channel passes 235', () {
      final lines = lifeFrameLines(day: false, seconds: 0);
      // Berry pink FFB3D9 with the red lowered to 235 (EB) at alpha 0.12 (0x1f).
      expect(lines.where((l) => l.startsWith('drawPath') && l.contains('argb=0x1febb3d9')), isNotEmpty);
      expect(lines.where((l) => l.contains('argb=0x1fffb3d9')), isEmpty);
    });

    test('the lantern halo is at most 7 percent in the clamped gold, one per walker', () {
      final lines = lifeFrameLines(day: false, seconds: 0);
      // Gold FFD23F with the red lowered to 235 (EB); alpha 0.07 times the glow (0.4 to 1) is 0x07 to 0x12.
      final halos = lines.where((l) => l.startsWith('drawCircle') && RegExp(r'argb=0x[0-9a-f]{2}ebd23f').hasMatch(l));
      expect(halos, isNotEmpty);
      for (final line in halos) {
        final alpha = int.parse(RegExp(r'argb=0x([0-9a-f]{2})ebd23f').firstMatch(line)!.group(1)!, radix: 16);
        expect(alpha, inInclusiveRange(0x07, 0x12), reason: line);
      }
    });

    test('lights off: no berry halo, no lantern halo, no sparkle halo; lights on draws them', () {
      final on = lifeFrameLines(day: false, seconds: 0);
      final off = lifeFrameLines(day: false, seconds: 0, lights: false);
      bool berry(String l) => l.contains('argb=0x1febb3d9');
      bool lantern(String l) => RegExp(r'argb=0x[0-9a-f]{2}ebd23f').hasMatch(l);
      expect(on.where(berry), isNotEmpty);
      expect(off.where(berry), isEmpty);
      expect(on.where(lantern), isNotEmpty);
      expect(off.where(lantern), isEmpty);
      // The sparkle atlas call holds one halo and one star colour per sparkle with lights on, the stars alone with off.
      final starsOnly = off.firstWhere((l) => l.startsWith('drawAtlas'));
      final withHalos = on.firstWhere((l) => l.startsWith('drawAtlas'));
      expect(RegExp('color\\(').allMatches(withHalos).length, 2 * RegExp('color\\(').allMatches(starsOnly).length);
      // The lamp heads stay: the lamp draw calls are the same in both.
      expect(off.length, lessThan(on.length));
    });

    test('by day lights off drops only the lantern halos (the walkers carry them by day too)', () {
      bool lantern(String l) => RegExp(r'argb=0x[0-9a-f]{2}ebd23f').hasMatch(l);
      final on = lifeFrameLines(day: true, seconds: 0);
      final off = lifeFrameLines(day: true, seconds: 0, lights: false);
      expect(on.where(lantern), isNotEmpty);
      expect(off, on.where((l) => !lantern(l)).toList());
    });
  });

  testWidgets('lights off builds no glow field at night; lights on does', (tester) async {
    final on = _Raster();
    await _show(tester, on, lights: true, daylight: false);
    expect(_glowRebuilds(tester), greaterThan(0), reason: 'guard: night with lit lamps builds pools');
    final off = _Raster();
    await _show(tester, off, lights: false, daylight: false);
    expect(_glowRebuilds(tester), 0);
    expect(off.started, 1, reason: 'the built tiles still bake');
  });

  testWidgets('by day lights off changes nothing: still no pools, one bake', (tester) async {
    final raster = _Raster();
    await _show(tester, raster, lights: false, daylight: true);
    expect(_glowRebuilds(tester), 0);
    expect(raster.started, 1);
  });
}
