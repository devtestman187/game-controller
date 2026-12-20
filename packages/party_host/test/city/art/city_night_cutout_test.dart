import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_dusk_cutout.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_house_sprites.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_plants.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_prop_layer.dart';
import 'package:party_host/src/city/art/city_prop_sprites.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:toy_look/toy_look.dart';

/// Slice 2E: the night cut-out takes lit shapes (houses, lamps, posts, the plaza slab) out of the tint, and puts back the
/// tint where an unlit thing is drawn in front of one. Props are solid: day red, night blue (200 px square); houses are
/// solid too (day green, night white, 128 px square). A pixel then names whether the tint lies over it.

const _size = Size(1920, 1080);
const _manifestPath = '../../assets/images/city/props/manifest.json';
const _blue = (0, 0, 255);
const _white = (255, 255, 255);

Future<ui.Image> _solid(Color colour, int side) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(Rect.fromLTWH(0, 0, side.toDouble(), side.toDouble()), Paint()..color = colour);
  final picture = recorder.endRecording();
  final image = await picture.toImage(side, side);
  picture.dispose();
  return image;
}

Future<CityPropSprites> _props({int side = 200}) async {
  final day = await _solid(const Color(0xFFFF0000), side);
  final night = await _solid(const Color(0xFF0000FF), side);
  return CityPropSprites.fromManifest(
    File(_manifestPath).readAsStringSync(),
    (file) async => file.startsWith('day/') ? day : night,
  );
}

String _houseManifest() => jsonEncode({
  'version': 2,
  'tilePx': 384,
  'canvasPx': 640,
  'sets': {
    for (final set in ['day', 'night'])
      set: {
        for (final kind in ['cog', 'candy', 'pepper', 'lantern'])
          for (var i = 0; i < 4; i++)
            '${kind}_$i': {
              'file': '$set/${kind}_$i.webp',
              'anchorX': 64,
              'anchorY': 100,
              'offsetX': 256,
              'offsetY': 368,
            },
      },
  },
});

Future<CityHouseSprites> _houses() async {
  final day = await _solid(const Color(0xFF00FF00), 128);
  final night = await _solid(const Color(0xFFFFFFFF), 128);
  return CityHouseSprites.fromManifest(_houseManifest(), (file) async => file.startsWith('day/') ? day : night);
}

ToyLook _look() => ToyLook.build(palette: ToyPalette.sunny, tv: false);

CityLayout _layout({CityCamera? camera}) {
  final snapshot = cityDemoSnapshot();
  return CityLayout.compute(size: _size, board: snapshot.board, rules: snapshot.rules, camera: camera);
}

typedef _Frame = ({Uint8List rgba, int width});

/// The still layer at night with the New look, then (when [cut]) the cut-out tint over it, as the map stacks them.
Future<_Frame> _frame(
  WidgetTester tester, {
  required CityHouseSprites houses,
  required CityPropSprites props,
  required bool cut,
  CityCamera? camera,
  List<CityCutShape> extraShapes = const [],
}) async {
  final layout = _layout(camera: camera);
  final snapshot = cityDemoSnapshot();
  final cache = CityStaticCache();
  addTearDown(cache.dispose);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  CityPainter(
    layout: layout,
    board: snapshot.board,
    look: _look(),
    cache: cache,
    houseSprites: houses,
    propSprites: props,
    nightMix: 1,
    newLook: true,
  ).paintStatic(canvas);
  if (cut) {
    CityDuskCutoutPainter(
      layout: layout,
      sprites: houses,
      props: props,
      newLook: true,
      look: _look(),
      tint: cityDuskTint,
      extraShapes: extraShapes,
    ).paint(canvas, _size);
  }
  final picture = recorder.endRecording();
  final image = await tester.runAsync(() => picture.toImage(_size.width.round(), _size.height.round()));
  final data = await tester.runAsync(() => image!.toByteData());
  final bytes = Uint8List.fromList(data!.buffer.asUint8List());
  image!.dispose();
  picture.dispose();
  return (rgba: bytes, width: _size.width.round());
}

(int, int, int) _px(_Frame frame, Offset p) {
  final i = (p.dy.round() * frame.width + p.dx.round()) * 4;
  return (frame.rgba[i], frame.rgba[i + 1], frame.rgba[i + 2]);
}

