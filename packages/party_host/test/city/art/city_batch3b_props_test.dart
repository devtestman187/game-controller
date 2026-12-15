import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_dusk_cutout.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_house_sprites.dart';
import 'package:party_host/src/city/art/city_house_sprites_provider.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_prop_layer.dart';
import 'package:party_host/src/city/art/city_prop_sprites.dart';
import 'package:party_host/src/city/art/city_props.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:toy_look/toy_look.dart';

/// Batch 3 slice B: every other layer-prop placement (trees, bushes, the hedge, flowers, tufts, reeds, the fountain) is drawn in
/// the still layer, depth-sorted with the houses, lamps and posts; the beds and the pond lie under all of them; at night the
/// unlit props stay under the tint and the fountain is lit.

const _size = Size(1920, 1080);
const _manifestPath = '../../assets/images/city/props/manifest.json';
const _side = 200;
const _scale = 129.5 / 384;

const _red = Color(0xFFFF0000);
const _blue = Color(0xFF0000FF);
const _green = Color(0xFF00FF00);
const _white = Color(0xFFFFFFFF);
const _orange = Color(0xFFFF8000);

Future<ui.Image> _solid(Color colour, int side) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(Rect.fromLTWH(0, 0, side.toDouble(), side.toDouble()), Paint()..color = colour);
  final picture = recorder.endRecording();
  final image = await picture.toImage(side, side);
  picture.dispose();
  return image;
}

/// The real manifest, every day image solid red and every night image solid blue.
Future<CityPropSprites> _realProps() async {
  final day = await _solid(_red, _side);
  final night = await _solid(_blue, _side);
  return CityPropSprites.fromManifest(
    File(_manifestPath).readAsStringSync(),
    (file) async => file.startsWith('day/') ? day : night,
  );
}

/// Hand-made props: [colours] gives each sprite's (day, night) colour, anchored at the middle of a 200 px image.
Future<CityPropSprites> _propsOf(Map<String, (Color, Color)> colours, List<CityPropPlacement> placements) async {
  final day = <String, CityPropSprite>{};
  final night = <String, CityPropSprite>{};
  for (final entry in colours.entries) {
    day[entry.key] = (image: await _solid(entry.value.$1, _side), anchor: const Offset(_side / 2, _side / 2));
    night[entry.key] = (image: await _solid(entry.value.$2, _side), anchor: const Offset(_side / 2, _side / 2));
  }
  return CityPropSprites(day: day, night: night, placements: placements);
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
  final day = await _solid(_green, 128);
  final night = await _solid(_white, 128);
  return CityHouseSprites.fromManifest(_houseManifest(), (file) async => file.startsWith('day/') ? day : night);
}

ToyLook _look() => ToyLook.build(palette: ToyPalette.sunny, tv: false);

CityLayout _layout() {
  final snapshot = cityDemoSnapshot();
  return CityLayout.compute(size: _size, board: snapshot.board, rules: snapshot.rules);
}

CityPainter _painter({
  required bool daylight,
  required CityPropSprites props,
  CityHouseSprites? houses,
  double? nightMix,
}) {
  final snapshot = cityDemoSnapshot();
  final cache = CityStaticCache();
  addTearDown(cache.dispose);
  return CityPainter(
    layout: _layout(),
    board: snapshot.board,
    look: _look(),
    cache: cache,
    daylight: daylight,
    houseSprites: houses,
    propSprites: props,
    nightMix: nightMix,
    newLook: true,
  );
}

typedef _Frame = ({Uint8List rgba, int width});

Future<_Frame> _render(void Function(Canvas canvas) paint) async {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await picture.toImage(_size.width.round(), _size.height.round());
  picture.dispose();
  final data = (await image.toByteData())!;
  return (rgba: data.buffer.asUint8List(), width: image.width);
}

/// The still layer at night with the New look, then the cut-out tint over it, as the map stacks them.
Future<_Frame> _nightFrame({required CityPropSprites props, CityHouseSprites? houses}) {
  final layout = _layout();
  return _render((canvas) {
    _painter(daylight: false, props: props, houses: houses, nightMix: 1).paintStatic(canvas);
    CityDuskCutoutPainter(
      layout: layout,
      sprites: houses,
      props: props,
      newLook: true,
      look: _look(),
      tint: cityDuskTint,
    ).paint(canvas, _size);
  });
}

(int, int, int) _px(_Frame frame, Offset p) {
  final i = (p.dy.round() * frame.width + p.dx.round()) * 4;
  return (frame.rgba[i], frame.rgba[i + 1], frame.rgba[i + 2]);
}

