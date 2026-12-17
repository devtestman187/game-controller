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
import 'package:party_host/src/city/art/city_dusk_cutout.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_house_sprites_provider.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_plants.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_prop_layer.dart';
import 'package:party_host/src/city/art/city_prop_sprites.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/art/city_tiles.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/city_snapshot.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:toy_look/toy_look.dart';

import 'city_art_support.dart';
import 'house_sprites_test.dart' show fixtureSprites;

/// Batch 3 slice E, the gate: no placement of any layer but the sky stands on a road cell or a house plot (a post may stand
/// on a plaza road end, ruling 2A); a pawn is never hidden by a tree on its tile; the light bar and the unlit-prop median V are
/// measured on a New look night frame with the real batch 3 props. Numbers are printed; a value outside a bar is reported,
/// never tuned.

const _size = Size(1920, 1080);
const _manifestPath = '../../assets/images/city/props/manifest.json';
const _side = 200;
const _tolerance = 24;
const _red = Color(0xFFFF0000);
const _unlitExcluded = {'lamp', 'post', 'fountain', 'fox', 'hen', 'plaza_slab', 'cloud', 'moon'};
final _boundaryKey = GlobalKey();

List<CityPropPlacement> _placements() {
  final json = jsonDecode(File(_manifestPath).readAsStringSync()) as Map<String, Object?>;
  return [for (final p in json['placements']! as List<Object?>) CityPropPlacement.fromJson(p! as Map<String, Object?>)];
}

bool _isHouseCell(CityCell c) =>
    cityDistrictBlocks.values.any((b) => c.gx >= b.gx && c.gx <= b.gx + 1 && c.gy >= b.gy && c.gy <= b.gy + 1);

Future<ui.Image> _solid(Color colour, int side) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(Rect.fromLTWH(0, 0, side.toDouble(), side.toDouble()), Paint()..color = colour);
  final picture = recorder.endRecording();
  final image = await picture.toImage(side, side);
  picture.dispose();
  return image;
}

/// Hand-made props for the stacked frame: every sprite solid [colour], anchored at the middle of its image.
Future<CityPropSprites> _propsOf(Color colour, List<CityPropPlacement> placements) async {
  final image = await _solid(colour, _side);
  final sprite = (image: image, anchor: const Offset(_side / 2, _side / 2));
  return CityPropSprites(
    day: {for (final p in placements) p.sprite: sprite},
    night: {for (final p in placements) p.sprite: sprite},
    placements: placements,
  );
}

Rect _fountainRect(CityStage stage) {
  final c = stage.centreOf(cityPlazaFountainCell);
  return Rect.fromLTRB(
    c.dx - cityFountainHalfWidthUnits * stage.unit,
    c.dy - cityFountainUpUnits * stage.unit,
    c.dx + cityFountainHalfWidthUnits * stage.unit,
    c.dy + cityFountainDownUnits * stage.unit,
  );
}

int _v(Uint8List rgba, Offset p) {
  final i = (p.dy.round() * _size.width.round() + p.dx.round()) * 4;
  return [rgba[i], rgba[i + 1], rgba[i + 2]].reduce((a, b) => a > b ? a : b);
}

(int, int, int) _rgb(Color c) => ((c.r * 255).round(), (c.g * 255).round(), (c.b * 255).round());

bool _near((int, int, int) a, (int, int, int) b) =>
    (a.$1 - b.$1).abs() <= _tolerance && (a.$2 - b.$2).abs() <= _tolerance && (a.$3 - b.$3).abs() <= _tolerance;

/// The New look night map as the app shows it: the widget with the real batch 3 prop sprites, the life layer off.
Future<({Uint8List rgba, CityPropSprites props})> _nightMapFrame(WidgetTester tester) async {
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
        cityHouseSpriteLoaderProvider.overrideWithValue(fixtureSprites),
        // The real props at full size, both sets: the plain provider this test reads is the one the map draws.
        cityPropSpriteLoaderProvider.overrideWithValue(loadCityPropSprites),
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
                child: CityMapView(snapshot: cityDemoSnapshot(), dusk: true),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  final container = ProviderScope.containerOf(tester.element(find.byType(CityMapView)));
  container.read(lookSettingsProvider.notifier).setNewLook(true);
  final props = (await tester.runAsync(() => container.read(cityPropSpritesProvider.future)))!;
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
  return (rgba: bytes!, props: props);
}