/// The blend of [tint] over [ground] (opaque), per channel, rounded: the spec's formula, written out here.
(int, int, int) _tinted((int, int, int) ground) {
  int mix(int g, double t) => (t * 255 * cityDuskTint.a + g * (1 - cityDuskTint.a)).round();
  return (mix(ground.$1, cityDuskTint.r), mix(ground.$2, cityDuskTint.g), mix(ground.$3, cityDuskTint.b));
}

void _expectNear((int, int, int) actual, (int, int, int) expected, String reason, {int by = 2}) {
  expect(
    (actual.$1 - expected.$1).abs() <= by &&
        (actual.$2 - expected.$2).abs() <= by &&
        (actual.$3 - expected.$3).abs() <= by,
    isTrue,
    reason: '$reason: $actual is not within $by of $expected',
  );
}

CityPropPlacement _placement(CityPropSprites props, String key) =>
    props.placements.singleWhere((placement) => placement.key == key);

/// Where the anchor pixel of lamp [key] lands, and the screen px per image px, worked out from the manifest.
({Offset anchor, double scale, Offset anchorPx}) _lamp(CityPropSprites props, CityLayout layout, String key) {
  final placement = _placement(props, key);
  final sprite = props.spriteFor(placement.sprite, daylight: false)!;
  return (
    anchor: layout.stage.project(placement.gx, placement.gy, placement.z),
    scale: layout.stage.tileWidth / 384,
    anchorPx: sprite.anchor,
  );
}

/// The on-screen rect of the house on the first cell of [corner]'s block (fixture: anchor (64, 100), 128 px square).
Rect _houseRect(CityLayout layout, String corner) {
  final block = cityDistrictBlocks[corner]!;
  final scale = layout.stage.tileWidth / 384;
  final centre = layout.stage.centreOf((gx: block.gx, gy: block.gy));
  return Rect.fromLTWH(centre.dx - 64 * scale, centre.dy - 100 * scale, 128 * scale, 128 * scale);
}

