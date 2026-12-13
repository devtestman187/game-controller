import 'dart:math' as math;

import 'rally_rules.dart';
import 'rally_track_data.dart';

export 'rally_track_data.dart';

/// An authored closed loop on the board.
///
/// Geometry: the centerline is a closed centripetal Catmull-Rom spline through
/// [waypoints] (tile units, y grows down). The spline is sampled every 0.25
/// tile or so into a dense polyline. Progress is arc length along that
/// polyline, in tiles, so [length] is the centerline length. A cumulative
/// length table turns progress into a position; every query goes through it.
class RallyTrack {
  RallyTrack({
    required this.id,
    required this.waypoints,
    required this.items,
    required this.corners,
    required this.rabbitProgress,
    this.boardSize = RallyRules.boardTiles,
    this.roadWidth = RallyRules.roadWidthTiles,
  }) {
    _build();
  }

  final String id;

  /// The authored control points of the closed centerline, in order.
  final List<RallyVec> waypoints;
  final List<RallyItemSpec> items;
  final List<RallyCorner> corners;

  /// Where along the loop (arc length) the rabbit crosses the road.
  final double rabbitProgress;
  final int boardSize;
  final double roadWidth;

  /// Distance between samples of the dense polyline, about, in tiles.
  static const double sampleStep = 0.25;

  // The dense polyline: _px/_py are the sample points (the loop closes from the
  // last back to the first), _cum[i] is the arc length at sample i and
  // _cum[n] the full length. _hx/_hy are unit headings at each sample.
  late final List<double> _px;
  late final List<double> _py;
  late final List<double> _cum;
  late final List<double> _hx;
  late final List<double> _hy;
  late final double _length;
  late final List<RallyTile> _roadCells = _computeRoadCells();

  /// Centerline length in tiles.
  double get length => _length;

  /// The board cells whose centers lie on the road, for the scenery.
  List<RallyTile> get roadCells => _roadCells;

  static final RallyTrack loopA = RallyTrack(
    id: 'loop_a',
    waypoints: _loopAWaypoints(),
    items: const [
      RallyItemSpec(RallyItemKind.cone, 0.3, 0.4),
      RallyItemSpec(RallyItemKind.bolt, 3.9, -0.5),
      RallyItemSpec(RallyItemKind.cone, 6.5, 0.5),
      RallyItemSpec(RallyItemKind.bolt, 7.7, 0.5),
      RallyItemSpec(RallyItemKind.pad, 9.9),
      RallyItemSpec(RallyItemKind.bolt, 13.7, -0.5),
      RallyItemSpec(RallyItemKind.shield, 14.1),
      RallyItemSpec(RallyItemKind.puddle, 18.6, -0.3),
      RallyItemSpec(RallyItemKind.bolt, 21.1, 0.4),
      RallyItemSpec(RallyItemKind.pad, 26.1),
      RallyItemSpec(RallyItemKind.cone, 29.1, -0.5),
      RallyItemSpec(RallyItemKind.bolt, 30.6, -0.4),
      RallyItemSpec(RallyItemKind.puddle, 31.3, 0.3),
      RallyItemSpec(RallyItemKind.bolt, 34.3, 0.5),
    ],
    // The four largest turns: the top-left bend, the top-right hairpin
    // (gentle), the right-hand bend, and the bottom bend into the wavy straight.
    corners: const [
      RallyCorner(progress: 1.57, turn: RallyTurn.right, driftAllowed: true, holdSeconds: 0.7),
      RallyCorner(progress: 12.2, turn: RallyTurn.right, driftAllowed: true, holdSeconds: 1.4, gentle: true),
      RallyCorner(progress: 15.95, turn: RallyTurn.right, driftAllowed: true, holdSeconds: 0.8),
      RallyCorner(progress: 23.35, turn: RallyTurn.right, driftAllowed: false, holdSeconds: 0),
    ],
    rabbitProgress: 33.28,
  );

  static final Map<String, RallyTrack> _byId = {loopA.id: loopA};

  /// The track with this id, or null.
  static RallyTrack? byId(String id) => _byId[id];

