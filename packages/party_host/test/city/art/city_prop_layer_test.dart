import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_house_sprites.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_lamps.dart';
import 'package:party_host/src/city/art/city_life_painter.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_prop_layer.dart';
import 'package:party_host/src/city/art/city_prop_sprites.dart';
import 'package:party_host/src/city/art/city_props.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:toy_look/toy_look.dart';

/// Slice 2C: the lamps and posts drawn in the still layer with the New look, depth-sorted with the houses.

const _size = Size(1920, 1080);

/// Screen px per image px: the 1920x1080 stage has one tile 129.5 px wide, the images are 384 px per tile.
const _scale = 129.5 / 384;
const _propSide = 200;
const _houseSide = 128;
const _manifestPath = '../../assets/images/city/props/manifest.json';

const _red = Color(0xFFFF0000);
const _blue = Color(0xFF0000FF);
const _green = Color(0xFF00FF00);
const _white = Color(0xFFFFFFFF);

Future<ui.Image> _solid(Color colour, int side) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(Rect.fromLTWH(0, 0, side.toDouble(), side.toDouble()), Paint()..color = colour);
  final picture = recorder.endRecording();
  final image = await picture.toImage(side, side);
  picture.dispose();
  return image;
}

/// The real manifest, with every day image solid red and every night image solid blue.
Future<CityPropSprites> _props() async {
  final day = await _solid(_red, _propSide);
  final night = await _solid(_blue, _propSide);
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

/// Houses: the day set solid green, the night set solid white.
Future<CityHouseSprites> _houses() async {
  final day = await _solid(_green, _houseSide);
  final night = await _solid(_white, _houseSide);
  return CityHouseSprites.fromManifest(_houseManifest(), (file) async => file.startsWith('day/') ? day : night);
}

CityLayout _layout() {
  final snapshot = cityDemoSnapshot();
  return CityLayout.compute(size: _size, board: snapshot.board, rules: snapshot.rules);
}

CityPainter _painter({
  required bool daylight,
  CityPropSprites? props,
  CityHouseSprites? houses,
  double? nightMix,
  bool newLook = true,
}) {
  final snapshot = cityDemoSnapshot();
  final cache = CityStaticCache();
  addTearDown(cache.dispose);
  return CityPainter(
    layout: _layout(),
    board: snapshot.board,
    look: ToyLook.build(palette: ToyPalette.sunny, tv: false),
    cache: cache,
    daylight: daylight,
    houseSprites: houses,
    propSprites: props,
    nightMix: nightMix,
    newLook: newLook,
  );
}

Future<({Uint8List rgba, int width})> _render(void Function(Canvas canvas) paint) async {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder));
  final picture = recorder.endRecording();
  final image = await picture.toImage(_size.width.round(), _size.height.round());
  picture.dispose();
  final data = (await image.toByteData())!;
  return (rgba: data.buffer.asUint8List(), width: image.width);
}

({int r, int g, int b, int a}) _at(({Uint8List rgba, int width}) img, Offset p) {
  final i = (p.dy.round() * img.width + p.dx.round()) * 4;
  return (r: img.rgba[i], g: img.rgba[i + 1], b: img.rgba[i + 2], a: img.rgba[i + 3]);
}

bool _isColour(({int r, int g, int b, int a}) c, Color colour) =>
    c.r == (colour.r * 255).round() && c.g == (colour.g * 255).round() && c.b == (colour.b * 255).round();

CityPropPlacement _placement(CityPropSprites sprites, String key) =>
    sprites.placements.singleWhere((placement) => placement.key == key);

/// The on-screen rect of the day image of [key], worked out from the manifest's anchor and the literal scale.
Rect _dayRect(CityPropSprites sprites, String key) {
  final placement = _placement(sprites, key);
  final anchor = sprites.spriteFor(placement.sprite, daylight: true)!.anchor;
  final point = CityStage.fit(_size).project(placement.gx, placement.gy, placement.z);
  return Rect.fromLTWH(
    point.dx - anchor.dx * _scale,
    point.dy - anchor.dy * _scale,
    _propSide * _scale,
    _propSide * _scale,
  );
}

