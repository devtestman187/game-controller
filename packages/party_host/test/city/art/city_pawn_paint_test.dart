import 'dart:typed_data' show ByteData;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_character.dart';
import 'package:party_host/src/city/art/city_pawn_sprites.dart';
import 'package:toy_look/toy_look.dart';

/// The Toy Pawn sprite path of paintCityCharacter (batch 4B). The layers are solid-colored stand-ins placed with the
/// art spec's crops (manifest version 1: shared 384 px canvas, anchor (192,300), head 126 px across).

const _side = 200;
const _foot = Offset(100, 150);
const _headRadius = 30.0;
const _scale = _headRadius / 63;

/// Where a pixel of the shared canvas lands: the anchor stands on the foot.
Offset _at(double x, double y, {double radius = _headRadius, double bob = 0}) {
  final s = radius / 63;
  return Offset(_foot.dx + (x - 192) * s, _foot.dy + (y - 300) * s + bob);
}

final _look = ToyLook.build(palette: ToyPalette.sunny, tv: false);

const _bodyDay = [0xFF2010F0, 0xFF20F010, 0xFFF02010, 0xFF10F0E0, 0xFFF010E0, 0xFFE0F010];
const _earsDay = [0xFF402060, 0xFF406020, 0xFF604020, 0xFF206040, 0xFF602040, 0xFF204060];
const _colors = ['blue', 'orange', 'purple', 'teal', 'pink', 'yellow'];
const _accessories = ['ears', 'antenna', 'bow', 'cap', 'tuft', 'crown'];
const _faces = ['smile', 'blink', 'happy', 'oops'];
const _faceDay = {'smile': 0xFF111111, 'blink': 0xFF222222, 'happy': 0xFF333333, 'oops': 0xFF444444};
const _faceNight = {'smile': 0xFF515151, 'blink': 0xFF525252, 'happy': 0xFF535353, 'oops': 0xFF545454};
const _capDay = 0xFF778899;
const _lanternNight = 0xFFFFC000;
const _shadowDay = 0xFF665544;

Color _night(int c) => Color.fromARGB(255, c & 0xFF, (c >> 16) & 0xFF, (c >> 8) & 0xFF);

Future<ui.Image> _solid(Color color, Rect rect) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(Rect.fromLTWH(0, 0, rect.width, rect.height), Paint()..color = color);
  final picture = recorder.endRecording();
  final image = await picture.toImage(rect.width.round(), rect.height.round());
  picture.dispose();
  return image;
}

Future<CityPawnSprites> _sprites({bool withBodies = true}) async {
  final day = <String, CityPawnSprite>{};
  final night = <String, CityPawnSprite>{};
  Future<void> put(String key, Rect rect, Color dayColor, {Color? nightColor, bool onlyNight = false}) async {
    if (!onlyNight) day[key] = (image: await _solid(dayColor, rect), rect: rect);
    night[key] = (image: await _solid(nightColor ?? _night(dayColor.toARGB32()), rect), rect: rect);
  }

  await put('shadow', const Rect.fromLTWH(80, 300, 40, 20), const Color(_shadowDay));
  if (withBodies) {
    for (var i = 0; i < 6; i++) {
      await put('body_${_colors[i]}', const Rect.fromLTWH(129, 137, 126, 195), Color(_bodyDay[i]));
      await put('acc_ears_${_colors[i]}', const Rect.fromLTWH(131, 125, 124, 58), Color(_earsDay[i]));
    }
  }
  for (final face in _faces) {
    await put(
      'face_$face',
      const Rect.fromLTWH(149, 193, 70, 43),
      Color(_faceDay[face]!),
      nightColor: Color(_faceNight[face]!),
    );
  }
  await put('acc_cap', const Rect.fromLTWH(171, 124, 97, 62), const Color(_capDay));
  await put(
    'lantern',
    const Rect.fromLTWH(80, 222, 37, 60),
    const Color(_lanternNight),
    nightColor: const Color(_lanternNight),
    onlyNight: true,
  );
  return CityPawnSprites(day: day, night: night, colors: _colors, accessories: _accessories, faces: _faces);
}

