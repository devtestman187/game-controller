import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_lamps.dart';
import 'package:party_host/src/city/art/city_life_painter.dart';
import 'package:party_host/src/city/art/city_road_theme.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:toy_look/toy_look.dart';

import 'city_art_support.dart';

/// Themed lamps (map redesign 2c-a): the head centre carries the road theme's lamp hex, an unseated road is warm
/// white, themes absent look as before, and no ground pool is painted per frame.

CityLayout _layout() => CityLayout.compute(size: tvSize, board: standardBoard(), rules: CityRules.standard);

/// Records the circles and lines a lamp frame draws.
class _Recorder implements ui.Canvas {
  final circles = <({ui.Offset at, double radius, int color, bool shaded})>[];
  final lines = <int>[];

  @override
  void drawCircle(ui.Offset c, double radius, ui.Paint paint) =>
      circles.add((at: c, radius: radius, color: paint.color.toARGB32(), shaded: paint.shader != null));

  @override
  void drawLine(ui.Offset p1, ui.Offset p2, ui.Paint paint) => lines.add(paint.color.toARGB32());

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Map<String, int> _allBuilt() => {for (final r in cityRoadIds) r: 6};

List<String> get cityRoadIds => {for (final spot in cityLampSpots()) spot.roadId}.toList();

Future<(int, int, int)> _pixel(List<CityLampShape> lamps, CityLayout layout, ui.Offset at) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  paintCityLamps(canvas, layout, lamps);
  final image = await recorder.endRecording().toImage(tvSize.width.ceil(), tvSize.height.ceil());
  final data = (await image.toByteData())!;
  final i = (at.dy.round() * image.width + at.dx.round()) * 4;
  return (data.getUint8(i), data.getUint8(i + 1), data.getUint8(i + 2));
}

void main() {
  final layout = _layout();
  final themes = <int, CityRoadTheme?>{
    for (var seat = 0; seat < 6; seat++) seat: CityRoadTheme(seat, RoadPattern.values[seat]),
  };

  test('each seated road lights its lamp heads in its theme lamp hex', () {
    final frame = cityLampFrame(0, layout, _allBuilt(), const {}, themes: themes);
    final rec = _Recorder();
    paintCityLamps(rec, layout, frame);
    final centreColours = [
      for (final c in rec.circles)
        if (!c.shaded && c.radius < layout.tileSize * 0.05) c.color,
    ];
    final expected = [
      for (final lamp in frame) (themes[citySeatOf(lamp.roadId)]?.lampHex ?? cityWarmWhiteLamp).toARGB32(),
    ];
    expect(centreColours, expected);
    expect(expected.toSet().length, greaterThan(1), reason: 'the roads differ');
  });

  test('a seat with no theme gets warm white, and the pole and head stay as today', () {
    final partial = <int, CityRoadTheme?>{0: const CityRoadTheme(1, RoadPattern.stripes)};
    final frame = cityLampFrame(0, layout, _allBuilt(), const {}, themes: partial);
    final rec = _Recorder();
    paintCityLamps(rec, layout, frame);
    final centre = [
      for (final c in rec.circles)
        if (!c.shaded && c.radius < layout.tileSize * 0.05) c.color,
    ];
    for (var i = 0; i < frame.length; i++) {
      final seat = citySeatOf(frame[i].roadId);
      expect(
        centre[i],
        (seat == 0 ? const CityRoadTheme(1, RoadPattern.stripes).lampHex : cityWarmWhiteLamp).toARGB32(),
      );
    }
    final plain = _Recorder();
    paintCityLamps(plain, layout, cityLampFrame(0, layout, _allBuilt(), const {}));
    final warmPole = [
      for (var i = 0; i < frame.length; i++)
        if (citySeatOf(frame[i].roadId) != 0) rec.lines[i],
    ];
    final plainPole = [
      for (var i = 0; i < frame.length; i++)
        if (citySeatOf(frame[i].roadId) != 0) plain.lines[i],
    ];
    expect(warmPole, plainPole, reason: 'an unseated road keeps the ink pole');
  });

  test('a seated road paints its pole in the theme dark colour', () {
    final frame = cityLampFrame(0, layout, _allBuilt(), const {}, themes: themes);
    final rec = _Recorder();
    paintCityLamps(rec, layout, frame);
    expect(rec.lines, [
      for (final lamp in frame) (themes[citySeatOf(lamp.roadId)]?.dark ?? CityPalette.ink).toARGB32(),
    ]);
  });

  test('without themes the lamps look as today: gold centre', () {
    final rec = _Recorder();
    paintCityLamps(rec, layout, cityLampFrame(0, layout, _allBuilt(), const {}));
    final centre = [
      for (final c in rec.circles)
        if (!c.shaded && c.radius < layout.tileSize * 0.05) c.color,
    ];
    expect(centre.toSet(), {CityPalette.gold.toARGB32()}, reason: 'one gold for every lit lamp');
    expect(themes.values.map((t) => t!.lampHex.toARGB32()), isNot(contains(CityPalette.gold.toARGB32())));
  });

  test('the head glow takes the theme lamp hex (blue theme: more blue than red)', () async {
    // The flare peak is 0.1 s after the lamp turned lit, so the glow is widest.
    final first = cityLampSpots().first;
    final key = cityLampKey(first.roadId, first.tileIndex);
    final built = {first.roadId: 6};
    final seat = citySeatOf(first.roadId);
    final blue = <int, CityRoadTheme?>{seat: const CityRoadTheme(0, RoadPattern.chevrons)};
    CityLampShape pick(Map<int, CityRoadTheme?>? t) => cityLampFrame(0.1, layout, built, {
      key: 0.0,
    }, themes: t).firstWhere((l) => l.roadId == first.roadId && l.tileIndex == first.tileIndex);
    final themed = pick(blue);
    final at = themed.head + ui.Offset(layout.tileSize * 0.13, 0);
    final (r, _, b) = await _pixel([themed], layout, at);
    expect(b, greaterThan(r), reason: 'blue lamp hex 7DB8FF');
    final (r0, _, b0) = await _pixel([pick(null)], layout, at);
    expect(r0, greaterThan(b0), reason: 'no themes: gold glow');
  });

  test('no ground pool is painted per frame: lit and dark lamps draw no circle beyond the head glow', () {
    final lit = _Recorder();
    paintCityLamps(
      lit,
      layout,
      cityLampFrame(0.1, layout, _allBuilt(), {
        for (final s in cityLampSpots()) cityLampKey(s.roadId, s.tileIndex): 0.0,
      }, themes: themes),
    );
    final widest = lit.circles.map((c) => c.radius).reduce((a, b) => a > b ? a : b);
    expect(widest, lessThanOrEqualTo(cityLampPeakTiles * layout.tileSize / 2 + 0.01));
    final dark = _Recorder();
    paintCityLamps(dark, layout, cityLampFrame(0, layout, const {}, const {}, themes: themes));
    expect(dark.circles.where((c) => c.shaded), isEmpty, reason: 'a dark lamp has no glow at all');
    expect(lit.circles.where((c) => c.shaded).length, cityLampSpots().length, reason: 'one head glow per lit lamp');
  });

  test('themes are part of the life painter repaint check', () {
    final a = CityLifePainter(layout: layout, themes: themes);
    expect(CityLifePainter(layout: layout, themes: themes).shouldRepaint(a), isFalse);
    expect(CityLifePainter(layout: layout).shouldRepaint(a), isTrue);
    expect(
      CityLifePainter(layout: layout, themes: {0: const CityRoadTheme(2, RoadPattern.harlequin)}).shouldRepaint(a),
      isTrue,
    );
  });
}
