import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider, lookSettingsProvider, prefsProvider;
import 'package:party_host/src/city/art/city_glow_field.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_house_sprites_provider.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_plants.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_prop_sprites.dart';
import 'package:party_host/src/city/art/city_tiles.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toy_look/toy_look.dart';

import 'city_art_support.dart';
import 'house_sprites_test.dart' show fixtureSprites;

/// Slice 2E, the light bar: a New look night frame measured as V = max(R, G, B) / 255.
/// Grass away from the lamps: p25 to the median within 0.14 to 0.20. The plaza's median within 0.78 to 0.86. No ground byte
/// past 235. The numbers are printed; a value outside the bar is reported, never tuned.

const _size = Size(1920, 1080);
const _manifestPath = '../../assets/images/city/props/manifest.json';
final _boundaryKey = GlobalKey();

List<CityPropPlacement> _placements() {
  final json = jsonDecode(File(_manifestPath).readAsStringSync()) as Map<String, Object?>;
  return [for (final p in json['placements']! as List<Object?>) CityPropPlacement.fromJson(p! as Map<String, Object?>)];
}

/// Small grey props: they are not what is measured, only the ground and the plaza stone are.
Future<CityPropSprites> _props() async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(const Rect.fromLTWH(0, 0, 8, 8), Paint()..color = const Color(0xFF808080));
  final picture = recorder.endRecording();
  final image = await picture.toImage(8, 8);
  picture.dispose();
  final placements = _placements();
  final sprites = {
    for (final name in {for (final p in placements) p.sprite}) name: (image: image, anchor: const Offset(4, 4)),
  };
  return CityPropSprites(day: sprites, night: sprites, placements: placements);
}

Future<Uint8List> _nightFrame(WidgetTester tester, {bool lights = true}) async {
  tester.view.physicalSize = _size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        cityLifeProvider.overrideWithValue(false),
        cityPropSpriteLoaderProvider.overrideWithValue(_props),
        cityHouseSpriteLoaderProvider.overrideWithValue(fixtureSprites),
      ],
      child: ToyLookScope(
        look: ToyLook.build(palette: ToyPalette.sunny, tv: false),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: RepaintBoundary(
              key: _boundaryKey,
              child: SizedBox.fromSize(
                size: _size,
                child: CityMapView(snapshot: cityDemoSnapshot(), dusk: true, lights: lights),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  final container = ProviderScope.containerOf(tester.element(find.byType(CityMapView)));
  container.read(lookSettingsProvider.notifier).setNewLook(true);
  await tester.runAsync(() => container.read(cityPropSpritesProvider.future).then<void>((_) {}, onError: (_) {}));
  await tester.runAsync(() => container.read(cityHouseSpritesProvider.future).then<void>((_) {}, onError: (_) {}));
  await tester.pump();
  final painter = tester
      .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
      .map((paint) => paint.painter)
      .whereType<CityPainter>()
      .first;
  await untilBuilt(tester, painter.cache, _size, () {});
  for (var i = 0; i < 100; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    if (i >= 2 && (tester.state(find.byType(CityMapView)) as dynamic).glowBakeFinished as bool) break;
  }
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_boundaryKey));
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage();
    return (await image.toByteData())!.buffer.asUint8List();
  });
  return bytes!;
}

int _v(Uint8List rgba, Offset p) {
  final i = (p.dy.round() * _size.width.round() + p.dx.round()) * 4;
  return [rgba[i], rgba[i + 1], rgba[i + 2]].reduce((a, b) => a > b ? a : b);
}

bool _isHouseCell(CityCell c) =>
    cityDistrictBlocks.values.any((b) => c.gx >= b.gx && c.gx <= b.gx + 1 && c.gy >= b.gy && c.gy <= b.gy + 1);

/// The fountain's box on screen: the life layer's design-unit box around the middle tile's centre, scaled to [stage].
Rect _fountainRect(CityStage stage) {
  final c = stage.centreOf(cityPlazaFountainCell);
  return Rect.fromLTRB(
    c.dx - cityFountainHalfWidthUnits * stage.unit,
    c.dy - cityFountainUpUnits * stage.unit,
    c.dx + cityFountainHalfWidthUnits * stage.unit,
    c.dy + cityFountainDownUnits * stage.unit,
  );
}

/// Ground pixels under the pool of [centre] (tile units): a ring of points up to [reach] tiles out, none on a sprite, a
/// house, a plant, the fountain or a road-marked tile of nothing; the highest V byte of them.
({int top, int n}) _poolTop(
  Uint8List rgba,
  CityStage stage,
  List<CityPropPlacement> placements,
  double gx,
  double gy,
  double reach,
) {
  final fountain = _fountainRect(stage);
  final sprites = [
    // Each test prop is an 8 px square (of the 384 px tile) centred on its foot; 3 px more clear.
    for (final p in placements)
      Rect.fromCenter(
        center: stage.project(p.gx, p.gy, p.z),
        width: 8 * stage.tileWidth / 384 + 6,
        height: 8 * stage.tileWidth / 384 + 6,
      ),
  ];
  final plantCells = [for (final plant in cityPlants()) plant.cell];
  var top = 0, n = 0;
  for (var step = 0; step <= 24; step++) {
    for (var ring = 0; ring < 16; ring++) {
      final r = reach * step / 24, a = ring * math.pi / 8;
      final x = gx + r * math.cos(a), y = gy + r * math.sin(a);
      final cell = (gx: x.floor(), gy: y.floor());
      if (x < 0 || y < 0 || cell.gx >= cityGridSide || cell.gy >= cityGridSide) continue;
      final onPlant = plantCells.any(
        (p) => p.gx - cell.gx >= 0 && p.gx - cell.gx <= 1 && p.gy - cell.gy >= 0 && p.gy - cell.gy <= 1,
      );
      if (_isHouseCell(cell) || onPlant) continue;
      final point = stage.project(x, y);
      if (fountain.contains(point) || sprites.any((r) => r.contains(point))) continue;
      n++;
      top = math.max(top, _v(rgba, point));
    }
  }
  return (top: top, n: n);
}