Future<ByteData> _render(
  WidgetTester tester, {
  int seat = 0,
  bool absent = false,
  Color? color,
  ToyFace face = ToyFace.smile,
  double bob = 0,
  double nightMix = 0,
  double headRadius = _headRadius,
  double? minHeadRadius,
  bool withPawns = true,
  bool withBodies = true,
}) async {
  final data = await tester.runAsync(() async {
    final pawns = withPawns ? await _sprites(withBodies: withBodies) : null;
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
      bob: bob,
      pawns: pawns,
      nightMix: nightMix,
      minHeadRadius: minHeadRadius,
    );
    final image = await recorder.endRecording().toImage(_side, _side);
    final bytes = await image.toByteData();
    image.dispose();
    pawns?.dispose();
    return bytes;
  });
  if (data == null) fail('nothing was drawn');
  return data;
}

Color _px(ByteData bytes, Offset p) {
  final i = (p.dy.floor() * _side + p.dx.floor()) * 4;
  return Color.fromARGB(bytes.getUint8(i + 3), bytes.getUint8(i), bytes.getUint8(i + 1), bytes.getUint8(i + 2));
}

Matcher _near(Color want, {int tol = 3}) => predicate<Color>((got) {
  return (got.a * 255 - want.a * 255).abs() <= tol &&
      (got.r * 255 - want.r * 255).abs() <= tol &&
      (got.g * 255 - want.g * 255).abs() <= tol &&
      (got.b * 255 - want.b * 255).abs() <= tol;
}, 'is within $tol of $want');