(int, int, int) _rgb(Color c) => ((c.r * 255).round(), (c.g * 255).round(), (c.b * 255).round());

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

Offset _anchorOf(CityPropPlacement p) => CityStage.fit(_size).project(p.gx, p.gy, p.z);

void main() {
  test('every upright placement is drawn once: counts by sprite from the manifest', () async {
    final props = await _realProps();
    final items = cityStillItems(CityStage.fit(_size), _look(), props, daylight: true, nightMix: 0);
    final ids = items.map((item) => item.id).toList();
    expect(ids.toSet(), hasLength(ids.length), reason: 'no item twice');
    final spriteOf = {for (final p in props.placements) p.key: p.sprite};
    final counts = <String, int>{};
    for (final id in ids) {
      if (id.startsWith('house:')) continue;
      counts.update(spriteOf[id]!, (n) => n + 1, ifAbsent: () => 1);
    }
    // Literals from the art inventory (job list, batch 3): 92 upright props, none of the fox, hens, clouds, moon or slab.
    expect(counts, {
      'lamp': 18,
      'post': 12,
      'ball_dark': 9,
      'ball_light': 9,
      'pine_dark': 2,
      'pine_light': 2,
      'bush_dark': 4,
      'bush_light': 5,
      'hedge': 1,
      'flower_lavender': 10,
      'flower_pink': 3,
      'flower_white': 5,
      'flower_yellow': 3,
      'tuft': 5,
      'reeds_a': 1,
      'reeds_b': 1,
      'reeds_c': 1,
      'fountain': 1,
    });
    expect(ids.where((id) => id.startsWith('house:')), hasLength(16));
    final ground = cityGroundProps(props);
    expect(ground.where((p) => p.sprite == 'bed'), hasLength(3));
    expect(ground.where((p) => p.sprite == 'pond'), hasLength(1));
    expect(ground, hasLength(4), reason: 'no plaza slab, no sky');
  });

  test('the provider does not decode the plaza slab, and decodes the rest of both sets', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final image = await _solid(_red, 4);
    final paths = <String>[];
    final sprites = await loadCityPropSprites(
      decode: (path) async {
        paths.add(path);
        return image;
      },
    );
    expect(paths.where((path) => path.contains('plaza_slab')), isEmpty);
    expect(paths, hasLength(47), reason: '23 day sprites and 24 night sprites (the moon is night only), no slab');
    expect(sprites.spriteFor('plaza_slab', daylight: true), isNull);
    expect(sprites.spriteFor('fountain', daylight: false), isNotNull);
  });

  test('the pond and the beds lie under a neighbouring prop, even one standing behind them', () async {
    const treeBehind = (gx: 4.9, gy: 1.9);
    for (final ground in ['pond', 'bed']) {
      final props = await _propsOf(
        {ground: (_green, _green), 'ball_dark': (_red, _blue)},
        [
          CityPropPlacement(key: '${ground}_0', sprite: ground, gx: 5, gy: 2, z: 0, layer: 'ground'),
          CityPropPlacement(key: 'ball_dark_0', sprite: 'ball_dark', gx: treeBehind.gx, gy: treeBehind.gy, z: 0),
        ],
      );
      final groundAnchor = _anchorOf(props.placements.first);
      final treeAnchor = _anchorOf(props.placements.last);
      expect(cityPropDepth(props.placements.last), lessThan(cityPropDepth(props.placements.first)), reason: 'guard');
      final image = await _render(_painter(daylight: true, props: props, nightMix: 0).paintStatic);
      // Where both images lie: the tree is on top. Where only the flat one lies (below the tree's bottom edge): its own colour.
      final both = groundAnchor + const Offset(0, -10);
      final onlyGround = Offset(groundAnchor.dx, treeAnchor.dy + 100 * _scale + 2);
      expect(onlyGround.dy, lessThan(groundAnchor.dy + 100 * _scale - 3), reason: 'guard: still inside the flat image');
      expect(_px(image, both), _rgb(_red), reason: '$ground under the tree');
      expect(_px(image, onlyGround), _rgb(_green), reason: '$ground drawn where nothing covers it');
    }
  });

  test('a flat sprite is drawn after the ground and before the houses: a house covers it', () async {
    final props = await _propsOf(
      {'pond': (_blue, _blue)},
      [const CityPropPlacement(key: 'pond_0', sprite: 'pond', gx: 1.5, gy: 1.5, z: 0, layer: 'ground')],
    );
    final houses = await _houses();
    final stage = CityStage.fit(_size);
    final house = cityDistrictHouseSprite(stage, 'cog-hill', 0, houses, daylight: true)!.dst;
    final anchor = _anchorOf(props.placements.single);
    final image = await _render(_painter(daylight: true, props: props, houses: houses, nightMix: 0).paintStatic);
    final inPond = anchor + const Offset(0, 30);
    expect(house.contains(inPond), isFalse, reason: 'guard: the sample is not under a house');
    expect(_px(image, inPond), _rgb(_blue), reason: 'the pond is drawn');
    expect(_px(image, house.center), _rgb(_green), reason: 'the house stands over the ground');
  });

  test('a tree in front of a house at night keeps its tint; the open part of the house stays lit', () async {
    final houses = await _houses();
    final stage = CityStage.fit(_size);
    final p0 = stage.project(0, 0);
    final ax = stage.project(1, 0) - p0;
    final ay = stage.project(0, 1) - p0;
    final det = ax.dx * ay.dy - ay.dx * ax.dy;
    // A tree whose anchor lies 0.15 tile (both ways) in front of a house's anchor point, found by solving the projection.
    for (final corner in cityDistrictBlocks.keys) {
      for (var i = 0; i < cityHousesPerDistrict; i++) {
        final house = cityDistrictHouseSprite(stage, corner, i, houses, daylight: false)!.dst;
        final houseAnchor = Offset(house.left + 64 * _scale, house.top + 100 * _scale);
        final t = houseAnchor - p0;
        final gx = (t.dx * ay.dy - ay.dx * t.dy) / det + 0.15;
        final gy = (ax.dx * t.dy - t.dx * ax.dy) / det + 0.15;
        final tree = CityPropPlacement(key: 'ball_dark_0', sprite: 'ball_dark', gx: gx, gy: gy, z: 0);
        if (gx + gy <= cityDistrictHouseDepth(corner, i)) continue;
        final overlap = _anchorOf(tree) + const Offset(0, -10);
        // 30 px above the house's anchor: inside the house (it reaches 33 px up), above the tree (its top is 24 px up).
        final houseOnly = houseAnchor + const Offset(0, -30);
        // Free of every other house standing in front of this one.
        bool clear(Offset point) {
          for (final c in cityDistrictBlocks.keys) {
            for (var j = 0; j < cityHousesPerDistrict; j++) {
              if (c == corner && j == i) continue;
              if (cityDistrictHouseSprite(stage, c, j, houses, daylight: false)!.dst.contains(point)) return false;
            }
          }
          return true;
        }

        if (!house.contains(overlap) || !house.contains(houseOnly) || !clear(overlap) || !clear(houseOnly)) continue;
        final props = await _propsOf({'ball_dark': (_red, _blue)}, [tree]);
        final frame = await _nightFrame(props: props, houses: houses);
        _expectNear(
          _px(frame, overlap),
          _tinted(_rgb(_blue)),
          'the tree in front of the house at $corner:$i is tinted',
        );
        expect(_px(frame, houseOnly), _rgb(_white), reason: 'the house above the tree is lit');
        return;
      }
    }
    fail('no house with a clear sample point in front of which a tree overlaps it');
  });

  test('the fountain at night is its night sprite pixel, with no tint, and is a lit shape in the cut', () async {
    const fountain = CityPropPlacement(key: 'fountain_0', sprite: 'fountain', gx: 6.5, gy: 6.5, z: 0.1);
    final props = await _propsOf({'fountain': (_green, _orange)}, [fountain]);
    final layout = _layout();
    final shapes = cityDuskCutShapes(layout: layout, sprites: null, props: props, newLook: true, look: null);
    expect(shapes.where((s) => s.lit), hasLength(2), reason: 'the plaza slab and the fountain');
    expect(shapes.where((s) => !s.lit), isEmpty);
    final frame = await _nightFrame(props: props);
    final anchor = _anchorOf(fountain);
    expect(_px(frame, anchor + const Offset(0, -4)), _rgb(_orange));
    expect(_px(frame, anchor + const Offset(30 * _scale, -30 * _scale)), _rgb(_orange));
  });

  test(
    'the cut holds one lit shape per lamp, post and fountain and one unlit shape per tree, bush and flower',
    () async {
      final props = await _realProps();
      final shapes = cityDuskCutShapes(layout: _layout(), sprites: null, props: props, newLook: true, look: null);
      // Literals: 18 lamps + 12 posts + 1 fountain + the plaza slab; 18 + 4 trees, 9 bushes, 1 hedge, 21 flowers, 5 tufts, 3 reeds.
      expect(shapes.where((s) => s.lit), hasLength(32));
      expect(shapes.where((s) => !s.lit), hasLength(61));
    },
  );
}
