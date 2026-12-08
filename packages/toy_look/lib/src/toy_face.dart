import 'dart:ui' show Canvas, Color, Offset, Paint, PaintingStyle, Path, Rect, StrokeCap, StrokeJoin;

import 'toy_colors.dart';

/// Which face a toy shows (design 5a).
enum ToyFace {
  /// A soft smile, eyes open: standing, walking, carrying with a teammate.
  smile,

  /// Eyes screwed shut and a gritted mouth: shoving, dragging or turning a
  /// piece, or holding a big one alone.
  effort,

  /// A wide open mouth and a waving hand: calling a teammate to a big piece.
  call,

  /// Eyes shut and a flat mouth: a wrong drop, or a round lost.
  oops,

  /// Eyes shut and a wide grin: a right drop, or a round won.
  happy,

  /// Eyes shut and a soft smile for a moment: a standing worker's blink.
  blink,
}

/// How thick a thin mark of a face is against the look's ink: the edge of the
/// open mouth, which an outline's own width would swamp.
const _thinInkShare = 0.75;

/// The face's shares of the body's radius: where and how big its eyes are, its
/// pupil and how far it looks, where its mouth is and how wide.
const _eyeOffsetShare = 0.34;
const _eyeRiseShare = -0.3;
const _eyeWideShare = 0.19;
const _eyeTallShare = 0.25;
const _pupilShare = 0.1;
const _pupilLookShare = 0.07;
const _mouthRiseShare = 0.12;
const _mouthWideShare = 0.2;

/// Draws [face] (design 5a) on [canvas] about [centre], for a head [radius]
/// across, its features' strokes [ink] thick and its colours [colours]. The
/// pupils look [look]'s way, a unit vector at most. Eyes are open with a pupil,
/// screwed shut in effort, shut in a grin, or shut and flat, with a mouth to
/// match.
void paintToyFace(
  Canvas canvas,
  ToyFace face,
  Offset centre,
  double radius,
  double ink,
  ToyColors colours, {
  Offset look = Offset.zero,
}) {
  final parts = _Face(radius, ink, look, colours);
  canvas
    ..save()
    ..translate(centre.dx, centre.dy);
  switch (face) {
    case ToyFace.smile:
      _smile(canvas, parts, open: true);
    case ToyFace.blink:
      _smile(canvas, parts, open: false);
    case ToyFace.effort:
      _effort(canvas, parts);
    case ToyFace.call:
      _call(canvas, parts);
    case ToyFace.oops:
      _oops(canvas, parts);
    case ToyFace.happy:
      _happy(canvas, parts);
  }
  canvas.restore();
}

/// What a face is drawn from: where its eyes are, how wide and how low its
/// mouth is, the stroke width, and the look it gives.
final class _Face {
  _Face(this.radius, this.ink, this.look, this.colours)
    : eyes = [
        const Offset(-_eyeOffsetShare, _eyeRiseShare) * radius,
        const Offset(_eyeOffsetShare, _eyeRiseShare) * radius,
      ],
      mouth = radius * _mouthRiseShare,
      wide = radius * _mouthWideShare;

  final double radius;
  final double ink;
  final Offset look;
  final ToyColors colours;

  /// The two eyes' middles, its left then its right.
  final List<Offset> eyes;

  /// How far the mouth sits below the middle, and how wide its features are.
  final double mouth;
  final double wide;
}

/// A soft smile, its eyes open ([open]) or shut in a blink.
void _smile(Canvas canvas, _Face face, {required bool open}) {
  for (final eye in face.eyes) {
    if (open) {
      _eye(canvas, eye, face.radius, face.look, face.colours);
    } else {
      final shut = [Offset(eye.dx - face.wide, eye.dy), Offset(eye.dx + face.wide, eye.dy)];
      _line(canvas, shut, face.ink, face.colours.ink);
    }
  }
  _curve(
    canvas,
    Offset(-face.wide, face.mouth),
    Offset(0, face.mouth * 2.3),
    Offset(face.wide, face.mouth),
    face.ink,
    face.colours.ink,
  );
}

