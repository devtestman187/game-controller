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

/// The 36 sample points of tile (gx, gy) on [stage], in board pixels, spread evenly over the tile's diamond.
List<ui.Offset> _samplesOf(RallyStage stage, int gx, int gy) => [
  for (var i = 0; i < _perSide; i++)
    for (var j = 0; j < _perSide; j++) stage.project(gx + (i + 0.5) / _perSide, gy + (j + 0.5) / _perSide),
];

/// The hot points of each tile (a 14 by 14 grid, index gx * 14 + gy) on a [width] by [height] raster painted on
/// [stage]: 36 points per tile, spread evenly over the tile's diamond.
List<int> hotPerTile(Uint8List rgba, int width, int height, RallyStage stage) {
  const side = RallyRules.boardTiles;
  final hot = List<int>.filled(side * side, 0);
  for (var gx = 0; gx < side; gx++) {
    for (var gy = 0; gy < side; gy++) {
      hot[gx * side + gy] = _samplesOf(stage, gx, gy).where((p) => _hotAt(rgba, width, height, p)).length;
    }
  }
  return hot;
}

/// How the sample points of a raster land: [sampled] points in all, [onRaster] of them on the raster, and [painted]
/// of those on a pixel with some alpha (a board that drew nothing has none).
typedef SampleCoverage = ({int sampled, int onRaster, int painted});

/// The [SampleCoverage] of the same 36-points-per-tile sampling [hotPerTile] reads, on a [width] by [height] raster.
SampleCoverage sampleCoverage(Uint8List rgba, int width, int height, RallyStage stage) {
  const side = RallyRules.boardTiles;
  var sampled = 0, onRaster = 0, painted = 0;
  for (var gx = 0; gx < side; gx++) {
    for (var gy = 0; gy < side; gy++) {
      for (final p in _samplesOf(stage, gx, gy)) {
        sampled++;
        final x = p.dx.floor(), y = p.dy.floor();
        if (x < 0 || y < 0 || x >= width || y >= height) continue;
        onRaster++;
        if (rgba[(y * width + x) * 4 + 3] > 0) painted++;
      }
    }
  }
  return (sampled: sampled, onRaster: onRaster, painted: painted);
}

/// The painted-board floor: more than half of all sample points land on painted pixels, and at least 90 percent of them
/// land on the raster at all. A point off the raster counts as unpainted, so edge tiles that project past the canvas
/// lower the share rather than failing the check outright. The raster bound catches a wrong raster size or a wrong
/// grid. Half is the bar because a board drawn edge to edge paints nearly every diamond (about 98 percent on the night
/// board, which has 6936 of 7056 samples on the raster).
bool paintedFloorHolds(SampleCoverage c) => c.painted * 2 > c.sampled && c.onRaster * 10 >= c.sampled * 9;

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