/// The still layer, then the night tint with its cut-out (dark only), then the overlay, as the map stacks them.
Future<Uint8List> _stacked({
  required CityNight night,
  required CityPropSprites props,
  required bool dark,
  CityOverlayPainter? overlay,
}) async {
  final layout = CityLayout.compute(size: _size, board: night.board, rules: night.rules);
  final look = ToyLook.build(palette: ToyPalette.sunny, tv: true);
  final cache = CityStaticCache();
  final painter = CityPainter(
    layout: layout,
    board: night.board,
    look: look,
    cache: cache,
    daylight: !dark,
    propSprites: props,
    nightMix: dark ? 1 : 0,
    newLook: true,
  );
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  painter.paintStatic(canvas);
  if (dark) {
    CityDuskCutoutPainter(
      layout: layout,
      sprites: null,
      props: props,
      newLook: true,
      look: look,
      tint: cityDuskTint,
    ).paint(canvas, _size);
  }
  overlay?.paint(canvas, _size);
  final image = await recorder.endRecording().toImage(_size.width.round(), _size.height.round());
  final bytes = (await image.toByteData())!.buffer.asUint8List();
  cache.dispose();
  return bytes;
}

void main() {
  test(
    'no placement of any layer but the sky is on a road cell or a house plot (posts may stand on plaza road ends)',
    () {
      final roads = {for (final road in cityRoadCells.values) ...road};
      final offenders = <String>[];
      var checked = 0;
      for (final p in _placements()) {
        if (p.layer == 'sky') continue;
        checked++;
        final cell = (gx: p.gx.floor(), gy: p.gy.floor());
        if (p.sprite != 'post' && roads.contains(cell)) offenders.add('${p.key} on a road cell');
        if (_isHouseCell(cell)) offenders.add('${p.key} in a house plot');
      }
      // ignore: avoid_print
      print('GATE road/plot placements checked=$checked offenders=$offenders');
      expect(checked, greaterThan(90), reason: 'guard: the manifest has the batch 3 placements');
      expect(offenders, isEmpty);
    },
  );

  test('a pawn on a tree\'s tile is drawn over the tree: its own colour at its centre, day and night', () async {
    final night = CityNight.start(playerIds: const ['p1', 'p2']);
    final token = CityScene.from(citySnapshot(night)).tokens.singleWhere((t) => t.playerId == 'p1');
    final layout = CityLayout.compute(size: _size, board: night.board, rules: night.rules);
    final cell = cityRoadCells[token.roadId]!.first;
    final tree = CityPropPlacement(key: 'ball_dark_0', sprite: 'ball_dark', gx: cell.gx + 0.5, gy: cell.gy + 0.5, z: 0);
    final props = await _propsOf(_red, [tree]);
    final look = ToyLook.build(palette: ToyPalette.sunny, tv: true);
    final seat = _rgb(cityPlayerColour(token.seat));
    for (final dark in [false, true]) {
      final overlay = CityOverlayPainter(
        layout: layout,
        scene: CityScene(roads: const [], tokens: [token], gate: null, hasRoadworksCone: false, strip: const []),
        look: look,
        daylight: !dark,
        newLook: true,
      );
      final head = layout.stage.centreOf(cell).translate(-overlay.tokenRadius * 0.7, -overlay.tokenRadius * 0.9);
      int at(Uint8List rgba, int channel) =>
          rgba[(head.dy.round() * _size.width.round() + head.dx.round()) * 4 + channel];
      (int, int, int) pixel(Uint8List rgba) => (at(rgba, 0), at(rgba, 1), at(rgba, 2));
      final treeOnly = pixel(await _stacked(night: night, props: props, dark: dark));
      final withPawn = pixel(await _stacked(night: night, props: props, dark: dark, overlay: overlay));
      final label = dark ? 'night' : 'day';
      // ignore: avoid_print
      print('GATE pawn $label tree-only=$treeOnly with-pawn=$withPawn seat=$seat');
      if (dark) {
        // The night tint is over the tree, so it is no longer pure red: the guard is that it is not the seat colour.
        expect(_near(treeOnly, seat), isFalse, reason: 'guard: the tinted tree is not the pawn colour (night)');
        expect(treeOnly, isNot(equals(withPawn)), reason: 'guard: the pawn changes the pixel (night)');
      } else {
        expect(_near(treeOnly, _rgb(_red)), isTrue, reason: 'guard: the tree shows under the pawn ($label)');
      }
      expect(_near(withPawn, seat), isTrue, reason: 'the pawn is drawn over the tree ($label)');
    }
  });

  testWidgets('batch 4D C1: grass sampled per pixel, same prop mask, n >= 20, p25 and median 0.14-0.20', (
    tester,
  ) async {
    final frame = await _nightMapFrame(tester);
    final rgba = frame.rgba;
    final props = frame.props;
    final layout = CityLayout.compute(size: _size, board: cityDemoSnapshot().board, rules: cityDemoSnapshot().rules);
    final stage = layout.stage;
    final lamps = _placements().where((p) => p.sprite == 'lamp' || p.sprite == 'post').toList();
    final roads = {for (final road in cityRoadCells.values) ...road};
    final plantCells = [for (final plant in cityPlants()) plant.cell];
    final fountain = _fountainRect(stage);
    final pixelCache = <String, ByteData>{};
    final shapes = <({CityPropPlacement p, Rect rect, ui.Image image, ByteData data})>[];
    for (final p in props.placements) {
      final sprite = props.spriteFor(p.sprite, daylight: false);
      if (sprite == null) continue;
      final data = pixelCache[p.sprite] ??= (await tester.runAsync<ByteData?>(() => sprite.image.toByteData()))!;
      shapes.add((p: p, rect: cityPropRect(props, stage, p, sprite), image: sprite.image, data: data));
    }
    bool underProp(Offset point) {
      for (final s in shapes) {
        if (!s.rect.contains(point)) continue;
        final scale = s.rect.width / s.image.width;
        final x = ((point.dx - s.rect.left) / scale).floor().clamp(0, s.image.width - 1);
        final y = ((point.dy - s.rect.top) / scale).floor().clamp(0, s.image.height - 1);
        if (s.data.getUint8((y * s.image.width + x) * 4 + 3) > 0) return true;
      }
      return false;
    }

    // Five by five points in each grass cell, each read from the frame and kept only where no prop's sprite is opaque.
    final grass = <double>[];
    for (var gx = 0; gx < cityGridSide; gx++) {
      for (var gy = 0; gy < cityGridSide; gy++) {
        final cell = (gx: gx, gy: gy);
        if (roads.contains(cell) || _isHouseCell(cell) || isCityPlazaCell(cell)) continue;
        final nearLamp = lamps.any((l) {
          final dx = l.gx - (gx + 0.5), dy = l.gy - (gy + 0.5);
          return dx * dx + dy * dy < 1.6 * 1.6;
        });
        if (nearLamp) continue;
        final px = gx + 0.5 - 6.5, py = gy + 0.5 - 6.5;
        if (px * px + py * py < 2.8 * 2.8) continue;
        if (plantCells.any((p) => p.gx - gx >= 0 && p.gx - gx <= 1 && p.gy - gy >= 0 && p.gy - gy <= 1)) continue;
        for (final u in [0.1, 0.3, 0.5, 0.7, 0.9]) {
          for (final v in [0.1, 0.3, 0.5, 0.7, 0.9]) {
            final point = stage.project(gx + u, gy + v);
            if (fountain.contains(point) || underProp(point)) continue;
            grass.add(_v(rgba, point) / 255);
          }
        }
      }
    }
    grass.sort();
    final p25 = grass[(grass.length * 0.25).floor()];
    final median = grass[grass.length ~/ 2];
    // ignore: avoid_print
    print('C1 grass n=${grass.length} p25=${p25.toStringAsFixed(4)} median=${median.toStringAsFixed(4)}');
    expect(grass.length, greaterThanOrEqualTo(20), reason: 'enough grass samples');
    expect(p25, inInclusiveRange(0.14, 0.20));
    expect(median, inInclusiveRange(0.14, 0.20));
  });

  testWidgets(
    'batch 3 light bar: grass p25..median 0.14-0.20, plaza median 0.78-0.86, no ground byte past 235, unlit props 0.10-0.26',
    (tester) async {
      final frame = await _nightMapFrame(tester);
      final rgba = frame.rgba;
      final props = frame.props;
      final layout = CityLayout.compute(size: _size, board: cityDemoSnapshot().board, rules: cityDemoSnapshot().rules);
      final stage = layout.stage;
      final lamps = _placements().where((p) => p.sprite == 'lamp' || p.sprite == 'post').toList();
      final roads = {for (final road in cityRoadCells.values) ...road};
      final plantCells = [for (final plant in cityPlants()) plant.cell];
      final fountain = _fountainRect(stage);
      // Each night sprite's pixels, read back once, so a point is "under a prop" only where the sprite is not transparent.
      final pixelCache = <String, ByteData>{};
      final shapes = <({CityPropPlacement p, Rect rect, ui.Image image, ByteData data})>[];
      for (final p in props.placements) {
        final sprite = props.spriteFor(p.sprite, daylight: false);
        if (sprite == null) continue;
        final data = pixelCache[p.sprite] ??= (await tester.runAsync<ByteData?>(() => sprite.image.toByteData()))!;
        shapes.add((p: p, rect: cityPropRect(props, stage, p, sprite), image: sprite.image, data: data));
      }
      bool underProp(Offset point) {
        for (final s in shapes) {
          if (!s.rect.contains(point)) continue;
          final scale = s.rect.width / s.image.width;
          final x = ((point.dx - s.rect.left) / scale).floor().clamp(0, s.image.width - 1);
          final y = ((point.dy - s.rect.top) / scale).floor().clamp(0, s.image.height - 1);
          if (s.data.getUint8((y * s.image.width + x) * 4 + 3) > 0) return true;
        }
        return false;
      }

      final grass = <double>[];
      var highest = 0;
      for (var gx = 0; gx < cityGridSide; gx++) {
        for (var gy = 0; gy < cityGridSide; gy++) {
          final cell = (gx: gx, gy: gy);
          if (roads.contains(cell) || _isHouseCell(cell) || isCityPlazaCell(cell)) continue;
          final nearLamp = lamps.any((l) {
            final dx = l.gx - (gx + 0.5), dy = l.gy - (gy + 0.5);
            return dx * dx + dy * dy < 1.6 * 1.6;
          });
          if (nearLamp) continue;
          final px = gx + 0.5 - 6.5, py = gy + 0.5 - 6.5;
          if (px * px + py * py < 2.8 * 2.8) continue;
          if (plantCells.any((p) => p.gx - gx >= 0 && p.gx - gx <= 1 && p.gy - gy >= 0 && p.gy - gy <= 1)) continue;
          final point = stage.centreOf(cell);
          if (underProp(point) || fountain.contains(point)) continue;
          grass.add(_v(rgba, point) / 255);
          highest = math.max(highest, _v(rgba, point));
        }
      }
      grass.sort();
      expect(grass.length, greaterThan(3), reason: 'guard: enough grass tiles clear of the props');
      final p25 = grass[(grass.length * 0.25).floor()];
      final median = grass[grass.length ~/ 2];

      final plaza = <double>[];
      for (var gx = 5; gx <= 7; gx++) {
        for (var gy = 5; gy <= 7; gy++) {
          if ((gx: gx, gy: gy) == cityPlazaFountainCell) continue;
          for (final u in [0.15, 0.35, 0.5, 0.65, 0.85]) {
            for (final v in [0.15, 0.35, 0.5, 0.65, 0.85]) {
              final point = stage.project(gx + u, gy + v);
              if (fountain.contains(point) || underProp(point)) continue;
              plaza.add(_v(rgba, point) / 255);
              highest = math.max(highest, _v(rgba, point));
            }
          }
        }
      }
      plaza.sort();
      expect(plaza.length, greaterThan(20), reason: 'guard: plaza samples clear of the props');
      final plazaMedian = plaza[plaza.length ~/ 2];

      // The unlit props on screen: each opaque pixel of its night sprite, read back from the frame (the tint is over them).
      final unlit = <double>[];
      for (final s in shapes) {
        if (_unlitExcluded.contains(s.p.sprite)) continue;
        final rect = s.rect;
        final data = s.data;
        final scale = rect.width / s.image.width;
        for (var y = 0; y < s.image.height; y += 4) {
          for (var x = 0; x < s.image.width; x += 4) {
            if (data.getUint8((y * s.image.width + x) * 4 + 3) != 255) continue;
            final point = rect.topLeft + Offset((x + 0.5) * scale, (y + 0.5) * scale);
            if (point.dx < 0 || point.dy < 0 || point.dx >= _size.width || point.dy >= _size.height) continue;
            unlit.add(_v(rgba, point) / 255);
          }
        }
      }
      unlit.sort();
      expect(unlit.length, greaterThan(100), reason: 'guard: opaque pixels of the unlit props on screen');
      final unlitMedian = unlit[unlit.length ~/ 2];

      // ignore: avoid_print
      print(
        'GATE LIGHT BAR grass n=${grass.length} p25=${p25.toStringAsFixed(3)} median=${median.toStringAsFixed(3)} '
        'plaza n=${plaza.length} median=${plazaMedian.toStringAsFixed(3)} highest ground byte=$highest '
        'unlit-prop n=${unlit.length} median V=${unlitMedian.toStringAsFixed(3)}',
      );

      expect(p25, inInclusiveRange(0.14, 0.20), reason: 'grass p25');
      expect(median, inInclusiveRange(0.14, 0.20), reason: 'grass median');
      expect(plazaMedian, inInclusiveRange(0.78, 0.86), reason: 'plaza median');
      expect(highest, lessThanOrEqualTo(235), reason: 'no lifted ground byte past 235');
      expect(unlitMedian, inInclusiveRange(0.10, 0.26), reason: 'unlit-prop median V at night (ruling 16)');
    },
  );
}