void main() {
  final bodyPoint = _at(192, 262);

  group('sprite path', () {
    testWidgets('draws the body of the seat color slot, at the anchor, scaled so the head is the code head', (
      tester,
    ) async {
      final bytes = await _render(tester, seat: 2);
      expect(_px(bytes, bodyPoint), _near(Color(_bodyDay[2])));
      // Body left edge: x = 129 on the canvas.
      final left = _at(129, 262).dx;
      expect(_px(bytes, Offset(left + 2, bodyPoint.dy)), _near(Color(_bodyDay[2])));
      expect(_px(bytes, Offset(left - 3, bodyPoint.dy)).a, 0, reason: 'nothing left of the body');
      expect(_scale, closeTo(0.47619, 1e-5));
    });

    testWidgets('a chosen color picks that color slot, not the seat slot', (tester) async {
      final bytes = await _render(tester, color: const Color(0xFFFF8A1F));
      expect(_px(bytes, bodyPoint), _near(Color(_bodyDay[1])), reason: 'orange is slot 1');
    });

    testWidgets('the face follows the face asked: blink, happy, oops; effort and call show the smile', (tester) async {
      final spot = _at(184, 214);
      for (final (face, name) in [
        (ToyFace.smile, 'smile'),
        (ToyFace.blink, 'blink'),
        (ToyFace.happy, 'happy'),
        (ToyFace.oops, 'oops'),
        (ToyFace.effort, 'smile'),
        (ToyFace.call, 'smile'),
      ]) {
        final bytes = await _render(tester, face: face);
        expect(_px(bytes, spot), _near(Color(_faceDay[name]!)), reason: '$face');
      }
    });

    testWidgets('ears wear the body color sprite, another accessory is its own sprite', (tester) async {
      final ears = await _render(tester);
      expect(_px(ears, _at(140, 130)), _near(Color(_earsDay[0])), reason: 'blue ears above the body');
      final cap = await _render(tester, seat: 3);
      expect(_px(cap, _at(220, 160)), _near(const Color(_capDay)));
    });

    testWidgets('night draws the night set and the lantern; day has no lantern', (tester) async {
      final night = await _render(tester, nightMix: 1);
      expect(_px(night, bodyPoint), _near(_night(_bodyDay[0])));
      expect(_px(night, _at(98, 252)), _near(const Color(_lanternNight)));
      final day = await _render(tester);
      expect(_px(day, _at(98, 252)).a, 0);
    });

    testWidgets('in the dusk ease the night lies over the whole day at that opacity', (tester) async {
      final bytes = await _render(tester, nightMix: 0.5);
      final day = Color(_bodyDay[0]);
      final night = _night(_bodyDay[0]);
      final want = Color.fromARGB(
        255,
        ((day.r + night.r) * 127.5).round(),
        ((day.g + night.g) * 127.5).round(),
        ((day.b + night.b) * 127.5).round(),
      );
      expect(_px(bytes, bodyPoint), _near(want, tol: 4));
    });

    testWidgets('an absent player: oops face, body 60 percent toward the board, shadow kept', (tester) async {
      final bytes = await _render(tester, absent: true);
      final body = Color(_bodyDay[0]);
      final board = CityPalette.board;
      double mix(double a, double b) => (a * 0.4 + b * 0.6) * 255;
      final want = Color.fromARGB(
        255,
        mix(body.r, board.r).round(),
        mix(body.g, board.g).round(),
        mix(body.b, board.b).round(),
      );
      expect(_px(bytes, bodyPoint), _near(want, tol: 4));
      expect(_px(bytes, _at(184, 214)), _near(Color(_faceDay['oops']!)));
    });

    testWidgets('an absent player at night: the lantern is 60 percent toward the board, as the body is', (
      tester,
    ) async {
      final bytes = await _render(tester, absent: true, nightMix: 1);
      const lantern = Color(_lanternNight);
      final board = CityPalette.board;
      double mix(double a, double b) => (a * 0.4 + b * 0.6) * 255;
      final want = Color.fromARGB(
        255,
        mix(lantern.r, board.r).round(),
        mix(lantern.g, board.g).round(),
        mix(lantern.b, board.b).round(),
      );
      expect(_px(bytes, _at(98, 252)), _near(want, tol: 4));
      // A present player keeps the lantern's own color.
      final present = await _render(tester, nightMix: 1);
      expect(_px(present, _at(98, 252)), _near(lantern));
    });

    testWidgets('the bob moves the body and the face down; the shadow stays on the ground', (tester) async {
      const bob = 4.0;
      // Seat 1 wears the antenna, which these stand-in layers leave out, so the body's top edge is bare.
      final still = await _render(tester, seat: 1);
      final bobbed = await _render(tester, seat: 1, bob: bob);
      final top = _at(192, 137).dy;
      final probe = Offset(_at(192, 0).dx, top + 1.5);
      expect(_px(still, probe), _near(Color(_bodyDay[1])), reason: 'body top without a bob');
      expect(_px(bobbed, probe).a, 0, reason: 'body top has moved down');
      // The stand-in shadow crop (80,300,40,20) lies left of the body; 4 canvas px under its top edge, a bobbing shadow
      // (top 4 units lower) would be gone.
      final shadow = _at(100, 304);
      expect(_px(still, shadow), _near(const Color(_shadowDay)));
      expect(_px(bobbed, shadow), _near(const Color(_shadowDay)));
    });

    testWidgets('at the head floor the accessory is drawn about 1.3 times its size; larger heads draw it as is', (
      tester,
    ) async {
      // Cap (seat 3), crop x 171..268, y 124..186: about 1.3 around its center at a 12-unit head with a 12-unit floor.
      final floor = await _render(tester, seat: 3, headRadius: 12, minHeadRadius: 12);
      expect(
        _px(floor, _at(219.5, 155, radius: 12).translate(-10, 0)),
        _near(const Color(_capDay)),
        reason: 'grown left',
      );
      expect(
        _px(floor, _at(219.5, 155, radius: 12).translate(10.5, 0)),
        _near(const Color(_capDay)),
        reason: 'grown right',
      );
      final plain = await _render(tester, seat: 3, minHeadRadius: 12);
      expect(_px(plain, _at(171, 155).translate(-4, 0)), _near(Color(_bodyDay[3])), reason: 'cap starts at 171');
    });

    testWidgets('the seat badge is drawn on the sprite head, unclipped', (tester) async {
      final bytes = await _render(tester);
      // Head center: body top (137) plus 63 px = 200; the badge sits 0.8 head radii right and down of it.
      final head = _at(192, 200);
      final badge = head + const Offset(_headRadius, _headRadius) * 0.8;
      expect(_px(bytes, badge.translate(9, 0)).a, greaterThan(0));
      expect(_px(bytes, badge.translate(0, 9)).a, greaterThan(0));
    });

    testWidgets('without the body layer the code character is drawn', (tester) async {
      final bytes = await _render(tester, seat: 1, withBodies: false);
      // The code head's center is the foot raised 0.9 head radii; seat 1 is the orange 0xFF8A1F, not the stand-in's.
      final head = _px(bytes, const Offset(100, 123));
      expect(head.a, 1);
      expect(head.r, greaterThan(0.9));
    });

    testWidgets('no pawns: the code character is drawn as before', (tester) async {
      final bytes = await _render(tester, withPawns: false);
      expect(_px(bytes, const Offset(100, 123)).a, 1);
      expect(_px(bytes, _at(129, 262).translate(-3, 0)).a, 0);
    });
  });
}
