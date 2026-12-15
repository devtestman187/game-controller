import 'dart:typed_data' show ByteData;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_character.dart';
import 'package:party_host/src/city/art/city_character_look.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/art/city_pawn_sprites.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:toy_look/toy_look.dart';

import 'city_art_support.dart';

/// The Toy Pawn gate (batch 4D): all 36 colour x accessory pairs on the sprite path, day and night; the absent pawn;
/// the readability floor (head, accessory box, seat badge); the hit radius. Stand-in layers are solid colours placed
/// with the art spec's crops (manifest version 1: shared 384 px canvas, anchor (192,300), head 126 px across).

const _side = 200;
const _foot = Offset(100, 150);
const _headRadius = 30.0;
const _earsRect = Rect.fromLTWH(131, 125, 124, 58);

// The six protocol colours in slot order, and the stand-in body, ear, face and accessory colours (ARGB literals).
const _protocolColours = [0xFF2E9BF0, 0xFFFF8A1F, 0xFFA66CFF, 0xFF14C8A0, 0xFFFF5C8A, 0xFFF2C200];
const _colors = ['blue', 'orange', 'purple', 'teal', 'pink', 'yellow'];
const _accessories = ['ears', 'antenna', 'bow', 'cap', 'tuft', 'crown'];
const _faces = ['smile', 'blink', 'happy', 'oops'];
const _bodyDay = [0xFF2010F0, 0xFF20F010, 0xFFF02010, 0xFF10F0E0, 0xFFF010E0, 0xFFE0F010];
const _earsDay = [0xFF402060, 0xFF406020, 0xFF604020, 0xFF206040, 0xFF602040, 0xFF204060];
const _faceDay = [0xFF111111, 0xFF222222, 0xFF333333, 0xFF444444];
const _accDay = {'antenna': 0xFF9A9A10, 'bow': 0xFF3A7A3A, 'cap': 0xFF778899, 'tuft': 0xFF5A3A8A, 'crown': 0xFFD4AF37};
const _accRect = {
  'antenna': Rect.fromLTWH(182, 96, 20, 40),
  'bow': Rect.fromLTWH(150, 150, 84, 30),
  'cap': Rect.fromLTWH(171, 124, 97, 62),
  'tuft': Rect.fromLTWH(168, 104, 48, 48),
  'crown': Rect.fromLTWH(150, 116, 84, 28),
};
const _lanternNight = 0xFFFFC000;
const _shadowDay = 0xFF665544;

final _look = ToyLook.build(palette: ToyPalette.sunny, tv: false);

Color _nightOf(int c) => Color.fromARGB(255, c & 0xFF, (c >> 16) & 0xFF, (c >> 8) & 0xFF);

/// Where a pixel of the shared canvas lands: the anchor stands on the foot.
Offset _at(double x, double y, {double radius = _headRadius}) {
  final s = radius / 63;
  return Offset(_foot.dx + (x - 192) * s, _foot.dy + (y - 300) * s);
}

Rect _rectOf(String name, int colour) => name == 'ears' ? _earsRect : _accRect[name]!;

Color _accColour(String name, int slot) => Color(name == 'ears' ? _earsDay[slot] : _accDay[name]!);

Future<ui.Image> _solid(Color color, Rect rect) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(Rect.fromLTWH(0, 0, rect.width, rect.height), Paint()..color = color);
  final picture = recorder.endRecording();
  final image = await picture.toImage(rect.width.round(), rect.height.round());
  picture.dispose();
  return image;
}

Future<CityPawnSprites> _sprites() async {
  final day = <String, CityPawnSprite>{};
  final night = <String, CityPawnSprite>{};
  Future<void> put(String key, Rect rect, int dayColour) async {
    day[key] = (image: await _solid(Color(dayColour), rect), rect: rect);
    night[key] = (image: await _solid(_nightOf(dayColour), rect), rect: rect);
  }

  await put('shadow', const Rect.fromLTWH(80, 300, 40, 20), _shadowDay);
  for (var i = 0; i < 6; i++) {
    await put('body_${_colors[i]}', const Rect.fromLTWH(129, 137, 126, 195), _bodyDay[i]);
    await put('acc_ears_${_colors[i]}', _earsRect, _earsDay[i]);
  }
  for (var i = 0; i < 4; i++) {
    await put('face_${_faces[i]}', const Rect.fromLTWH(149, 193, 70, 43), _faceDay[i]);
  }
  for (final name in _accDay.keys) {
    await put('acc_$name', _accRect[name]!, _accDay[name]!);
  }
  const lanternRect = Rect.fromLTWH(80, 222, 37, 60);
  night['lantern'] = (image: await _solid(const Color(_lanternNight), lanternRect), rect: lanternRect);
  return CityPawnSprites(day: day, night: night, colors: _colors, accessories: _accessories, faces: _faces);
}