/// Eyes screwed shut and a flat mouth.
void _effort(Canvas canvas, _Face face) {
  final (left, right) = (face.eyes.first, face.eyes.last);
  final w = face.wide;
  final ink = face.colours.ink;
  _line(
    canvas,
    [Offset(left.dx - w, left.dy - w), Offset(left.dx + w, left.dy), Offset(left.dx - w, left.dy + w)],
    face.ink,
    ink,
  );
  _line(
    canvas,
    [Offset(right.dx + w, right.dy - w), Offset(right.dx - w, right.dy), Offset(right.dx + w, right.dy + w)],
    face.ink,
    ink,
  );
  _line(canvas, [Offset(-w, face.mouth), Offset(w, face.mouth)], face.ink, ink);
}

/// Eyes open and a mouth open wide, calling.
void _call(Canvas canvas, _Face face) {
  for (final eye in face.eyes) {
    _eye(canvas, eye, face.radius, face.look, face.colours);
  }
  final mouth = Rect.fromCenter(center: Offset(0, face.mouth * 1.6), width: face.wide * 1.3, height: face.wide * 1.6);
  canvas
    ..drawOval(mouth, Paint()..color = face.colours.paper)
    ..drawOval(mouth, _stroke(face.ink * _thinInkShare, face.colours.ink));
}

/// Eyes shut in a wince, curved down, and a small flat mouth.
void _oops(Canvas canvas, _Face face) {
  for (final eye in face.eyes) {
    final from = Offset(eye.dx - face.wide, eye.dy);
    final to = Offset(eye.dx + face.wide, eye.dy);
    _curve(canvas, from, Offset(eye.dx, eye.dy + face.wide), to, face.ink, face.colours.ink);
  }
  final brow = [Offset(-face.wide * 0.7, face.mouth * 1.5), Offset(face.wide * 0.7, face.mouth * 1.5)];
  _line(canvas, brow, face.ink, face.colours.ink);
}

/// Eyes shut in a happy curve and a wide grin.
void _happy(Canvas canvas, _Face face) {
  for (final eye in face.eyes) {
    final shut = [
      Offset(eye.dx - face.wide, eye.dy + face.wide),
      Offset(eye.dx, eye.dy - face.wide),
      Offset(eye.dx + face.wide, eye.dy + face.wide),
    ];
    _line(canvas, shut, face.ink, face.colours.ink);
  }
  _curve(
    canvas,
    Offset(-face.wide * 1.4, face.mouth * 0.5),
    Offset(0, face.mouth * 3),
    Offset(face.wide * 1.4, face.mouth * 0.5),
    face.ink,
    face.colours.ink,
  );
}

/// An eye: the look's paper with an ink pupil looking [look]'s way.
void _eye(Canvas canvas, Offset at, double radius, Offset look, ToyColors colours) {
  final wide = radius * _eyeWideShare;
  final tall = radius * _eyeTallShare;
  final pupil = look.distance > 1 ? look / look.distance : look;
  canvas
    ..drawOval(Rect.fromCenter(center: at, width: wide * 2, height: tall * 2), Paint()..color = colours.paper)
    ..drawCircle(at + pupil * radius * _pupilLookShare, radius * _pupilShare, Paint()..color = colours.ink);
}

/// A stroke of [width] in [colour], its ends and corners round.
Paint _stroke(double width, Color colour) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..strokeWidth = width
  ..color = colour;

/// A polyline of [width] in [colour] through [points].
void _line(Canvas canvas, List<Offset> points, double width, Color colour) {
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  for (final point in points.skip(1)) {
    path.lineTo(point.dx, point.dy);
  }
  canvas.drawPath(path, _stroke(width, colour));
}

/// A curve of [width] in [colour] from [from] to [to], bent through [control].
void _curve(Canvas canvas, Offset from, Offset control, Offset to, double width, Color colour) {
  final path = Path()
    ..moveTo(from.dx, from.dy)
    ..quadraticBezierTo(control.dx, control.dy, to.dx, to.dy);
  canvas.drawPath(path, _stroke(width, colour));
}
