/// The Wind-Up Rally phone's mini-map: the track's centerline as a thick light ribbon on a dark
/// rounded square, one dot per car in its player color, the own car's dot larger with an ink ring.
///
/// The square and ribbon are one cached image (built once for each size and pixel ratio); only the
/// dots are drawn live. Both halves are plain functions of a canvas so a test can count their paths.
library;

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/widgets.dart' hide Image;

import '../sim/rally_track.dart';

/// A dot's width on the map, in logical px. The floor for a mark a child reads is 6.
const rallyMiniDotPx = 8.0;

/// The own car's dot, larger, before its ink ring.
const rallyMiniOwnDotPx = 12.0;

/// How many points of the centerline the ribbon is drawn through.
const _ribbonSamples = 96;

/// One car on the map: where it is (tile coordinates), its color, and whether it is the own car.
typedef RallyMiniDot = ({Offset tile, Color color, bool own});

/// The centerline's box in tile units, kept for each track.
final _bounds = Expando<Rect>('rally mini-map bounds');

Rect _trackBounds(RallyTrack track) {
  final known = _bounds[track];
  if (known != null) return known;
  var box = Rect.zero;
  for (var i = 0; i < _ribbonSamples; i++) {
    final p = track.pointAt(track.length * i / _ribbonSamples);
    final at = Offset(p.dx, p.dy);
    box = i == 0 ? Rect.fromPoints(at, at) : box.expandToInclude(Rect.fromPoints(at, at));
  }
  return _bounds[track] = box;
}

/// The share of the square kept free around the ribbon, so the ribbon and the dots stay inside it.
const _marginShare = 0.14;

/// Maps a tile point to the square's px.
Offset _toMap(Size size, RallyTrack track, Offset tile) {
  final box = _trackBounds(track);
  final room = size.shortestSide * (1 - 2 * _marginShare);
  final scale = room / math.max(box.width, box.height);
  return Offset(size.width / 2, size.height / 2) + (tile - box.center) * scale;
}

/// The dark rounded square and the light ribbon: two draws, one of them a single path.
void paintRallyMiniMapBase(Canvas canvas, Size size, RallyTrack track, {required Color ink, required Color paper}) {
  final radius = Radius.circular(size.shortestSide * 0.16);
  canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, radius), Paint()..color = ink);
  final ribbon = Path();
  for (var i = 0; i < _ribbonSamples; i++) {
    final p = track.pointAt(track.length * i / _ribbonSamples);
    final at = _toMap(size, track, Offset(p.dx, p.dy));
    if (i == 0) {
      ribbon.moveTo(at.dx, at.dy);
    } else {
      ribbon.lineTo(at.dx, at.dy);
    }
  }
  ribbon.close();
  canvas.drawPath(
    ribbon,
    Paint()
      ..color = paper
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.shortestSide * 0.1
      ..strokeJoin = StrokeJoin.round,
  );
}

/// The cars' dots, the own car's last so it lies on top. Circles only, no paths.
void paintRallyMiniMapDots(Canvas canvas, Size size, RallyTrack track, List<RallyMiniDot> dots, {required Color ink}) {
  final ordered = [...dots.where((d) => !d.own), ...dots.where((d) => d.own)];
  for (final dot in ordered) {
    final at = _toMap(size, track, dot.tile);
    final width = dot.own ? rallyMiniOwnDotPx : rallyMiniDotPx;
    final ring = dot.own ? 2.5 : 1.0;
    canvas.drawCircle(at, width / 2 + ring, Paint()..color = ink);
    canvas.drawCircle(at, width / 2, Paint()..color = dot.color);
  }
}

/// The cached square and ribbon. [paint] builds the image the first time and again only when the
/// size, the pixel ratio or the track changes; [dispose] frees it.
class RallyMiniMapCache {
  Image? _image;
  ({Size size, double ratio, String track, int ink, int paper})? _key;
  int _builds = 0;

  /// How many times the image has been built.
  int get builds => _builds;

  /// Draws the cached square and ribbon at the canvas origin, then nothing else.
  void paint(
    Canvas canvas,
    Size size,
    RallyTrack track, {
    required Color ink,
    required Color paper,
    double pixelRatio = 1,
  }) {
    if (size.isEmpty) return;
    final key = (size: size, ratio: pixelRatio, track: track.id, ink: ink.toARGB32(), paper: paper.toARGB32());
    if (_image == null || _key != key) {
      final recorder = PictureRecorder();
      final c = Canvas(recorder)..scale(pixelRatio);
      paintRallyMiniMapBase(c, size, track, ink: ink, paper: paper);
      final picture = recorder.endRecording();
      final old = _image;
      _image = picture.toImageSync((size.width * pixelRatio).ceil(), (size.height * pixelRatio).ceil());
      picture.dispose();
      old?.dispose();
      _key = key;
      _builds++;
    }
    canvas
      ..save()
      ..scale(1 / pixelRatio)
      ..drawImage(_image!, Offset.zero, Paint())
      ..restore();
  }

  /// Frees the image; a later [paint] builds a new one.
  void dispose() {
    _image?.dispose();
    _image = null;
    _key = null;
  }
}

/// The mini-map as a widget of [side] by [side] logical px.
class RallyMiniMap extends StatefulWidget {
  const RallyMiniMap({
    super.key,
    required this.track,
    required this.dots,
    required this.side,
    required this.ink,
    required this.paper,
  });

  final RallyTrack track;
  final List<RallyMiniDot> dots;
  final double side;
  final Color ink;
  final Color paper;

  @override
  State<RallyMiniMap> createState() => _RallyMiniMapState();
}

class _RallyMiniMapState extends State<RallyMiniMap> {
  final _cache = RallyMiniMapCache();

  @override
  void dispose() {
    _cache.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ratio = View.maybeOf(context)?.devicePixelRatio ?? 1.0;
    return CustomPaint(size: Size.square(widget.side), painter: _MiniMapPainter(widget, _cache, ratio));
  }
}

class _MiniMapPainter extends CustomPainter {
  const _MiniMapPainter(this.map, this.cache, this.ratio);

  final RallyMiniMap map;
  final RallyMiniMapCache cache;
  final double ratio;

  @override
  void paint(Canvas canvas, Size size) {
    cache.paint(canvas, size, map.track, ink: map.ink, paper: map.paper, pixelRatio: ratio);
    paintRallyMiniMapDots(canvas, size, map.track, map.dots, ink: map.ink);
  }

  @override
  bool shouldRepaint(_MiniMapPainter oldDelegate) => true;
}