Future<CityPawnSprites> _loadSprites(WidgetTester tester) async => (await tester.runAsync(_sprites))!;

Future<ByteData> _render(
  WidgetTester tester,
  CityPawnSprites? pawns, {
  int seat = 0,
  Color? color,
  bool absent = false,
  ToyFace face = ToyFace.smile,
  double nightMix = 0,
  double headRadius = _headRadius,
  double? minHeadRadius,
}) async {
  final data = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    paintCityCharacter(
      ui.Canvas(recorder),
      foot: _foot,
      headRadius: headRadius,
      seat: seat,
      look: _look,
      absent: absent,
      color: color,
      face: face,
      pawns: pawns,
      nightMix: nightMix,
      minHeadRadius: minHeadRadius,
    );
    final image = await recorder.endRecording().toImage(_side, _side);
    final bytes = await image.toByteData();
    image.dispose();
    return bytes;
  });
  if (data == null) fail('nothing was drawn');
  return data;
}

Color _px(ByteData bytes, Offset p) {
  final i = (p.dy.floor() * _side + p.dx.floor()) * 4;
  return Color.fromARGB(bytes.getUint8(i + 3), bytes.getUint8(i), bytes.getUint8(i + 1), bytes.getUint8(i + 2));
}

bool _same(Color got, Color want, {int tol = 3}) =>
    (got.a * 255 - want.a * 255).abs() <= tol &&
    (got.r * 255 - want.r * 255).abs() <= tol &&
    (got.g * 255 - want.g * 255).abs() <= tol &&
    (got.b * 255 - want.b * 255).abs() <= tol;

Matcher _near(Color want) => predicate<Color>((got) => _same(got, want), 'is within 3 of $want');

/// The bounding box of the canvas pixels that are [colour], or null when none are.
Rect? _boxOf(ByteData bytes, Color colour) {
  Rect? box;
  for (var y = 0; y < _side; y++) {
    for (var x = 0; x < _side; x++) {
      if (!_same(_px(bytes, Offset(x + 0.5, y + 0.5)), colour)) continue;
      final cell = Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1);
      box = box == null ? cell : box.expandToInclude(cell);
    }
  }
  return box;
}

CityLayout _layout() =>
    CityLayout.compute(size: const ui.Size(960, 540), board: standardBoard(), rules: CityRules.standard);

CityScene _scene() {
  final roadId = boardFor(2).districts[0].id;
  return CityScene(
    roads: const [],
    tokens: [CityTokenScene(playerId: 'p0', seat: 0, roadId: roadId, tilePosition: 5, absent: false)],
    gate: null,
    hasRoadworksCone: false,
    strip: const [],
  );
}

CityOverlayPainter _painter(CityScene scene, {CityPawnSprites? pawns}) => CityOverlayPainter(
  layout: _layout(),
  scene: scene,
  look: _look,
  newLook: true,
  pawns: pawns,
  nightMix: 0,
  showNames: false,
);

