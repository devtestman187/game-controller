import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_big_trees.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_plants.dart';
import 'package:party_host/src/city/art/city_pond.dart';
import 'package:toy_look/toy_look.dart';

import 'city_look_support.dart';

/// Map redesign 3f-c: the bushes are bigger, carry visible berries, and sit off the big-tree canopies, the roads,
/// the houses and the pond. Every size is measured from the painted pixels of the bushes alone (the life layer's
/// bush paint, at t = 0, on the dense 8-player board, on the design stage where one unit is one px).
///
/// The spec numbers are written out here: a bush is at least 0.35 of a tile wide; a bush shows at least three
/// berry dots of 2 px or more across (a dot of 2 px is about 3 px of ink, so 9 berry pixels per bush).

const _stageSize = ui.Size(cityStageWidth, cityStageHeight);
const _minWidthTiles = 0.35;
const _minBerryPixels = 9;

/// Berry colours from the spec (the same as city_bush_colour_test.dart).
const _berryDay = (0xFF, 0x8F, 0xB8);
const _berryNight = (0xFF, 0xB3, 0xD9);

final ToyLook _look = ToyLook.build(palette: ToyPalette.sunny, tv: true);

/// One bush as measured: its crown (the centre of its painted mound) and its painted box.
typedef _PaintedBush = ({ui.Offset crown, ui.Rect box});

bool _opaque(LookImage img, int x, int y) => img.rgba[(y * img.width + x) * 4 + 3] > 127;

/// The painted box of the mound around [crown]: the opaque run through the crown along its row and its column.
ui.Rect _paintedBox(LookImage img, ui.Offset crown) {
  final cx = crown.dx.round();
  final cy = crown.dy.round();
  var left = cx;
  while (left > 0 && _opaque(img, left - 1, cy)) {
    left--;
  }
  var right = cx;
  while (right < img.width - 1 && _opaque(img, right + 1, cy)) {
    right++;
  }
  var top = cy;
  while (top > 0 && _opaque(img, cx, top - 1)) {
    top--;
  }
  var bottom = cy;
  while (bottom < img.height - 1 && _opaque(img, cx, bottom + 1)) {
    bottom++;
  }
  return ui.Rect.fromLTRB(left.toDouble(), top.toDouble(), right + 1.0, bottom + 1.0);
}

class _Scene {
  _Scene(this.layout, this.bushes, this.image, this.daylight);
  final CityLayout layout;
  final List<_PaintedBush> bushes;
  final LookImage image;
  final bool daylight;
}

Future<_Scene> _paintBushes(WidgetTester tester, {required bool daylight}) async {
  final snapshot = denseLookSnapshot();
  final layout = CityLayout.compute(size: _stageSize, board: snapshot.board, rules: snapshot.rules);
  final shapes = [
    for (final shape in cityPlantFrame(0, layout))
      if (shape.plant.kind == CityPlantKind.bush) shape,
  ];
  final image = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, ui.Offset.zero & _stageSize);
    paintCityPlants(canvas, layout, _look, shapes, daylight: daylight);
    final picture = recorder.endRecording();
    final out = await picture.toImage(_stageSize.width.round(), _stageSize.height.round());
    final data = (await out.toByteData())!;
    return LookImage(Uint8List.fromList(data.buffer.asUint8List()), out.width, out.height);
  });
  final bushes = [for (final shape in shapes) (crown: shape.crown, box: _paintedBox(image!, shape.crown))];
  return _Scene(layout, bushes, image!, daylight);
}

/// The diamond of one cell on [stage], as a path.
ui.Path _diamond(CityStage stage, CityCell cell, {int span = 1}) => ui.Path()
  ..addPolygon([
    stage.project(cell.gx.toDouble(), cell.gy.toDouble()),
    stage.project((cell.gx + span).toDouble(), cell.gy.toDouble()),
    stage.project((cell.gx + span).toDouble(), (cell.gy + span).toDouble()),
    stage.project(cell.gx.toDouble(), (cell.gy + span).toDouble()),
  ], true);

/// True when [box] shares area with [diamond].
bool _meets(ui.Path diamond, ui.Rect box) =>
    !ui.Path.combine(ui.PathOperation.intersect, diamond, ui.Path()..addRect(box)).getBounds().isEmpty;

void main() {
  for (final daylight in [true, false]) {
    final when = daylight ? 'day' : 'night';
    final berry = daylight ? _berryDay : _berryNight;

    testWidgets('bushes ($when): each is at least 0.35 of a tile wide, measured from its painted box', (tester) async {
      final scene = await _paintBushes(tester, daylight: daylight);
      final floor = scene.layout.stage.tileWidth * _minWidthTiles;
      expect(scene.bushes, isNotEmpty);
      for (var i = 0; i < scene.bushes.length; i++) {
        expect(scene.bushes[i].box.width, greaterThanOrEqualTo(floor), reason: 'bush $i ($when) is too narrow');
      }
    });

    testWidgets('bushes ($when): each shows at least three berry dots', (tester) async {
      final scene = await _paintBushes(tester, daylight: daylight);
      for (var i = 0; i < scene.bushes.length; i++) {
        final box = scene.bushes[i].box;
        var n = 0;
        for (var y = box.top.round(); y < box.bottom.round(); y++) {
          for (var x = box.left.round(); x < box.right.round(); x++) {
            final p = (y * scene.image.width + x) * 4;
            if (scene.image.rgba[p + 3] == 255 &&
                (scene.image.rgba[p] - berry.$1).abs() <= 12 &&
                (scene.image.rgba[p + 1] - berry.$2).abs() <= 12 &&
                (scene.image.rgba[p + 2] - berry.$3).abs() <= 12) {
              n++;
            }
          }
        }
        expect(n, greaterThanOrEqualTo(_minBerryPixels), reason: 'bush $i ($when) has $n berry pixels');
      }
    });
  }

  testWidgets('bushes: no bush box overlaps a big-tree canopy box', (tester) async {
    final scene = await _paintBushes(tester, daylight: true);
    final stage = scene.layout.stage;
    for (final cell in cityBigTreeCells()) {
      final canopy = cityBigTreeCanopy(stage, cell);
      for (var i = 0; i < scene.bushes.length; i++) {
        expect(canopy.overlaps(scene.bushes[i].box), isFalse, reason: 'bush $i on the canopy of $cell');
      }
    }
  });

  testWidgets('bushes: no bush box meets a road, a house block or the pond', (tester) async {
    final scene = await _paintBushes(tester, daylight: true);
    final stage = scene.layout.stage;
    final diamonds = <ui.Path>[
      for (final road in cityRoadCells.values)
        for (final cell in road) _diamond(stage, cell),
      for (final block in cityDistrictBlocks.values) _diamond(stage, block, span: 2),
      for (final cell in cityPondCells()) _diamond(stage, cell),
    ];
    for (var i = 0; i < scene.bushes.length; i++) {
      for (final diamond in diamonds) {
        expect(_meets(diamond, scene.bushes[i].box), isFalse, reason: 'bush $i meets a road, house or pond');
      }
    }
  });

  testWidgets('bushes: no two bush boxes overlap', (tester) async {
    final scene = await _paintBushes(tester, daylight: true);
    for (var i = 0; i < scene.bushes.length; i++) {
      for (var j = i + 1; j < scene.bushes.length; j++) {
        expect(scene.bushes[i].box.overlaps(scene.bushes[j].box), isFalse, reason: 'bushes $i and $j overlap');
      }
    }
  });
}
