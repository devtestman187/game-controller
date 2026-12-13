/// The Wind-Up Rally map fit: the stage scale and origin that make the drawn content (the road
/// ribbon, every scenery item and a car's headroom above the road) fill the screen below the pill
/// row. Pure geometry; the content box of a track is computed once and cached.
library;

import 'dart:ui' show Offset, Rect, Size;

import '../sim/rally_track.dart';
import 'rally_scenery.dart';
import 'rally_stage.dart';
import 'rally_track_painter.dart';

/// A car's height above the road in tiles (its cabin top), kept clear above the road.
const rallyCarHeightTiles = 0.5;

/// The margin kept around the content, in tiles.
const rallyContentMarginTiles = 0.25;

/// How far the road slab reaches below the ground, in tiles.
const _slabDepthTiles = 0.07;

/// How high each kind of scenery reaches above its tile, in tiles (a tree's crown, a lamp's glow).
double _topOf(RallySceneryKind kind) => switch (kind) {
  RallySceneryKind.tree => 1.1,
  RallySceneryKind.lamp => 0.85,
  RallySceneryKind.flower => 0.3,
  RallySceneryKind.critter => 0.3,
};

final Expando<Rect> _boxes = Expando<Rect>('rallyContentBox');

/// The content box of [track] in design units (the stage at scale 1 with its corner at 0, 0):
/// the road edges (with the slab under them), a car's height above the road, every scenery item's
/// footprint and top, plus [rallyContentMarginTiles] on every side. Computed once for each track.
Rect rallyContentBox(RallyTrack track) {
  final cached = _boxes[track];
  if (cached != null) return cached;
  final unit = _unitStage;
  final points = <Offset>[];
  final edges = rallyRoadEdgePoints(track);
  for (final p in [...edges.left, ...edges.right]) {
    points
      ..add(unit.project(p.dx, p.dy, -_slabDepthTiles))
      ..add(unit.project(p.dx, p.dy, rallyCarHeightTiles));
  }
  for (final i in rallyScenery(track)) {
    final x = i.tx.toDouble();
    final y = i.ty.toDouble();
    points
      ..add(unit.project(x, y))
      ..add(unit.project(x + 1, y))
      ..add(unit.project(x, y + 1))
      ..add(unit.project(x + 1, y + 1))
      ..add(unit.project(x + 0.5, y + 0.5, _topOf(i.kind)));
  }
  var box = Rect.fromPoints(points.first, points.first);
  for (final p in points.skip(1)) {
    box = box.expandToInclude(Rect.fromPoints(p, p));
  }
  final margin = rallyContentMarginTiles * rallyTileUnits;
  return _boxes[track] = box.inflate(margin);
}

/// The stage that fits [track]'s content into [size] below the pill row, centered. The board's
/// corners and edge may leave the screen. The places strip may overlap the board, but never a road
/// tile or a car on it: where the full-width fit would put the road under the strip (a squarer
/// screen), the board is refitted left of the strip. Wider screens keep the full fit.
RallyStage rallyFitTrack(Size size, RallyTrack track, {List<Rect> hudRects = const []}) {
  final box = rallyContentBox(track);
  final top = rallyPillRowBottom(size);
  final full = RallyStage.fitBox(size, box, top: top);
  final strip = rallyPlacesSpot(size, hudRects);
  for (final t in track.roadCells) {
    final x = t.x.toDouble();
    final y = t.y.toDouble();
    final tile = Rect.fromPoints(
      full.project(x, y),
      full.project(x + 1, y + 1),
    ).expandToInclude(Rect.fromPoints(full.project(x + 1, y), full.project(x, y + 1)));
    if (tile.overlaps(strip)) {
      return RallyStage.fitBox(size, box, top: top, right: size.width - strip.left + size.height * rallyHudMarginShare);
    }
  }
  return full;
}

/// The stage at scale 1 with its corner at 0, 0, used only to project the content box.
final _unitStage = RallyStage.fit(const Size(rallyStageWidth, rallyStageHeight));