void main() {
  final bodyPoint = _at(192, 262);
  final lanternPoint = _at(98, 252);

  group('Toy Pawn gate', () {
    testWidgets('all 36 colour x accessory pairs draw on the sprite path, day and night, the lantern at night only', (
      tester,
    ) async {
      final pawns = await _loadSprites(tester);
      for (var c = 0; c < 6; c++) {
        for (var a = 0; a < 6; a++) {
          final name = _accessories[a];
          final colour = Color(_protocolColours[c]);
          final probe = _at(_rectOf(name, c).center.dx, _rectOf(name, c).center.dy);
          final day = await _render(tester, pawns, seat: a, color: colour);
          expect(_px(day, bodyPoint), _near(Color(_bodyDay[c])), reason: 'body $c, $name, day');
          expect(_px(day, probe), _near(_accColour(name, c)), reason: 'accessory $name on body $c, day');
          expect(_px(day, lanternPoint).a, 0, reason: 'no lantern by day');
          final night = await _render(tester, pawns, seat: a, color: colour, nightMix: 1);
          expect(_px(night, bodyPoint), _near(_nightOf(_bodyDay[c])), reason: 'body $c, $name, night');
          expect(_px(night, probe), _near(_nightOf(_accColour(name, c).toARGB32())), reason: '$name, night');
          expect(_px(night, lanternPoint), _near(const Color(_lanternNight)), reason: 'lantern at night');
        }
      }
    });

    testWidgets('an absent player: oops face and no bob on two clock phases, body 60 percent toward the board', (
      tester,
    ) async {
      final pawns = await _loadSprites(tester);
      for (final t in [0.0, 1.3]) {
        final look = cityCharacterLook(t: t, seat: 2, absent: true);
        expect(look.bob, 0, reason: 'no bob at t=$t');
        expect(look.face, ToyFace.oops);
      }
      final bytes = await _render(tester, pawns, seat: 2, absent: true);
      final body = Color(_bodyDay[2]);
      final board = CityPalette.board;
      double mix(double a, double b) => (a * 0.4 + b * 0.6) * 255;
      final want = Color.fromARGB(
        255,
        mix(body.r, board.r).round(),
        mix(body.g, board.g).round(),
        mix(body.b, board.b).round(),
      );
      expect(_px(bytes, bodyPoint), _near(want));
      expect(_px(bytes, _at(184, 214)), _near(Color(_faceDay[3])), reason: 'oops face');
    });

    testWidgets('at the readability floor the head is 24 dp across and each accessory box is at least 8 dp', (
      tester,
    ) async {
      final pawns = await _loadSprites(tester);
      final floor = await _render(tester, pawns, headRadius: 12, minHeadRadius: 12);
      // The head centre at a 12 dp radius; the body crop spans 24 dp, so probes at 11.9 dp either side still read body.
      final head = _at(192, 200, radius: 12);
      expect(_px(floor, head.translate(-11.9, 0)), _near(Color(_bodyDay[0])), reason: 'head left edge');
      expect(_px(floor, head.translate(11.9, 0)), _near(Color(_bodyDay[0])), reason: 'head right edge');
      for (var a = 0; a < 6; a++) {
        final name = _accessories[a];
        final bytes = await _render(tester, pawns, seat: a, headRadius: 12, minHeadRadius: 12);
        final box = _boxOf(bytes, _accColour(name, a));
        expect(box, isNotNull, reason: '$name drawn at the floor');
        final longer = box!.width > box.height ? box.width : box.height;
        expect(longer, greaterThanOrEqualTo(8), reason: '$name box ${box.width}x${box.height} dp');
      }
    });

    testWidgets('the seat badge is inside the canvas and drawn at the floor and at full size', (tester) async {
      final pawns = await _loadSprites(tester);
      for (final (radius, floor) in [(_headRadius, null), (12.0, 12.0)]) {
        final bytes = await _render(tester, pawns, seat: 4, headRadius: radius, minHeadRadius: floor);
        final rect = cityBadgeRect(
          headCentre: _at(192, 200, radius: radius),
          headRadius: radius,
        );
        expect(rect.left >= 0 && rect.top >= 0 && rect.right <= _side && rect.bottom <= _side, isTrue, reason: '$rect');
        expect(_px(bytes, rect.center).a, greaterThan(0), reason: 'badge centre at head $radius');
      }
    });

    testWidgets('the hit radius is the code head radius with the sprites on', (tester) async {
      final pawns = await _loadSprites(tester);
      final scene = _scene();
      final withSprites = _painter(scene, pawns: pawns).tokenRadius;
      expect(withSprites, _painter(scene).tokenRadius, reason: 'sprites do not change the hit radius');
      expect(withSprites, greaterThan(0));
    });
  });
}
