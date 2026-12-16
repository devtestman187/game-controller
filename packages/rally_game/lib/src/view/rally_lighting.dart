/// The Wind-Up Rally lighting: soft gold pools of light on the ground under the lamps, soft shadows
/// under the trees and the thickness edge of the board. The pools are the shared toy_look glow field
/// ([ToyGlowFieldImage]) with the standard's caps; this package keeps only the adapter.
///
/// Counted budget, apart from the scenery's (70 normal, 30 low): the pools are 1 image draw a
/// frame, the board edge 2 paths, the tree shadows 1 path. The pools are the rally's first cache:
/// one small image of the 14-tile grid, rebuilt only when the lit lamps change, drawn once a frame.
library;

import 'dart:async' show unawaited;
import 'dart:typed_data' show Float64List;
import 'dart:ui' show Canvas, Color, FilterQuality, Image, Offset, Paint, Path, Rect, VoidCallback;

import 'package:toy_look/toy_look.dart';

import '../sim/rally_rules.dart';
import 'rally_detail.dart';
import 'rally_scenery.dart';
import 'rally_stage.dart';
import 'rally_v7_look.dart';

/// The pool light caps (lighting.md section 2): a pool lifts the ground by at most 63/255 and no colour byte passes 235.
const rallyGlowCaps = ToyGlowCaps();

/// Texels a tile holds in the pool image.
const rallyGlowTexelsPerTile = 4;

/// The lit set the pools are made from: one pool for each lamp in [items], in the order of the list. The hue is kept to
/// 232 a channel ([toyLightClamp]), so the byte rounding of a pool over a pixel at 235 never carries it past 235.
List<ToyGlowLamp> rallyGlowLamps(List<RallySceneryItem> items) {
  final hue = toyLightClamp(CityPalette.gold);
  final lamps = <ToyGlowLamp>[];
  for (final i in items) {
    if (i.kind != RallySceneryKind.lamp) continue;
    lamps.add(ToyGlowLamp(gx: i.tx + 0.5, gy: i.ty + 0.5, hue: hue, rankMajor: 0, rankMinor: lamps.length));
  }
  return lamps;
}

/// No Rally ground is pale ground: the verge is grass and the road is dark.
bool _rallyGlowPale(int tx, int ty) => false;

/// The board edge: how thick the slab is in tiles, and how much darker its two faces are than the grass.
const rallyBoardEdgeDepth = 0.45;
const _edgeLeftDarken = 0.6;
const _edgeRightDarken = 0.75;

/// The new look's face shares: City's slab (city_painter.dart) darkens its left face by 0.30 and its right by 0.46.
const _newLeftDarken = 0.30;
const _newRightDarken = 0.46;

/// A tree's ground shadow: its width and height in tiles, and its color.
const _shadowWidthTiles = 0.62;
const _shadowHeightTiles = 0.3;

/// City's tree-shadow rule (city_big_trees.dart): the violet by day, the night navy by night, never black.
Color rallyTreeShadowColor({bool daylight = false}) => daylight ? ToyLight.shadowViolet : ToyLight.nightTreeShadow;

/// The ground pools of light under the lamps: the Rally adapter over [ToyGlowFieldImage], the same shape as City's glow
/// field image. The image is the whole 14-tile grid in texels, so it does not depend on the board's size or on where
/// the camera looks: [paint] lays it on the ground through the stage and never rebuilds it for a move or a new scale.
/// It is rebuilt only when the lit lamps (or the time given to [update]) change; [dispose] frees it.
class RallyLightPools {
  RallyLightPools({ToyGlowDecode? decode})
    : _field = ToyGlowFieldImage(gridSize: RallyRules.boardTiles, decode: decode, caps: rallyGlowCaps);

  final ToyGlowFieldImage _field;

  /// The newest finished image, or null before the first decode ends and after [dispose].
  Image? get image => _field.image;

  /// How many updates changed the lit set (and so rebuilt).
  int get builds => _field.rebuildCount;

  /// Called after a newer image is installed (the board repaints then).
  VoidCallback? get onChanged => _field.onChanged;
  set onChanged(VoidCallback? callback) => _field.onChanged = callback;

  /// Rebuilds the image when the lamps in [items] or [time] changed. By day ([ToyTime.day]) there are no pools: the
  /// image is the empty field, so a day, night, day sequence ends on a fresh day image. Trees and bushes are not lit
  /// things and never change the key.
  Future<void> update(List<RallySceneryItem> items, {ToyTime time = ToyTime.night}) =>
      _field.update(time == ToyTime.day ? const [] : rallyGlowLamps(items), _rallyGlowPale, time: time);

  /// Draws the pools under the lamps in [items] on [canvas]: one image draw once the image has arrived, or none with no
  /// lamp. The flower and berry halos are not here: they are live accents over the crowns (see
  /// [paintRallySceneryGlow]).
  void paint(Canvas canvas, RallyStage stage, List<RallySceneryItem> items) {
    if (stage.tileWidth <= 0 || !items.any((i) => i.kind == RallySceneryKind.lamp)) return;
    // Starts a rebuild when the lit set changed; the decode ends later and calls [onChanged].
    unawaited(update(items));
    final image = _field.image;
    if (image == null) return;
    // Texel (u, v) is the grid point (u, v) / texels per tile; the stage's isometric ground maps a grid step to half a
    // tile across and a quarter of a tile down (x), and half a tile back across and a quarter down (y).
    final tile = stage.tileWidth;
    final across = tile / (2 * rallyGlowTexelsPerTile);
    final down = tile / (4 * rallyGlowTexelsPerTile);
    final o = stage.project(0, 0);
    canvas
      ..save()
      ..transform(Float64List.fromList([across, down, 0, 0, -across, down, 0, 0, 0, 0, 1, 0, o.dx, o.dy, 0, 1]))
      ..drawImage(image, Offset.zero, Paint()..filterQuality = FilterQuality.low)
      ..restore();
  }

  /// Frees the image. The pools draw nothing afterwards.
  void dispose() => _field.dispose();
}

/// Draws the board's thickness: two slab faces under the near edges, the left one and the right
/// one, in two paths. Drawn first, so the grass covers its top. By day ([daylight]) the faces darken City's day dark
/// grass; at night the tray.
///
/// With [newLook] the faces hang from the level-0 v7 grass and darken by City's new-look shares, as City's slab does.
void paintRallyBoardEdge(Canvas canvas, RallyStage stage, {bool daylight = false, bool newLook = false}) {
  final base = newLook
      ? rallyV7GrassColor(0, daylight: daylight)
      : daylight
      ? CityDayPalette.grassDark
      : CityPalette.tray;
  final leftDarken = newLook ? _newLeftDarken : _edgeLeftDarken;
  final rightDarken = newLook ? _newRightDarken : _edgeRightDarken;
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
    ..drawPath(face(0, n, n, n), Paint()..color = cityDarken(base, leftDarken))
    ..drawPath(face(n, n, n, 0), Paint()..color = cityDarken(base, rightDarken));
}

/// Draws a soft shadow on the ground under every tree in [items], all in one path. Normal detail only. By day
/// ([daylight]) it is City's violet; at night the navy ([rallyTreeShadowColor]).
void paintRallyTreeShadows(
  Canvas canvas,
  RallyStage stage,
  List<RallySceneryItem> items, {
  RallyDetail detail = RallyDetail.normal,
  bool daylight = false,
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
  if (any) canvas.drawPath(path, Paint()..color = rallyTreeShadowColor(daylight: daylight));
}
