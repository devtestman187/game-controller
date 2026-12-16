/// The clay Rally ground (new look, S5a): the grass, the board's rim, the road with a bevelled edge and the curbs, drawn
/// once into picture tiles and then drawn as a few image draws every frame.
///
/// The tiles are keyed by (board unit, light, device pixel ratio, track) and built with `Picture.toImageSync`. Each tile
/// is at most [rallyClayTileLimit] pixels a side (one image of the whole board would be about 4700 x 2300 px on a 3x
/// phone, too big for a texture), is built the first time it is on screen and is drawn at the camera's offset. When the
/// key changes every old tile is disposed before a new one is built. The skids and sparks are not in the tiles: they stay
/// live and are painted on top by `paintRallyTrack`.
library;

import 'dart:math' as math;
import 'dart:ui'
    show
        Canvas,
        Color,
        FilterQuality,
        Image,
        Offset,
        Paint,
        PaintingStyle,
        Path,
        PathFillType,
        PictureRecorder,
        Rect,
        StrokeJoin;

import 'package:toy_look/toy_look.dart';

import '../sim/rally_rules.dart';
import '../sim/rally_track.dart';
import 'rally_lighting.dart' show rallyBoardEdgeDepth;
import 'rally_stage.dart';
import 'rally_track_painter.dart' show RallyRoadEdges, rallyRoadEdgePoints;
import 'rally_v7_look.dart';

/// The most pixels one ground tile may have along a side.
const rallyClayTileLimit = 1024;

/// The slab's depth in tiles, the bevel's width in tiles, the ink outline in design units and the curb stripe's width.
const _slabDepth = 0.07;
const _bevelWidth = 0.05;
const _outlineUnits = 1.4;
const _curbWidth = 0.13;
const _curbStripeSteps = 2;
const _dashHalfWidth = 0.04;
const _dashSteps = 2;
const _dashPeriodSteps = 4;
const _curbQuarters = 4;

/// The cache of clay ground tiles. Holds ui images: call [dispose] when the board goes away.
class RallyClayGround {
  RallyClayGround({this.devicePixelRatio = 1});

  /// Device pixels per logical pixel; a change rebuilds the tiles on the next draw.
  double devicePixelRatio;

  final _tiles = <int, Image>{};
  bool? _daylight;
  double? _unit;
  double? _dpr;
  RallyTrack? _track;
  Rect _bounds = Rect.zero;
  double _side = 0;
  int _columns = 0;

  /// How many tiles have been built in all (a frame that finds its tiles built adds none).
  int buildCount = 0;

  /// How many times the key (light, board unit, pixel ratio, track) changed, so every tile was dropped and rebuilt.
  int keyRebuilds = 0;

  /// How many tiles are alive now.
  int get liveCount => _tiles.length;

  /// The live tile images.
  List<Image> get tileImages => List.unmodifiable(_tiles.values);

