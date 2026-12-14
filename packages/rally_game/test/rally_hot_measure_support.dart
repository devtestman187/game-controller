import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:rally_game/rally_game.dart';

/// The hot-pixel measure for the Rally board (lighting standard T5, the worst 2x2-tile window, halos included), the
/// way City measures its board: a point is hot when every channel is over 230, and the share of hot points is read
/// over the whole board and over the worst 2 by 2 tile window. The standard's literals: hot share at most 0.02, worst
/// window share at most 0.08.

/// A channel over this value on all three channels makes a point hot.
const hotChannel = 230;

/// The most hot points the whole board may hold, as a share.
const hotShareCap = 0.02;

/// The most hot points any 2 by 2 tile window may hold, as a share.
const hotWindowCap = 0.08;

/// Sample points per tile side: 6 by 6 = 36 points per tile.
const _perSide = 6;

/// The straight RGBA pixels of [paint] drawn on a [size] canvas. The byte read is async: call inside
/// `tester.runAsync`.
Future<Uint8List> rasterBytes(ui.Size size, void Function(ui.Canvas canvas) paint) async {
  final recorder = ui.PictureRecorder();
  paint(ui.Canvas(recorder));
  final picture = recorder.endRecording();
  final image = picture.toImageSync(size.width.toInt(), size.height.toInt());
  picture.dispose();
  final data = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
  image.dispose();
  return data!.buffer.asUint8List();
}

bool _hotAt(Uint8List rgba, int width, int height, ui.Offset p) {
  final x = p.dx.floor(), y = p.dy.floor();
  if (x < 0 || y < 0 || x >= width || y >= height) return false;
  final o = (y * width + x) * 4;
  return rgba[o] > hotChannel && rgba[o + 1] > hotChannel && rgba[o + 2] > hotChannel;
}

/// The hot points of each tile (a 14 by 14 grid, index gx * 14 + gy) on a [width] by [height] raster painted on
/// [stage]: 36 points per tile, spread evenly over the tile's diamond.
List<int> hotPerTile(Uint8List rgba, int width, int height, RallyStage stage) {
  const side = RallyRules.boardTiles;
  final hot = List<int>.filled(side * side, 0);
  for (var gx = 0; gx < side; gx++) {
    for (var gy = 0; gy < side; gy++) {
      var n = 0;
      for (var i = 0; i < _perSide; i++) {
        for (var j = 0; j < _perSide; j++) {
          final p = stage.project(gx + (i + 0.5) / _perSide, gy + (j + 0.5) / _perSide);
          if (_hotAt(rgba, width, height, p)) n++;
        }
      }
      hot[gx * side + gy] = n;
    }
  }
  return hot;
}

/// The share (0 to 1) of board points that are hot.
double hotShare(List<int> perTile) => perTile.fold<int>(0, (a, b) => a + b) / (perTile.length * _perSide * _perSide);

/// The worst share of hot points in any 2 by 2 tile window of the board.
double worstWindowShare(List<int> perTile) {
  const side = RallyRules.boardTiles;
  var worst = 0.0;
  for (var gx = 0; gx < side - 1; gx++) {
    for (var gy = 0; gy < side - 1; gy++) {
      final sum =
          perTile[gx * side + gy] +
          perTile[(gx + 1) * side + gy] +
          perTile[gx * side + gy + 1] +
          perTile[(gx + 1) * side + gy + 1];
      worst = math.max(worst, sum / (4 * _perSide * _perSide));
    }
  }
  return worst;
}