  /// The loopA control points, clockwise on screen, from the start line at the
  /// foot of the top-left bend (the cars wait on the left straight behind it;
  /// tile units). They follow the midline of the approved mockup's road ribbon
  /// (top straight, a dip, the top-right hairpin, the right-hand bend, the
  /// short bottom straight, the left S-bend: right, left, right), with every
  /// bend rounded to a centerline radius of at least 1.6 tiles.
  static List<RallyVec> _loopAWaypoints() {
    const p = <List<double>>[
      [1.70, 3.70],
      [1.77, 3.18],
      [1.97, 2.70],
      [2.29, 2.29],
      [2.70, 1.97],
      [3.18, 1.77],
      [3.70, 1.70],
      [4.40, 1.70],
      [5.10, 1.70],
      [5.68, 1.77],
      [6.22, 1.98],
      [6.70, 2.31],
      [7.08, 2.75],
      [7.47, 3.19],
      [7.95, 3.52],
      [8.49, 3.73],
      [9.07, 3.80],
      [9.78, 3.80],
      [10.50, 3.80],
      [11.02, 3.87],
      [11.50, 4.07],
      [11.91, 4.39],
      [12.23, 4.80],
      [12.43, 5.28],
      [12.50, 5.80],
      [12.50, 6.60],
      [12.43, 7.14],
      [12.22, 7.65],
      [11.88, 8.08],
      [11.45, 8.42],
      [10.94, 8.63],
      [10.40, 8.70],
      [9.86, 8.77],
      [9.35, 8.98],
      [8.92, 9.32],
      [8.58, 9.75],
      [8.37, 10.26],
      [8.24, 10.74],
      [8.03, 11.25],
      [7.70, 11.68],
      [7.26, 12.02],
      [6.76, 12.23],
      [6.21, 12.30],
      [5.83, 12.30],
      [5.31, 12.23],
      [4.81, 12.01],
      [4.40, 11.66],
      [4.09, 11.19],
      [3.94, 10.79],
      [3.79, 10.47],
      [3.43, 9.98],
      [2.95, 9.59],
      [2.56, 9.37],
      [2.22, 9.09],
      [1.92, 8.67],
      [1.74, 8.16],
      [1.70, 7.43],
      [1.70, 6.68],
      [1.70, 5.94],
      [1.70, 5.19],
      [1.70, 4.45],
      [1.70, 3.95],
    ];
    return [for (final v in p) RallyVec(v[0], v[1])];
  }

  // ---- Build ----

  void _build() {
    final pts = <List<double>>[];
    final n = waypoints.length;
    for (var i = 0; i < n; i++) {
      final p0 = waypoints[(i - 1 + n) % n];
      final p1 = waypoints[i];
      final p2 = waypoints[(i + 1) % n];
      final p3 = waypoints[(i + 2) % n];
      final chord = math.sqrt(_sq(p2.dx - p1.dx) + _sq(p2.dy - p1.dy));
      final steps = math.max(2, (chord / sampleStep).ceil());
      for (var s = 0; s < steps; s++) {
        pts.add(_catmullRom(p0, p1, p2, p3, s / steps));
      }
    }
    final m = pts.length;
    _px = [for (final q in pts) q[0]];
    _py = [for (final q in pts) q[1]];
    final cum = List<double>.filled(m + 1, 0);
    for (var i = 0; i < m; i++) {
      final j = (i + 1) % m;
      cum[i + 1] = cum[i] + math.sqrt(_sq(_px[j] - _px[i]) + _sq(_py[j] - _py[i]));
    }
    _cum = cum;
    _length = cum[m];
    // Headings at the samples: the unit direction from the previous sample to
    // the next one, so they change smoothly from sample to sample.
    final hx = List<double>.filled(m, 0);
    final hy = List<double>.filled(m, 0);
    for (var i = 0; i < m; i++) {
      final a = (i - 1 + m) % m;
      final b = (i + 1) % m;
      final dx = _px[b] - _px[a];
      final dy = _py[b] - _py[a];
      final l = math.sqrt(dx * dx + dy * dy);
      hx[i] = dx / l;
      hy[i] = dy / l;
    }
    _hx = hx;
    _hy = hy;
  }

  static double _sq(double v) => v * v;

  // One point on the centripetal Catmull-Rom segment p1..p2 at u in 0..1
  // (Barry-Goldman form, knots by the square root of the chord length).
  static List<double> _catmullRom(RallyVec p0, RallyVec p1, RallyVec p2, RallyVec p3, double u) {
    double knot(RallyVec a, RallyVec b) => math.pow(_sq(b.dx - a.dx) + _sq(b.dy - a.dy), 0.25).toDouble();
    final t0 = 0.0;
    final t1 = t0 + knot(p0, p1);
    final t2 = t1 + knot(p1, p2);
    final t3 = t2 + knot(p2, p3);
    final t = t1 + (t2 - t1) * u;
    List<double> mix(List<double> a, List<double> b, double ta, double tb) {
      final w = (t - ta) / (tb - ta);
      return [a[0] * (1 - w) + b[0] * w, a[1] * (1 - w) + b[1] * w];
    }

    final a1 = mix([p0.dx, p0.dy], [p1.dx, p1.dy], t0, t1);
    final a2 = mix([p1.dx, p1.dy], [p2.dx, p2.dy], t1, t2);
    final a3 = mix([p2.dx, p2.dy], [p3.dx, p3.dy], t2, t3);
    final b1 = mix(a1, a2, t0, t2);
    final b2 = mix(a2, a3, t1, t3);
    return mix(b1, b2, t1, t2);
  }