void main() {
  testWidgets('a lamp pixel at night is the night sprite pixel, untinted', (tester) async {
    final houses = await _houses();
    final props = await _props();
    final layout = _layout();
    final lamp = _lamp(props, layout, 'lamp_3');
    final frame = await _frame(tester, houses: houses, props: props, cut: true);
    expect(_px(frame, lamp.anchor + const Offset(0, -4)), _blue, reason: 'on the anchor, inside the lamp');
    expect(
      _px(frame, lamp.anchor + Offset(30 * lamp.scale, -30 * lamp.scale)),
      _blue,
      reason: 'inside, off the anchor',
    );
  });

  testWidgets('a ground pixel beside a lamp is tinted ground', (tester) async {
    final houses = await _houses();
    final props = await _props();
    final layout = _layout();
    final lamp = _lamp(props, layout, 'lamp_3');
    final spot = lamp.anchor + Offset(-lamp.anchorPx.dx * lamp.scale - 8, -20 * lamp.scale);
    final plain = await _frame(tester, houses: houses, props: props, cut: false);
    final cut = await _frame(tester, houses: houses, props: props, cut: true);
    final ground = _px(plain, spot);
    expect(ground, isNot(_blue), reason: 'guard: the spot is ground, not the lamp');
    _expectNear(_px(cut, spot), _tinted(ground), 'ground beside the lamp');
  });

  testWidgets('the plaza at night keeps its cut-out stone colour, with no tint over it', (tester) async {
    final houses = await _houses();
    // Tiny props: the posts stand all over the slab, and a full-size sprite would hide the stone under test.
    final props = await _props(side: 4);
    final layout = _layout();
    final frame = await _frame(tester, houses: houses, props: props, cut: true);
    // Tile (5, 6) is odd (11) and tile (6, 5) is odd too; (5, 5) is even. Literals from the ground values file:
    // even #B99A76, odd #D1B086. A point near the tile's back edge, outside the inlay.
    Offset top(int gx, int gy) => layout.stage.project(gx + 0.5, gy + 0.09);
    _expectNear(_px(frame, top(5, 5)), (0xB9, 0x9A, 0x76), 'even stone', by: 24);
    _expectNear(_px(frame, top(5, 6)), (0xD1, 0xB0, 0x86), 'odd stone', by: 24);
  });

  testWidgets('an unlit shape drawn in front of a house leaves that part of it tinted', (tester) async {
    final houses = await _houses();
    final props = await _props();
    final layout = _layout();
    final house = _houseRect(layout, 'cog-hill');
    final right = Rect.fromLTRB(house.center.dx, house.top, house.right, house.bottom);
    final occluder = (
      depth: 1.0,
      afterPlaza: false,
      lit: false,
      paint: (Canvas canvas) => canvas.drawRect(
        right,
        Paint()
          ..color = const Color(0xFF000000)
          ..blendMode = BlendMode.dstOut,
      ),
    );
    final frame = await _frame(tester, houses: houses, props: props, cut: true, extraShapes: [occluder]);
    expect(
      _px(frame, Offset(house.left + house.width * 0.25, house.center.dy)),
      _white,
      reason: 'the open half is lit',
    );
    _expectNear(
      _px(frame, Offset(house.left + house.width * 0.75, house.center.dy)),
      _tinted(_white),
      'the covered half keeps the tint',
    );
  });

  testWidgets('an unlit shape drawn behind a house changes nothing: the house stays lit', (tester) async {
    final houses = await _houses();
    final props = await _props();
    final layout = _layout();
    // pepper-park's house is in front of the plaza (gx + gy over 13), so the still layer draws it after the unlit things.
    final house = _houseRect(layout, 'pepper-park');
    final occluder = (
      depth: 1.0,
      afterPlaza: false,
      lit: false,
      paint: (Canvas canvas) => canvas.drawRect(
        house,
        Paint()
          ..color = const Color(0xFF000000)
          ..blendMode = BlendMode.dstOut,
      ),
    );
    final frame = await _frame(tester, houses: houses, props: props, cut: true, extraShapes: [occluder]);
    expect(_px(frame, house.center), _white);
  });

  test('the shape list holds one unlit shape per static tree, and the plaza slab only with the New look', () async {
    final houses = await _houses();
    final props = await _props();
    final layout = _layout();
    final on = cityDuskCutShapes(layout: layout, sprites: houses, props: props, newLook: true, look: _look());
    final off = cityDuskCutShapes(layout: layout, sprites: houses, props: null, newLook: false, look: _look());
    // Batch 3B: with the props loaded the old static trees are off, and the unlit shapes are the 61 trees, bushes, hedge,
    // flowers, tufts and reeds of the props. Without props one unlit shape per static tree.
    expect(on.where((s) => !s.lit), hasLength(61));
    expect(off.where((s) => !s.lit), hasLength(cityStaticTreeCells().length));
    // 16 houses; with the New look also 30 lamps and posts, the fountain and the plaza slab.
    expect(off.where((s) => s.lit), hasLength(16));
    expect(on.where((s) => s.lit), hasLength(16 + 30 + 1 + 1));
  });

  test('New look at night with no sprites loaded: the plaza slab is the only hole in the tint', () {
    final layout = _layout();
    final shapes = cityDuskCutShapes(layout: layout, sprites: null, props: null, newLook: true, look: _look());
    final lit = shapes.where((s) => s.lit).toList();
    expect(lit, hasLength(1), reason: 'no house and no prop hole');
    expect(lit.single.depth, cityPlazaDepth, reason: 'the one hole is the plaza slab');
  });

  testWidgets('the cut follows a pan and a zoom: a lamp and the ground beside it', (tester) async {
    final houses = await _houses();
    final props = await _props();
    final camera = CityCamera(
      tileWidth: _layout().stage.unit * cityTileUnits * 1.6,
      focus: cityCellCentreUnits((gx: 3, gy: 1)),
      at: const Offset(900, 500),
    );
    final layout = _layout(camera: camera);
    expect(layout.stage.tileWidth, greaterThan(_layout().stage.tileWidth * 1.5), reason: 'guard: zoomed in');
    final lamp = _lamp(props, layout, 'lamp_3');
    expect(lamp.anchor.dx, inInclusiveRange(200, _size.width - 200), reason: 'guard: the lamp is on screen');
    final plain = await _frame(tester, houses: houses, props: props, cut: false, camera: camera);
    final cut = await _frame(tester, houses: houses, props: props, cut: true, camera: camera);
    expect(_px(cut, lamp.anchor + const Offset(0, -4)), _blue);
    expect(_px(cut, lamp.anchor + Offset(30 * lamp.scale, -30 * lamp.scale)), _blue);
    final spot = lamp.anchor + Offset(-lamp.anchorPx.dx * lamp.scale - 8, -20 * lamp.scale);
    expect(_px(plain, spot), isNot(_blue), reason: 'guard: ground');
    _expectNear(_px(cut, spot), _tinted(_px(plain, spot)), 'ground beside the lamp after a pan and zoom');
  });
}
