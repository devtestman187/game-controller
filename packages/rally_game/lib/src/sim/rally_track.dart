import 'dart:math' as math;

import 'rally_rules.dart';
import 'rally_track_data.dart';

export 'rally_track_data.dart';

/// An authored closed loop on the board.
///
/// Geometry: the centerline is a closed polyline through the tile centers
/// (tile + 0.5). Every step is one tile, so progress in tiles equals the
/// polyline distance and tile i sits at progress i. Corners are sharp in the
/// polyline; the car sim rounds them by steering, not the track.
class RallyTrack {
  RallyTrack({
    required this.id,
    required this.tiles,
    required this.items,
    required this.corners,
    required this.rabbitProgress,
    this.boardSize = RallyRules.boardTiles,
    this.roadWidth = RallyRules.roadWidthTiles,
  });

  final String id;
  final List<RallyTile> tiles;
  final List<RallyItemSpec> items;
  final List<RallyCorner> corners;

  /// Where along the loop the rabbit crosses the road.
  final double rabbitProgress;
  final int boardSize;
  final double roadWidth;

  /// Centerline length in tiles.
  double get length => tiles.length.toDouble();

  static final RallyTrack loopA = RallyTrack(
    id: 'loop_a',
    tiles: _loopATiles(),
    items: const [
      RallyItemSpec(RallyItemKind.bolt, 1, -0.5),
      RallyItemSpec(RallyItemKind.pad, 4),
      RallyItemSpec(RallyItemKind.cone, 5.5, 0.5),
      RallyItemSpec(RallyItemKind.bolt, 6.5, 0.5),
      RallyItemSpec(RallyItemKind.bolt, 13, -0.5),
      RallyItemSpec(RallyItemKind.shield, 14.5),
      RallyItemSpec(RallyItemKind.puddle, 15.5, -0.3),
      RallyItemSpec(RallyItemKind.bolt, 19, 0.4),
      RallyItemSpec(RallyItemKind.pad, 21),
      RallyItemSpec(RallyItemKind.cone, 22.5, -0.5),
      RallyItemSpec(RallyItemKind.bolt, 24, -0.4),
      RallyItemSpec(RallyItemKind.puddle, 28.5, 0.3),
      RallyItemSpec(RallyItemKind.bolt, 30, 0.5),
      RallyItemSpec(RallyItemKind.cone, 31.5, 0.4),
    ],
    corners: const [
      // The top-left bend: sharp, short drift.
      RallyCorner(tileIndex: 0, turn: RallyTurn.right, driftAllowed: true, holdSeconds: 0.7),
      // The staircase: a wide 2-step turn, gentle enough for a long hold.
      RallyCorner(tileIndex: 9, turn: RallyTurn.right, driftAllowed: true, holdSeconds: 1.4, gentle: true),
      RallyCorner(tileIndex: 17, turn: RallyTurn.right, driftAllowed: true, holdSeconds: 0.8),
      // The bottom-left bend is too tight to drift.
      RallyCorner(tileIndex: 26, turn: RallyTurn.right, driftAllowed: false, holdSeconds: 0),
    ],
    rabbitProgress: 25.5,
  );

  static final Map<String, RallyTrack> _byId = {loopA.id: loopA};

  /// The track with this id, or null.
  static RallyTrack? byId(String id) => _byId[id];

  /// 34 tiles, clockwise on screen: top row, a staircase step down, the right
  /// side, the bottom row, then up the left side.
  static List<RallyTile> _loopATiles() {
    const t = <List<int>>[
      // Top row (2,2)..(9,2).
      [2, 2], [3, 2], [4, 2], [5, 2], [6, 2], [7, 2], [8, 2], [9, 2],
      // Staircase.
      [9, 3], [10, 3], [10, 4], [11, 4],
      // Right side down to the bottom-right bend (11,10).
      [11, 5], [11, 6], [11, 7], [11, 8], [11, 9], [11, 10],
      // Bottom row back to the bottom-left bend (2,10).
      [10, 10], [9, 10], [8, 10], [7, 10], [6, 10], [5, 10], [4, 10], [3, 10], [2, 10],
      // Up the left side; the last tile (2,3) touches the first.
      [2, 9], [2, 8], [2, 7], [2, 6], [2, 5], [2, 4], [2, 3],
    ];
    return [for (final p in t) RallyTile(p[0], p[1])];
  }

  double _wrap(double p) {
    final l = length;
    final w = ((p % l) + l) % l;
    return w >= l ? 0 : w;
  }

  RallyVec _center(int i) {
    final t = tiles[i % tiles.length];
    return RallyVec(t.x + 0.5, t.y + 0.5);
  }

  /// World position at [progress] tiles along the loop (wraps).
  RallyVec pointAt(double progress) {
    final p = _wrap(progress);
    final i = p.floor();
    final f = p - i;
    final a = _center(i);
    final b = _center(i + 1);
    return RallyVec(a.dx + (b.dx - a.dx) * f, a.dy + (b.dy - a.dy) * f);
  }

  /// Unit heading at [progress] (the direction of the segment it lies on).
  RallyVec tangentAt(double progress) => _segmentDirection(_wrap(progress).floor());

  RallyVec _segmentDirection(int i) {
    final a = _center(i);
    final b = _center(i + 1);
    return RallyVec(b.dx - a.dx, b.dy - a.dy);
  }

  // Closest centerline point: (segment index, fraction along it, distance).
  ({int seg, double t, double dist}) _nearest(double x, double y) {
    var best = (seg: 0, t: 0.0, dist: double.infinity);
    for (var i = 0; i < tiles.length; i++) {
      final a = _center(i);
      final d = _segmentDirection(i);
      final t = (((x - a.dx) * d.dx + (y - a.dy) * d.dy) / (d.dx * d.dx + d.dy * d.dy)).clamp(0.0, 1.0);
      final px = a.dx + d.dx * t;
      final py = a.dy + d.dy * t;
      final dist = math.sqrt((x - px) * (x - px) + (y - py) * (y - py));
      if (dist < best.dist) best = (seg: i, t: t, dist: dist);
    }
    return best;
  }

  /// Progress of the centerline point closest to (x, y), in 0..length.
  double nearestProgress(double x, double y) {
    final n = _nearest(x, y);
    return _wrap(n.seg + n.t);
  }

  /// Distance from (x, y) to the centerline, in tiles.
  double distanceToCenterline(double x, double y) => _nearest(x, y).dist;

  /// True when (x, y) is within half the road width of the centerline.
  bool isOnRoad(double x, double y) => _nearest(x, y).dist <= roadWidth / 2 + 1e-9;

  /// Signed offset from the centerline: positive to the right of the heading.
  double lateralOffset(double x, double y) {
    final n = _nearest(x, y);
    final a = _center(n.seg);
    final d = _segmentDirection(n.seg);
    final cx = a.dx + d.dx * n.t;
    final cy = a.dy + d.dy * n.t;
    // Right of the heading is (-ty, tx) with y growing down.
    return (x - cx) * -d.dy + (y - cy) * d.dx;
  }
}