void main() {
  test('92 upright placements are drawn, each once, among the 16 houses: 18 lamps and 12 posts among them', () async {
    final props = await _props();
    final items = cityStillItems(
      CityStage.fit(_size),
      ToyLook.build(palette: ToyPalette.sunny, tv: false),
      props,
      daylight: true,
      nightMix: 0,
    );
    final ids = items.map((item) => item.id).toList();
    expect(ids.toSet(), hasLength(ids.length), reason: 'no item twice');
    expect(ids.where((id) => id.startsWith('lamp_')), hasLength(18));
    expect(ids.where((id) => id.startsWith('post_')), hasLength(12));
    expect(ids.where((id) => id.startsWith('house:')), hasLength(16));
    // Batch 3B adds the 62 other upright props (92 in all): 16 houses + 92 = 108.
    expect(ids, hasLength(108));
    expect(cityStillProps(props), hasLength(92));
    expect(cityStillProps(props).where((p) => p.sprite == 'lamp' || p.sprite == 'post'), hasLength(30));
  });

  test(
    'a lamp anchor lands on its projected (gx, gy): the image edges sit where the manifest anchor puts them',
    () async {
      final props = await _props();
      final rect = _dayRect(props, 'lamp_0');
      final image = await _render(_painter(daylight: true, props: props).paintStatic);
      expect(_isColour(_at(image, rect.center), _red), isTrue, reason: 'the middle of the image');
      expect(_isColour(_at(image, rect.topLeft + const Offset(3, 3)), _red), isTrue, reason: 'just inside the corner');
      expect(
        _isColour(_at(image, rect.bottomRight - const Offset(3, 3)), _red),
        isTrue,
        reason: 'just inside the far corner',
      );
      expect(
        _isColour(_at(image, rect.topLeft - const Offset(3, 3)), _red),
        isFalse,
        reason: 'just outside the corner',
      );
      expect(
        _isColour(_at(image, rect.bottomRight + const Offset(3, 3)), _red),
        isFalse,
        reason: 'just outside the far corner',
      );
    },
  );

  test('a post stands at its height: its anchor is on the point raised 0.1 tile, above the Plaza slab', () async {
    final props = await _props();
    final rect = _dayRect(props, 'post_0');
    final image = await _render(_painter(daylight: true, props: props).paintStatic);
    expect(_isColour(_at(image, rect.center), _red), isTrue, reason: 'drawn after the Plaza');
    expect(_isColour(_at(image, rect.topLeft - const Offset(3, 3)), _red), isFalse);
    final flat = CityStage.fit(_size).project(5.17, 5.17);
    final raised = CityStage.fit(_size).project(5.17, 5.17, 0.1);
    expect(flat.dy - raised.dy, closeTo(0.1 * 129.5, 0.01), reason: 'the 0.1 lift is a tenth of a tile width');
  });

  test('the day set by day, the night set at night, from the daylight flag', () async {
    final props = await _props();
    final centre = _dayRect(props, 'lamp_0').center;
    final day = await _render(_painter(daylight: true, props: props).paintStatic);
    final night = await _render(_painter(daylight: false, props: props).paintStatic);
    expect(_isColour(_at(day, centre), _red), isTrue);
    expect(_isColour(_at(night, centre), _blue), isTrue);
  });

  test('a house behind a lamp is drawn before it, a house in front of a lamp after it', () async {
    final props = await _props();
    final houses = await _houses();
    final stage = CityStage.fit(_size);
    final houseRects = <String, ({Rect rect, double depth})>{
      for (final corner in cityDistrictBlocks.keys)
        for (var i = 0; i < cityHousesPerDistrict; i++)
          '$corner:$i': (
            rect: cityDistrictHouseSprite(stage, corner, i, houses, daylight: true)!.dst,
            depth: cityDistrictHouseDepth(corner, i),
          ),
    };
    final lampRects = {
      for (final placement in cityStillProps(props))
        if (placement.sprite == 'lamp') placement.key: _dayRect(props, placement.key),
    };
    final allRects = [...houseRects.values.map((h) => h.rect), ...lampRects.values];
    // The middle of an overlap that no third image touches.
    Offset? clearOverlap(Rect a, Rect b) {
      final overlap = a.intersect(b);
      if (overlap.width <= 4 || overlap.height <= 4) return null;
      final point = overlap.center;
      return allRects.where((r) => r.contains(point)).length == 2 ? point : null;
    }

    final image = await _render(_painter(daylight: true, props: props, houses: houses).paintStatic);
    final behind = <Offset>[];
    final inFront = <Offset>[];
    for (final lamp in lampRects.entries) {
      final lampDepth = cityPropDepth(_placement(props, lamp.key));
      for (final house in houseRects.values) {
        final point = clearOverlap(lamp.value, house.rect);
        if (point == null) continue;
        (house.depth < lampDepth ? behind : inFront).add(point);
      }
    }
    expect(behind, isNotEmpty, reason: 'the map has a lamp standing in front of a house it overlaps');
    for (final point in behind) {
      expect(_isColour(_at(image, point), _red), isTrue, reason: 'the lamp covers the house behind it at $point');
    }
    for (final point in inFront) {
      expect(_isColour(_at(image, point), _green), isTrue, reason: 'the house covers the lamp behind it at $point');
    }
  });

  test(
    'the draw order is back to front by gx + gy for every house and prop, and posts and the front come after the Plaza',
    () async {
      final props = await _props();
      final ordered = cityStillOrder(
        cityStillItems(
          CityStage.fit(_size),
          ToyLook.build(palette: ToyPalette.sunny, tv: false),
          props,
          daylight: true,
          nightMix: 0,
        ),
      );
      final before = ordered.where((item) => !item.afterPlaza).toList();
      final after = ordered.where((item) => item.afterPlaza).toList();
      for (final pass in [before, after]) {
        for (var i = 1; i < pass.length; i++) {
          expect(
            pass[i].depth,
            greaterThanOrEqualTo(pass[i - 1].depth),
            reason: '${pass[i - 1].id} then ${pass[i].id}',
          );
        }
      }
      int index(String id) => ordered.indexWhere((item) => item.id == id);
      // Depths worked out by hand: cog-hill's front house stands at 1 + 1 + 1 = 3.0 and lamp_15 at 0.8 + 2.5 = 3.3; lamp_0
      // is at 8.8 + 2.5 = 11.3 and candy-harbour's back house at 11 + 0 + 1 = 12.0.
      expect(index('house:cog-hill:3'), lessThan(index('lamp_15')), reason: 'a house behind a lamp is first');
      expect(
        index('lamp_0'),
        lessThan(index('house:candy-harbour:0')),
        reason: 'a house in front of a lamp is after it',
      );
      expect(before.where((item) => item.id.startsWith('post_')), isEmpty, reason: 'posts stand on the slab');
      expect(after.where((item) => item.id.startsWith('lamp_')).every((item) => item.depth > 13), isTrue);
    },
  );

  test('the crossfade: the midpoint mixes both sets, the ends are each set whole', () async {
    final props = await _props();
    final centre = _dayRect(props, 'lamp_0').center;
    Future<({int r, int g, int b, int a})> at(double mix) async =>
        _at(await _render(_painter(daylight: true, props: props, nightMix: mix).paintStatic), centre);
    final start = await at(0);
    final middle = await at(0.5);
    final end = await at(1);
    expect(_isColour(start, _red), isTrue);
    expect(_isColour(end, _blue), isTrue);
    expect(middle.r, closeTo(128, 2));
    expect(middle.b, closeTo(128, 2));
    expect(middle.g, 0);
    final quarter = await at(0.25);
    expect(quarter.r, closeTo(191, 2));
    expect(quarter.b, closeTo(64, 2));
  });

  test('the static cache key and the repaint follow the props and the mix', () async {
    final props = await _props();
    final other = await _props();
    expect(_painter(daylight: true, props: props).shouldRepaint(_painter(daylight: true)), isTrue);
    expect(_painter(daylight: true, props: props).shouldRepaint(_painter(daylight: true, props: other)), isTrue);
    expect(
      _painter(daylight: true, props: props, nightMix: 0.5).shouldRepaint(_painter(daylight: true, props: props)),
      isTrue,
    );
  });

  test('New look off: the props are not drawn even when given', () async {
    final props = await _props();
    final centre = _dayRect(props, 'lamp_0').center;
    final image = await _render(_painter(daylight: true, props: props, newLook: false).paintStatic);
    expect(_isColour(_at(image, centre), _red), isFalse);
  });

  group("today's lamps in the life layer", () {
    final built = {for (final id in cityRoadIds) id: 5};

    CityLifePainter life({required bool propsLoaded}) =>
        CityLifePainter(layout: _layout(), built: built, propsLoaded: propsLoaded);

    test('drawn while the props are not loaded, gone while they are', () async {
      final frame = cityLampFrame(0, _layout(), built, const {});
      final lit = frame.where((lamp) => lamp.lit && lamp.glowRadius > 0).toList();
      expect(lit, isNotEmpty);
      final without = await _render((canvas) => life(propsLoaded: false).paint(canvas, _size));
      final with_ = await _render((canvas) => life(propsLoaded: true).paint(canvas, _size));
      var drawnWithout = 0;
      var drawnWith = 0;
      for (final lamp in lit) {
        if (_at(without, lamp.head).a > 0) drawnWithout++;
        if (_at(with_, lamp.head).a > 0) drawnWith++;
      }
      expect(drawnWithout, greaterThan(0), reason: 'the painted lamps show without props');
      expect(drawnWith, 0, reason: 'no painted lamp head or glow with props loaded');
    });

    test('a change of the flag repaints', () {
      expect(life(propsLoaded: true).shouldRepaint(life(propsLoaded: false)), isTrue);
    });
  });
}