  /// Draws the ground for [stage] on [canvas]: the tiles that touch the screen, built first if needed.
  void paint(Canvas canvas, RallyStage stage, RallyTrack track, {required bool daylight}) {
    _sync(stage, track, daylight);
    final screen = Offset.zero & stage.size;
    final rows = (_bounds.height / _side).ceil();
    final paint = Paint()..filterQuality = FilterQuality.low;
    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < _columns; col++) {
        final rect = _tileRect(col, row);
        final onScreen = rect.shift(stage.origin);
        if (!onScreen.overlaps(screen)) continue;
        final image = _tiles[row * _columns + col] ??= _build(stage.unit, track, rect, daylight);
        // Neighbouring tiles share rounded edges, so no seam shows between them.
        final dst = Rect.fromLTRB(
          onScreen.left.roundToDouble(),
          onScreen.top.roundToDouble(),
          onScreen.right.roundToDouble(),
          onScreen.bottom.roundToDouble(),
        );
        canvas.drawImageRect(image, Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()), dst, paint);
      }
    }
  }

  Rect _tileRect(int col, int row) => Rect.fromLTRB(
    _bounds.left + col * _side,
    _bounds.top + row * _side,
    math.min(_bounds.left + (col + 1) * _side, _bounds.right),
    math.min(_bounds.top + (row + 1) * _side, _bounds.bottom),
  );

  void _sync(RallyStage stage, RallyTrack track, bool daylight) {
    if (_daylight == daylight && _unit == stage.unit && _dpr == devicePixelRatio && identical(_track, track)) return;
    keyRebuilds++;
    _disposeImages();
    _daylight = daylight;
    _unit = stage.unit;
    _dpr = devicePixelRatio;
    _track = track;
    final at = RallyStage.placed(stage.size, unit: stage.unit, origin: Offset.zero);
    final n = RallyRules.boardTiles.toDouble();
    final ink = math.max(_outlineUnits * stage.unit, 1.0) + 2;
    _bounds = Rect.fromLTRB(
      at.project(0, n).dx,
      at.project(0, 0).dy,
      at.project(n, 0).dx,
      at.project(n, n, -rallyBoardEdgeDepth).dy,
    ).inflate(ink);
    _side = (rallyClayTileLimit / devicePixelRatio).floorToDouble();
    _columns = (_bounds.width / _side).ceil();
  }

  Image _build(double unit, RallyTrack track, Rect rect, bool daylight) {
    final dpr = devicePixelRatio;
    final stage = RallyStage.placed(rect.size, unit: unit, origin: Offset.zero);
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder)
      ..scale(dpr, dpr)
      ..clipRect(Offset.zero & rect.size)
      ..translate(-rect.left, -rect.top);
    _paintGround(canvas, stage, track, daylight: daylight);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      math.min(rallyClayTileLimit, (rect.width * dpr).ceil()),
      math.min(rallyClayTileLimit, (rect.height * dpr).ceil()),
    );
    picture.dispose();
    buildCount++;
    return image;
  }

  void _disposeImages() {
    for (final image in _tiles.values) {
      image.dispose();
    }
    _tiles.clear();
  }

  /// Disposes every tile. The cache can be used again; it rebuilds on the next draw.
  void dispose() {
    _disposeImages();
    _daylight = null;
    _unit = null;
    _dpr = null;
    _track = null;
  }
}

Paint _fill(Color color) => Paint()..color = color;

void _quad(Path path, Offset a, Offset b, Offset c, Offset d) {
  path
    ..moveTo(a.dx, a.dy)
    ..lineTo(b.dx, b.dy)
    ..lineTo(c.dx, c.dy)
    ..lineTo(d.dx, d.dy)
    ..close();
}

/// The whole ground on [canvas] at the origin-zero [stage]: grass, rim, road, curbs, back to front.
void _paintGround(Canvas canvas, RallyStage stage, RallyTrack track, {required bool daylight}) {
  final ink = math.max(_outlineUnits * stage.unit, 1.0);
  _paintGrass(canvas, stage, daylight);
  _paintRim(canvas, stage, daylight, ink);
  final edges = rallyRoadEdgePoints(track);
  _paintRoad(canvas, stage, track, edges, daylight, ink);
  _paintCurbs(canvas, stage, track, edges, daylight);
}

void _paintGrass(Canvas canvas, RallyStage stage, bool daylight) {
  final shades = [for (var s = 0; s < 5; s++) Path()];
  for (var y = 0; y < RallyRules.boardTiles; y++) {
    for (var x = 0; x < RallyRules.boardTiles; x++) {
      _quad(
        shades[rallyV7GrassLevel(x, y) + 2],
        stage.project(x.toDouble(), y.toDouble()),
        stage.project(x + 1.0, y.toDouble()),
        stage.project(x + 1.0, y + 1.0),
        stage.project(x.toDouble(), y + 1.0),
      );
    }
  }
  for (var s = 0; s < 5; s++) {
    canvas.drawPath(shades[s], _fill(rallyV7GrassColor(s - 2, daylight: daylight)));
  }
}

/// The board's two near sides, a lit one and a shaded one, with an ink line round them.
void _paintRim(Canvas canvas, RallyStage stage, bool daylight, double ink) {
  final shades = ClayShades(rallyV7GrassColor(0, daylight: daylight), day: daylight);
  final n = RallyRules.boardTiles.toDouble();
  Offset up(double x, double y) => stage.project(x, y);
  Offset down(double x, double y) => stage.project(x, y, -rallyBoardEdgeDepth);
  final left = Path();
  _quad(left, up(0, n), up(n, n), down(n, n), down(0, n));
  final right = Path();
  _quad(right, up(n, n), up(n, 0), down(n, 0), down(n, n));
  canvas
    ..drawPath(left, _fill(shades.mid))
    ..drawPath(right, _fill(shades.dark));
  final line = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = ink
    ..strokeJoin = StrokeJoin.round
    ..color = ClayInk.color;
  canvas
    ..drawPath(left, line)
    ..drawPath(right, line);
}

