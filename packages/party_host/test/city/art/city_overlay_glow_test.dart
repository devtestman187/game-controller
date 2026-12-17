import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart' show cityRoadCells, cityRoadIds;
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:toy_look/toy_look.dart';

/// The overlay draws the glow field live: once, above the baked built layer and below the studs, in both looks.

const _size = Size(960, 540);
const _texels = 4;
const _grid = 13;
const _green = (r: 0, g: 255, b: 0);
const _blue = (r: 0, g: 0, b: 255);

typedef _Rgb = ({int r, int g, int b});

final _snapshot = cityDemoSnapshot(builtPerRoad: {0: 2}, lobbyPlayerIds: ['p0']);
final _layout = CityLayout.compute(size: _size, board: _snapshot.board, rules: _snapshot.rules);
final _scene = CityScene.from(_snapshot);
final _look = ToyLook.build(palette: ToyPalette.sunny, tv: true);

/// The ground plane's transform for the field, as a worked-out literal: grid units to screen px, then one texel.
Matrix4 _glowMatrix() {
  final stage = _layout.stage;
  final o = stage.project(0, 0);
  final ex = stage.project(1, 0) - o;
  final ey = stage.project(0, 1) - o;
  return Matrix4(
    ex.dx / _texels,
    ex.dy / _texels,
    0,
    0,
    ey.dx / _texels,
    ey.dy / _texels,
    0,
    0,
    0,
    0,
    1,
    0,
    o.dx,
    o.dy,
    0,
    1,
  );
}

Future<ui.Image> _solid(int argb, int width, int height) async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawRect(Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()), Paint()..color = Color(argb));
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  picture.dispose();
  return image;
}

CityOverlayPainter _painter({
  required bool newLook,
  ui.Image? glow,
  ui.Image? baked,
  ui.Image? fadeFrom,
  double fade = 1,
}) => CityOverlayPainter(
  layout: _layout,
  scene: _scene,
  look: _look,
  newLook: newLook,
  showNames: false,
  builtImage: baked,
  fadeFrom: fadeFrom,
  fade: fade,
  glow: glow,
  glowMatrix: glow == null ? null : _glowMatrix(),
);

Future<Uint8List> _render(WidgetTester tester, CityOverlayPainter painter) async {
  final bytes = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    painter.paint(ui.Canvas(recorder), _size);
    final picture = recorder.endRecording();
    final image = await picture.toImage(_size.width.toInt(), _size.height.toInt());
    final data = await image.toByteData();
    image.dispose();
    picture.dispose();
    return data!.buffer.asUint8List();
  });
  return bytes!;
}

_Rgb _at(Uint8List rgba, Offset p) {
  final o = (p.dy.round() * _size.width.toInt() + p.dx.round()) * 4;
  return (r: rgba[o], g: rgba[o + 1], b: rgba[o + 2]);
}

/// The centre of a tile nobody built and nobody stands on: the lamp pool's ground in the check.
Offset get _poolCentre => _layout.stage.centreOf(cityRoadCells[cityRoadIds[3]]![1]);

/// The centre of the first built tile of the seated road, where its stud is.
Offset get _studCentre => _layout.stage.centreOf(cityRoadCells[cityRoadIds[0]]![0]);

class _DrawCanvas implements Canvas {
  final images = <({ui.Image image, ui.Paint paint})>[];

  @override
  Float64List getTransform() => Matrix4.identity().storage;

  @override
  void drawImage(ui.Image image, Offset offset, ui.Paint paint) => images.add((image: image, paint: paint));

  @override
  void drawImageRect(ui.Image image, Rect src, Rect dst, ui.Paint paint) => images.add((image: image, paint: paint));

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  for (final newLook in [false, true]) {
    final name = newLook ? 'new look' : 'plain look';

    testWidgets(
      newLook
          ? '$name: a glow image passed in draws nothing; the frame equals the scene with no glow'
          : '$name: the glow is above the baked image and below the studs',
      (tester) async {
        final glow = (await tester.runAsync(() => _solid(0xFF00FF00, _grid * _texels, _grid * _texels)))!;
        final baked = (await tester.runAsync(() => _solid(0xFF0000FF, _size.width.toInt(), _size.height.toInt())))!;
        addTearDown(glow.dispose);
        addTearDown(baked.dispose);

        final without = await _render(tester, _painter(newLook: newLook, baked: baked));
        expect(_at(without, _poolCentre), isNot(_green), reason: 'no glow image, no green');

        final lit = await _render(tester, _painter(newLook: newLook, baked: baked, glow: glow));
        if (newLook) {
          expect(_at(lit, _poolCentre), _at(without, _poolCentre), reason: 'the new look keeps m17.17\'s unlit ground');
          expect(lit, without, reason: 'the whole frame is the same: no glow in the new look');
          return;
        }
        expect(
          _at(lit, _poolCentre),
          _green,
          reason: 'the glow covers the ground (and the baked layer when it is drawn)',
        );
        final stud = _at(lit, _studCentre);
        expect(stud, isNot(_green), reason: 'the stud is drawn over the glow');
        expect(stud, isNot(_blue));
      },
    );
  }

  testWidgets('a new glow image repaints the overlay; the same one does not', (tester) async {
    final a = (await tester.runAsync(() => _solid(0xFF00FF00, _grid * _texels, _grid * _texels)))!;
    final b = (await tester.runAsync(() => _solid(0xFFFF0000, _grid * _texels, _grid * _texels)))!;
    addTearDown(a.dispose);
    addTearDown(b.dispose);
    final old = _painter(newLook: false, glow: a);
    expect(_painter(newLook: false, glow: a).shouldRepaint(old), isFalse);
    expect(_painter(newLook: false, glow: b).shouldRepaint(old), isTrue);
    expect(_painter(newLook: false).shouldRepaint(old), isTrue, reason: 'the glow going away repaints too');
  });

  testWidgets('during a bake crossfade the glow is drawn once, at full strength', (tester) async {
    final glow = (await tester.runAsync(() => _solid(0xFF00FF00, _grid * _texels, _grid * _texels)))!;
    final from = (await tester.runAsync(() => _solid(0xFF0000FF, _size.width.toInt(), _size.height.toInt())))!;
    final to = (await tester.runAsync(() => _solid(0xFFFF00FF, _size.width.toInt(), _size.height.toInt())))!;
    addTearDown(glow.dispose);
    addTearDown(from.dispose);
    addTearDown(to.dispose);
    for (final fade in [0.0, 0.25, 0.5, 0.75, 0.99]) {
      final canvas = _DrawCanvas();
      _painter(newLook: false, glow: glow, baked: to, fadeFrom: from, fade: fade).paint(canvas, _size);
      final glowDraws = canvas.images.where((draw) => identical(draw.image, glow)).toList();
      expect(glowDraws, hasLength(1), reason: 'fade $fade');
      expect(glowDraws.single.paint.color.a, 1.0, reason: 'fade $fade');
      final order = [for (final draw in canvas.images) draw.image];
      expect(order.indexOf(glow), greaterThan(order.indexOf(to)), reason: 'above both baked images');
      expect(order.indexOf(glow), greaterThan(order.indexOf(from)));
    }
  });
}