  List<RallyTile> _computeRoadCells() {
    final cells = <RallyTile>[];
    for (var y = 0; y < boardSize; y++) {
      for (var x = 0; x < boardSize; x++) {
        if (isOnRoad(x + 0.5, y + 0.5)) cells.add(RallyTile(x, y));
      }
    }
    return cells;
  }

  // ---- Queries ----

  double _wrap(double p) {
    final l = _length;
    final w = ((p % l) + l) % l;
    return w >= l ? 0 : w;
  }

  // The sample index whose arc range holds p (p already wrapped).
  int _segmentOf(double p) {
    var lo = 0;
    var hi = _px.length - 1;
    while (lo < hi) {
      final mid = (lo + hi + 1) >> 1;
      if (_cum[mid] <= p) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    return lo;
  }

  /// World position at [progress] tiles of arc length along the loop (wraps).
  RallyVec pointAt(double progress) {
    final p = _wrap(progress);
    final i = _segmentOf(p);
    final j = (i + 1) % _px.length;
    final f = (p - _cum[i]) / (_cum[i + 1] - _cum[i]);
    return RallyVec(_px[i] + (_px[j] - _px[i]) * f, _py[i] + (_py[j] - _py[i]) * f);
  }

  /// Unit heading at [progress], interpolated between the sample headings.
  RallyVec tangentAt(double progress) {
    final p = _wrap(progress);
    final i = _segmentOf(p);
    final j = (i + 1) % _px.length;
    final f = (p - _cum[i]) / (_cum[i + 1] - _cum[i]);
    final dx = _hx[i] + (_hx[j] - _hx[i]) * f;
    final dy = _hy[i] + (_hy[j] - _hy[i]) * f;
    final l = math.sqrt(dx * dx + dy * dy);
    return RallyVec(dx / l, dy / l);
  }

  // Closest centerline point: (segment index, fraction along it, distance).
  ({int seg, double t, double dist}) _nearest(double x, double y) {
    var best = (seg: 0, t: 0.0, dist: double.infinity);
    final m = _px.length;
    for (var i = 0; i < m; i++) {
      final j = i + 1 == m ? 0 : i + 1;
      final ax = _px[i];
      final ay = _py[i];
      final dx = _px[j] - ax;
      final dy = _py[j] - ay;
      final t = (((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy)).clamp(0.0, 1.0);
      final qx = ax + dx * t;
      final qy = ay + dy * t;
      final dist = math.sqrt((x - qx) * (x - qx) + (y - qy) * (y - qy));
      if (dist < best.dist) best = (seg: i, t: t, dist: dist);
    }
    return best;
  }

  /// Progress of the centerline point closest to (x, y), in 0..length.
  double nearestProgress(double x, double y) {
    final n = _nearest(x, y);
    return _wrap(_cum[n.seg] + n.t * (_cum[n.seg + 1] - _cum[n.seg]));
  }

  /// Distance from (x, y) to the centerline, in tiles.
  double distanceToCenterline(double x, double y) => _nearest(x, y).dist;

  /// True when (x, y) is within half the road width of the centerline.
  bool isOnRoad(double x, double y) => _nearest(x, y).dist <= roadWidth / 2 + 1e-9;

  /// Signed offset from the centerline: positive to the right of the heading.
  double lateralOffset(double x, double y) {
    final n = _nearest(x, y);
    final m = _px.length;
    final j = n.seg + 1 == m ? 0 : n.seg + 1;
    final dx = _px[j] - _px[n.seg];
    final dy = _py[j] - _py[n.seg];
    final l = math.sqrt(dx * dx + dy * dy);
    final cx = _px[n.seg] + dx * n.t;
    final cy = _py[n.seg] + dy * n.t;
    // Right of the heading is (-ty, tx) with y growing down.
    return ((x - cx) * -dy + (y - cy) * dx) / l;
  }
}