void _paintRoad(Canvas canvas, RallyStage stage, RallyTrack track, RallyRoadEdges edges, bool daylight, double ink) {
  final base = daylight ? rallyV7RoadDay : rallyV7RoadNight;
  final shades = ClayShades(base, day: daylight);
  final n = edges.progress.length;
  final step = track.length / n;
  Offset up(Offset p) => stage.project(p.dx, p.dy);
  Offset down(Offset p) => stage.project(p.dx, p.dy, -_slabDepth);

  final leftFace = Path();
  final rightFace = Path();
  for (final side in [edges.left, edges.right]) {
    for (var i = 0; i < n; i++) {
      final a = side[i];
      final b = side[(i + 1) % n];
      final c = track.pointAt(edges.progress[i] + step / 2);
      final ox = (a.dx + b.dx) / 2 - c.dx;
      final oy = (a.dy + b.dy) / 2 - c.dy;
      if (ox + oy <= 0) continue;
      _quad(oy >= ox ? leftFace : rightFace, up(a), up(b), down(b), down(a));
    }
  }
  canvas
    ..drawPath(leftFace, _fill(shades.mid))
    ..drawPath(rightFace, _fill(shades.dark));

  final top = Path()..fillType = PathFillType.evenOdd;
  for (final side in [edges.left, edges.right]) {
    final first = up(side[0]);
    top.moveTo(first.dx, first.dy);
    for (var i = 1; i < n; i++) {
      final p = up(side[i]);
      top.lineTo(p.dx, p.dy);
    }
    top.close();
  }
  canvas.drawPath(top, _fill(base));
  // The bevel: a soft light band just inside the road's edge, clipped to the top.
  canvas
    ..save()
    ..clipPath(top)
    ..drawPath(
      top,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 2 * _bevelWidth * stage.tileWidth
        ..color = shades.hi.withValues(alpha: 0.75),
    )
    ..restore();
  canvas.drawPath(
    top,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = ink
      ..strokeJoin = StrokeJoin.round
      ..color = ClayInk.color,
  );

  final dashes = Path();
  for (var i = 0; i < n; i += _dashPeriodSteps) {
    final pts = <Offset>[];
    final back = <Offset>[];
    for (var k = 0; k <= _dashSteps; k++) {
      final p = (i + k) * step;
      final c = track.pointAt(p);
      final t = track.tangentAt(p);
      pts.add(up(Offset(c.dx + t.dy * _dashHalfWidth, c.dy - t.dx * _dashHalfWidth)));
      back.add(up(Offset(c.dx - t.dy * _dashHalfWidth, c.dy + t.dx * _dashHalfWidth)));
    }
    final all = [...pts, ...back.reversed];
    dashes.moveTo(all.first.dx, all.first.dy);
    for (final p in all.skip(1)) {
      dashes.lineTo(p.dx, p.dy);
    }
    dashes.close();
  }
  canvas.drawPath(dashes, _fill(ClayInk.warm.withValues(alpha: daylight ? 0.9 : 0.55)));
}

void _paintCurbs(Canvas canvas, RallyStage stage, RallyTrack track, RallyRoadEdges edges, bool daylight) {
  final n = edges.progress.length;
  final half = track.roadWidth / 2;
  final stripes = [for (var q = 0; q < _curbQuarters; q++) Path()];
  final white = Path();
  final inset = _curbWidth / half;
  Offset at(Offset p) => stage.project(p.dx, p.dy);
  Offset inner(Offset edge, Offset centre) =>
      Offset(edge.dx + (centre.dx - edge.dx) * inset, edge.dy + (centre.dy - edge.dy) * inset);
  final centres = [
    for (var i = 0; i < n; i++)
      Offset((edges.left[i].dx + edges.right[i].dx) / 2, (edges.left[i].dy + edges.right[i].dy) / 2),
  ];
  for (var i = 0; i < n; i++) {
    final j = (i + 1) % n;
    final quarter = math.min((edges.progress[i] / track.length * _curbQuarters).floor(), _curbQuarters - 1);
    final target = (i ~/ _curbStripeSteps).isEven ? stripes[quarter] : white;
    for (final side in [edges.left, edges.right]) {
      _quad(target, at(side[i]), at(side[j]), at(inner(side[j], centres[j])), at(inner(side[i], centres[i])));
    }
  }
  for (var q = 0; q < stripes.length; q++) {
    canvas.drawPath(stripes[q], _fill(rallyV7Stripes[q]));
  }
  canvas.drawPath(white, _fill(daylight ? rallyV7CurbDay : rallyV7CurbNight));
}