void main() {
  testWidgets('New look night frame: grass p25..median 0.14-0.20, plaza median 0.78-0.86, no ground byte past 235', (
    tester,
  ) async {
    final rgba = await _nightFrame(tester);
    final layout = CityLayout.compute(size: _size, board: cityDemoSnapshot().board, rules: cityDemoSnapshot().rules);
    final stage = layout.stage;
    final lamps = _placements().where((p) => p.sprite == 'lamp' || p.sprite == 'post').toList();
    final roads = {for (final road in cityRoadCells.values) ...road};
    final plantCells = [for (final plant in cityPlants()) plant.cell];

    final grass = <double>[];
    var highest = 0;
    for (var gx = 0; gx < cityGridSide; gx++) {
      for (var gy = 0; gy < cityGridSide; gy++) {
        final cell = (gx: gx, gy: gy);
        if (roads.contains(cell) || _isHouseCell(cell) || isCityPlazaCell(cell)) continue;
        // A pool reaches 1.2 tiles; keep 0.4 more clear of every lamp and post.
        final nearLamp = lamps.any((l) {
          final dx = l.gx - (gx + 0.5), dy = l.gy - (gy + 0.5);
          return dx * dx + dy * dy < 1.6 * 1.6;
        });
        if (nearLamp) continue;
        // The plaza glow reaches 2.6 tiles from (6.5, 6.5): keep 0.2 more clear of it.
        final px = gx + 0.5 - 6.5, py = gy + 0.5 - 6.5;
        if (px * px + py * py < 2.8 * 2.8) continue;
        // A tree's crown and a bush are drawn up the screen from their foot: skip the foot's tile and the three behind it.
        if (plantCells.any((p) => p.gx - gx >= 0 && p.gx - gx <= 1 && p.gy - gy >= 0 && p.gy - gy <= 1)) continue;
        final point = stage.centreOf(cell);
        grass.add(_v(rgba, point) / 255);
      }
    }
    grass.sort();
    expect(grass.length, greaterThan(3), reason: 'guard: enough grass tiles away from the lamps');
    final p25 = grass[(grass.length * 0.25).floor()];
    final median = grass[grass.length ~/ 2];

    // The fountain is a lit sprite drawn up the screen from its cell, not ground: samples that land on it are not the
    // plaza stone. Its box comes from the constants the life layer's plaza path uses.
    final fountain = _fountainRect(stage);
    final plaza = <double>[];
    for (var gx = 5; gx <= 7; gx++) {
      for (var gy = 5; gy <= 7; gy++) {
        if ((gx: gx, gy: gy) == cityPlazaFountainCell) continue;
        for (final u in [0.15, 0.35, 0.5, 0.65, 0.85]) {
          for (final v in [0.15, 0.35, 0.5, 0.65, 0.85]) {
            final point = stage.project(gx + u, gy + v);
            if (fountain.contains(point)) continue;
            plaza.add(_v(rgba, point) / 255);
            highest = highest > _v(rgba, point) ? highest : _v(rgba, point);
          }
        }
      }
    }
    plaza.sort();
    final plazaMedian = plaza[plaza.length ~/ 2];
    for (final v in grass) {
      highest = highest > (v * 255).round() ? highest : (v * 255).round();
    }
    // ignore: avoid_print
    print(
      'LIGHT BAR grass n=${grass.length} p25=${p25.toStringAsFixed(3)} median=${median.toStringAsFixed(3)} '
      'plaza n=${plaza.length} median=${plazaMedian.toStringAsFixed(3)} highest ground byte=$highest '
      'grass=${grass.map((v) => v.toStringAsFixed(3)).toList()}',
    );

    expect(p25, inInclusiveRange(0.14, 0.20), reason: 'grass p25');
    expect(median, inInclusiveRange(0.14, 0.20), reason: 'grass median');
    expect(plazaMedian, inInclusiveRange(0.78, 0.86), reason: 'plaza median');
    expect(highest, lessThanOrEqualTo(235), reason: 'no lifted ground byte past 235');
  });

  testWidgets('New look night: the ground under one lamp pool and one post pool stays within 235', (tester) async {
    final rgba = await _nightFrame(tester);
    final layout = CityLayout.compute(size: _size, board: cityDemoSnapshot().board, rules: cityDemoSnapshot().rules);
    final placements = _placements();
    final lamp = _placements().singleWhere((p) => p.key == 'lamp_0');
    final post = _placements().singleWhere((p) => p.key == 'post_0');
    final lampPool = _poolTop(rgba, layout.stage, placements, lamp.gx, lamp.gy, cityV7LampRadius);
    final postPool = _poolTop(rgba, layout.stage, placements, post.gx, post.gy, cityV7LampRadius);
    expect(lampPool.n, greaterThan(100), reason: 'guard: ground samples under the lamp pool');
    expect(postPool.n, greaterThan(100), reason: 'guard: ground samples under the post pool');
    expect(lampPool.top, lessThanOrEqualTo(235), reason: 'lamp pool top ground byte');
    expect(postPool.top, lessThanOrEqualTo(235), reason: 'post pool top ground byte');
  });
}
