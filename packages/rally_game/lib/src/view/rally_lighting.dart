/// The Wind-Up Rally lighting: soft gold pools of light on the ground under the lamps, soft shadows
/// under the trees and the thickness edge of the board. Written after City Rush's glow field and
/// slab edge; this package keeps its own copy and imports nothing from the host app.
///
/// Counted budget, apart from the scenery's (70 normal, 30 low): the pools are 1 image draw a
/// frame, the board edge 2 paths, the tree shadows 1 path. The pools are the rally's first cache:
/// one image, built once for each board size, static (no flicker), drawn once a frame.
library;

import 'dart:ui' show Canvas, Color, Gradient, Image, Offset, Paint, Path, PictureRecorder, Rect;

import 'package:toy_look/toy_look.dart';

import '../sim/rally_rules.dart';
import 'rally_detail.dart';
import 'rally_scenery.dart';
import 'rally_stage.dart';

/// How wide a lamp's ground pool is, in tiles, and the opacity of its centre. The pool lies on the
/// ground, so it is half as tall as wide, like a tile's diamond.
const rallyPoolTiles = 2.0;
const _poolAlpha = 0.55;

/// The board edge: how thick the slab is in tiles, and how much darker its two faces are than the grass.
const rallyBoardEdgeDepth = 0.45;
const _edgeLeftDarken = 0.6;
const _edgeRightDarken = 0.75;

/// A tree's ground shadow: its width and height in tiles, and its color.
const _shadowWidthTiles = 0.62;
const _shadowHeightTiles = 0.3;
const _shadowColor = Color(0x59000000);

/// The ground pools of light under the lamps, as one cached image. [paint] builds the image the
/// first time and again only when the board's size changes; [dispose] frees it.
class RallyLightPools {
  Image? _image;
  Offset _origin = Offset.zero;

  /// The stage origin the image was built at: a moved stage draws the image shifted by the difference.
  Offset _builtAt = Offset.zero;
  ({double unit, List<Offset> lamps})? _key;
  int _builds = 0;

  /// The cached image, or null before the first [paint] and after [dispose].
  Image? get image => _image;

  /// How many times the image has been built.
  int get builds => _builds;

  /// Draws the pools under the lamps in [items] on [canvas]: one image draw, or none with no lamp. The flower and
  /// berry halos are not here: they are live accents over the crowns (see [paintRallySceneryGlow]).
  void paint(Canvas canvas, RallyStage stage, List<RallySceneryItem> items) {
    final lamps = [
      for (final i in items)
        if (i.kind == RallySceneryKind.lamp) i,
    ];
    if (lamps.isEmpty) return;
    // The image depends on the scale and the lamp positions only, not on where the stage sits: a
    // camera that moves draws the same image at a shifted offset and never rebuilds it.
    final key = (unit: stage.unit, lamps: [for (final l in lamps) Offset(l.tx.toDouble(), l.ty.toDouble())]);
    final k = _key;
    if (_image == null || k == null || k.unit != key.unit || !_sameLamps(k.lamps, key.lamps)) {
      // A zero-size board has no image to build: draw nothing and leave the key unset.
      if (!_build(stage, lamps)) return;
      _key = key;
      _builtAt = stage.origin;
    }
    canvas.drawImage(_image!, _origin + (stage.origin - _builtAt), Paint());
  }

  static bool _sameLamps(List<Offset> a, List<Offset> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  /// Builds the image; false (and nothing built) when its width or height would be 0 or less.
  bool _build(RallyStage stage, List<RallySceneryItem> lamps) {
    final tile = stage.tileWidth;
    final centres = [for (final l in lamps) stage.project(l.tx + 0.5, l.ty + 0.5)];
    final boxes = [
      for (final c in centres)
        Rect.fromCenter(center: c, width: rallyPoolTiles * tile, height: rallyPoolTiles * tile / 2),
    ];
    final bounds = boxes.skip(1).fold(boxes.first, (all, r) => all.expandToInclude(r));
    final left = bounds.left.floorToDouble();
    final top = bounds.top.floorToDouble();
    final width = (bounds.right.ceilToDouble() - left).toInt();
    final height = (bounds.bottom.ceilToDouble() - top).toInt();
    if (width <= 0 || height <= 0) return false;
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    final radius = rallyPoolTiles * tile / 2;
    final paint = Paint()
      ..shader = Gradient.radial(Offset.zero, radius, [
        CityPalette.gold.withValues(alpha: _poolAlpha),
        CityPalette.gold.withValues(alpha: 0),
      ]);
    for (final c in centres) {
      canvas
        ..save()
        ..translate(c.dx - left, c.dy - top)
        ..scale(1, 0.5)
        ..drawCircle(Offset.zero, radius, paint)
        ..restore();
    }
    final picture = recorder.endRecording();
    final old = _image;
    _image = picture.toImageSync(width, height);
    picture.dispose();
    old?.dispose();
    _origin = Offset(left, top);
    _builds++;
    return true;
  }

  /// Frees the image. The pools can be painted again afterwards: they build a new one.
  void dispose() {
    _image?.dispose();
    _image = null;
    _key = null;
  }
}

/// Draws the board's thickness: two slab faces under the near edges, the left one and the right
/// one, in two paths. Drawn first, so the grass covers its top.
void paintRallyBoardEdge(Canvas canvas, RallyStage stage) {
  final n = RallyRules.boardTiles.toDouble();
  Offset up(double x, double y) => stage.project(x, y);
  Offset down(double x, double y) => stage.project(x, y, -rallyBoardEdgeDepth);
  Path face(double x0, double y0, double x1, double y1) => Path()
    ..moveTo(up(x0, y0).dx, up(x0, y0).dy)
    ..lineTo(up(x1, y1).dx, up(x1, y1).dy)
    ..lineTo(down(x1, y1).dx, down(x1, y1).dy)
    ..lineTo(down(x0, y0).dx, down(x0, y0).dy)
    ..close();
  canvas
    ..drawPath(face(0, n, n, n), Paint()..color = cityDarken(CityPalette.tray, _edgeLeftDarken))
    ..drawPath(face(n, n, n, 0), Paint()..color = cityDarken(CityPalette.tray, _edgeRightDarken));
}

/// Draws a soft shadow on the ground under every tree in [items], all in one path. Normal detail only.
void paintRallyTreeShadows(
  Canvas canvas,
  RallyStage stage,
  List<RallySceneryItem> items, {
  RallyDetail detail = RallyDetail.normal,
}) {
  if (detail != RallyDetail.normal) return;
  final tile = stage.tileWidth;
  final path = Path();
  var any = false;
  for (final i in items) {
    if (i.kind != RallySceneryKind.tree) continue;
    any = true;
    path.addOval(
      Rect.fromCenter(
        center: stage.project(i.tx + 0.5, i.ty + 0.5),
        width: _shadowWidthTiles * tile,
        height: _shadowHeightTiles * tile,
      ),
    );
  }
  if (any) canvas.drawPath(path, Paint()..color = _shadowColor);
}
