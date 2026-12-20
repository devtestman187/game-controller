import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_dusk_cutout.dart';
import 'package:party_host/src/city/art/city_house_sprites.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_plants.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_prop_sprites.dart';
import 'package:party_host/src/city/art/city_props.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:toy_look/toy_look.dart';

/// The night cut's layers, counted: each layer the cut paints is as big as the clip it is made in, so the sum of the
/// layer areas shows what the phone has to hold. Screen size and cut pictures are the same as the app's.

const _size = Size(1920, 1080);
const _manifestPath = '../../assets/images/city/props/manifest.json';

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

CityLayout _layout() {
  final snapshot = cityDemoSnapshot();
  return CityLayout.compute(size: _size, board: snapshot.board, rules: snapshot.rules);
}

/// Forwards the calls the cut makes to [_real] and adds up the area of every layer it opens. The area is the clip the
/// layer is made in (the destination clip), not the bounds the caller passes, because that is what the engine allocates.
final class _LayerCounter implements Canvas {
  _LayerCounter(this._real);

  final Canvas _real;
  double layerArea = 0;

  @override
  void saveLayer(Rect? bounds, Paint paint) {
    final clip = _real.getDestinationClipBounds();
    layerArea += clip.width * clip.height;
    _real.saveLayer(bounds, paint);
  }

  @override
  void save() => _real.save();

  @override
  void restore() => _real.restore();

  @override
  void clipRect(Rect rect, {ui.ClipOp clipOp = ui.ClipOp.intersect, bool doAntiAlias = true}) =>
      _real.clipRect(rect, clipOp: clipOp, doAntiAlias: doAntiAlias);

  @override
  void drawRect(Rect rect, Paint paint) => _real.drawRect(rect, paint);

  @override
  void drawImageRect(ui.Image image, Rect src, Rect dst, Paint paint) => _real.drawImageRect(image, src, dst, paint);

  @override
  void drawPath(Path path, Paint paint) => _real.drawPath(path, paint);

  @override
  void drawLine(Offset p1, Offset p2, Paint paint) => _real.drawLine(p1, p2, paint);

  @override
  void drawCircle(Offset c, double radius, Paint paint) => _real.drawCircle(c, radius, paint);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName} is not used by the cut');
}

/// The layer area the night cut opens, in screens: the cut painter alone, on a canvas clipped to the screen.
double _layerScreens({
  required CityHouseSprites? houses,
  required CityPropSprites? props,
  required bool newLook,
  required ToyLook? look,
}) {
  final recorder = ui.PictureRecorder();
  final real = Canvas(recorder);
  real.clipRect(Offset.zero & _size);
  final counter = _LayerCounter(real);
  CityDuskCutoutPainter(
    layout: _layout(),
    sprites: houses,
    props: props,
    newLook: newLook,
    look: look,
    tint: cityDuskTint,
  ).paint(counter, _size);
  recorder.endRecording().dispose();
  return counter.layerArea / (_size.width * _size.height);
}

/// The cut as the old code drew it, written out here: the tint layer, the cut layer, then one layer per static tree at its
/// place in the order (the lit shapes are drawn as they are).
void _referenceCut(Canvas canvas, CityLayout layout, CityHouseSprites houses, ToyLook look) {
  final area = Offset.zero & _size;
  final trees = cityStaticTreeCells();
  canvas.saveLayer(area, Paint());
  canvas.drawRect(area, Paint()..color = cityDuskTint);
  canvas.saveLayer(area, Paint()..blendMode = BlendMode.dstOut);
  var tree = 0;
  for (final shape in cityDuskCutShapes(layout: layout, sprites: houses, props: null, newLook: false, look: look)) {
    if (shape.lit) {
      shape.paint(canvas);
      continue;
    }
    canvas.saveLayer(area, Paint()..blendMode = BlendMode.dstOut);
    paintCityTree(canvas, layout.stage, trees[tree++], look);
    canvas.restore();
  }
  canvas.restore();
  canvas.restore();
}

Future<Uint8List> _render(WidgetTester tester, void Function(Canvas canvas) draw) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.clipRect(Offset.zero & _size);
  draw(canvas);
  final picture = recorder.endRecording();
  final image = await tester.runAsync(() => picture.toImage(_size.width.round(), _size.height.round()));
  final data = await tester.runAsync(() => image!.toByteData());
  image!.dispose();
  picture.dispose();
  return Uint8List.fromList(data!.buffer.asUint8List());
}

void main() {
  testWidgets('the New look night cut, props and houses loaded, opens at most 2.1 screens of layers', (tester) async {
    final houses = await _houses();
    final props = await _props();
    final screens = _layerScreens(houses: houses, props: props, newLook: true, look: _look());
    expect(screens, lessThanOrEqualTo(2.1), reason: 'the tint and the cut are 2; each unlit prop used to add one more');
  });

  testWidgets('the night cut with the houses keeps its pixels: the same as the layer-per-shape reference', (
    tester,
  ) async {
    final houses = await _houses();
    final layout = _layout();
    final look = _look();
    final painted = await _render(
      tester,
      (canvas) => CityDuskCutoutPainter(
        layout: layout,
        sprites: houses,
        look: look,
        tint: cityDuskTint,
      ).paint(canvas, _size),
    );
    final reference = await _render(tester, (canvas) => _referenceCut(canvas, layout, houses, look));
    expect(listEquals(painted, reference), isTrue, reason: 'the cut pixels changed');
  });
}
