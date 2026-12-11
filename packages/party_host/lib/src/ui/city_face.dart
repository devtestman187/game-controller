/// A player's face and the small status icons that replace names and words on the City Rush host screens.
///
/// The sizes follow docs/kid-readability.md: a face is at least 4% of the screen height on a TV and 28 logical px on a
/// phone; a status icon is at least 2.5% on a TV and 18 px on a phone.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:toy_look/toy_look.dart';

import '../city/art/city_character.dart';
import '../city/art/city_marks.dart' show cityBoltPath;
import 'host_frame.dart' show HostFrameInfo;

/// A screen shorter than this (logical px, the short side) is a phone; anything bigger is a TV or tablet.
const _phoneShortSide = 600.0;

const _tvFaceShare = 0.04;
const _tvIconShare = 0.025;
const _phoneFaceMin = 28.0;
const _phoneIconMin = 18.0;

bool _isPhone(Size screen) => screen.shortestSide < _phoneShortSide;

/// The smallest a face may be on a screen of [screen] logical px.
double cityFaceMinSize(Size screen) => _isPhone(screen) ? _phoneFaceMin : screen.height * _tvFaceShare;

/// The smallest a status icon may be on a screen of [screen] logical px.
double cityIconMinSize(Size screen) => _isPhone(screen) ? _phoneIconMin : screen.height * _tvIconShare;

/// The smallest a face may be, in the px of the layout [context] sits in. Inside the host frame (or the device-pixel
/// layout of the host phone) one layout px is [HostFrameInfo.scale] screen px, so the floor is worked out on the real
/// screen and divided back; outside a frame it is the plain floor.
double cityFaceFramePx(BuildContext context) => _floorInFrame(context, cityFaceMinSize);

/// The smallest a status icon may be, in the px of the layout [context] sits in (see [cityFaceFramePx]).
double cityIconFramePx(BuildContext context) => _floorInFrame(context, cityIconMinSize);

double _floorInFrame(BuildContext context, double Function(Size screen) floorOf) {
  final info = HostFrameInfo.maybeOf(context);
  if (info == null || info.scale <= 0) return floorOf(_screenOf(context));
  return floorOf(Size(info.frame.width * info.scale, info.frame.height * info.scale)) / info.scale;
}

Size _screenOf(BuildContext context) {
  final queried = MediaQuery.maybeSizeOf(context);
  if (queried != null) return queried;
  final view = View.of(context);
  return view.physicalSize / view.devicePixelRatio;
}

/// The head, ring and accessory take this share of the box, so they stay inside it: the seat ring (1.24 head radii, plus
/// half its stroke) is the widest part, and the accessory sits on the head. The head itself is then about 80% of the box.
const _faceFillShare = 1 / 1.26;

/// A player's character face, painted by seat, at [size] logical px (the floor for the screen when null).
///
/// It has no shadow and paints nothing outside its box. Screen readers and tests find it by [name].
class CityFace extends StatelessWidget {
  const CityFace({super.key, required this.seat, required this.name, this.size, this.color, this.absent = false});

  /// The player's seat (0 to 7).
  final int seat;

  /// The player's name: the semantics label only, never drawn.
  final String name;

  /// The side of the square box, or the floor for this screen when null.
  final double? size;

  /// The player's chosen color; the seat's own when null.
  final Color? color;

  /// A player who is away from the round is drawn faded.
  final bool absent;

  @override
  Widget build(BuildContext context) {
    final side = size ?? cityFaceMinSize(_screenOf(context));
    final look = ToyLookScope.maybeOf(context) ?? ToyLook.build(palette: ToyPalette.sunny, tv: false);
    return Semantics(
      label: name,
      container: true,
      child: ExcludeSemantics(
        child: SizedBox.square(
          dimension: side,
          child: CustomPaint(
            painter: _FacePainter(seat: seat, color: color, absent: absent, look: look),
          ),
        ),
      ),
    );
  }
}

class _FacePainter extends CustomPainter {
  const _FacePainter({required this.seat, required this.color, required this.absent, required this.look});

  final int seat;
  final Color? color;
  final bool absent;
  final ToyLook look;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final radius = size.shortestSide / 2 * _faceFillShare;
    final centre = size.center(Offset.zero);
    paintCityCharacter(
      canvas,
      foot: centre.translate(0, radius * cityHeadRaiseShare),
      headRadius: radius,
      seat: seat,
      look: look,
      absent: absent,
      color: color,
      shadow: false,
    );
  }

  @override
  bool shouldRepaint(_FacePainter old) =>
      old.seat != seat || old.color != color || old.absent != absent || old.look != look;
}

/// The five status icons: a star (tiles to go), an hourglass (still choosing), a check (locked in), a tile and a bolt.
enum CityStatusIconKind { star, hourglass, check, tile, bolt }

/// The check's green, the one the rail already uses for a locked-in player.
const cityCheckGreen = Color(0xFF2E9E4F);

/// The fill of [kind]. Each fill has at least 4.5:1 against the ink outline, which separates it from any background.
Color cityStatusIconFill(CityStatusIconKind kind) => switch (kind) {
  CityStatusIconKind.star => CityPalette.gold,
  CityStatusIconKind.hourglass => CityPalette.warn,
  CityStatusIconKind.check => cityCheckGreen,
  CityStatusIconKind.tile => CityPalette.lavender,
  CityStatusIconKind.bolt => CityPalette.gold,
};

/// One status icon at [size] logical px (the icon floor for the screen when null), with an ink outline. [label] is its
/// semantics label; with none it is left out of the semantics tree.
class CityStatusIcon extends StatelessWidget {
  const CityStatusIcon({super.key, required this.kind, this.size, this.label});

  final CityStatusIconKind kind;
  final double? size;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final side = size ?? cityIconMinSize(_screenOf(context));
    final icon = SizedBox.square(
      dimension: side,
      child: CustomPaint(painter: _IconPainter(kind)),
    );
    if (label == null) return ExcludeSemantics(child: icon);
    return Semantics(
      label: label,
      container: true,
      child: ExcludeSemantics(child: icon),
    );
  }
}

class _IconPainter extends CustomPainter {
  const _IconPainter(this.kind);

  final CityStatusIconKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final width = math.max(s * 0.08, 1.0);
    final inset = width / 2;
    Offset at(double x, double y) => Offset(x * s, y * s);
    final fill = Paint()..color = cityStatusIconFill(kind);
    final line = Paint()
      ..color = CityPalette.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    switch (kind) {
      case CityStatusIconKind.star:
        final centre = at(0.5, 0.54);
        final outer = s * 0.5 - inset;
        final path = Path();
        for (var i = 0; i < 10; i++) {
          final r = i.isEven ? outer : outer * 0.45;
          final angle = -math.pi / 2 + i * math.pi / 5;
          final p = centre + Offset(math.cos(angle), math.sin(angle)) * r;
          i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
        }
        path.close();
        canvas.drawPath(path, fill);
        canvas.drawPath(path, line);
      case CityStatusIconKind.hourglass:
        final path = Path()
          ..moveTo(at(0.2, 0.1).dx, at(0.2, 0.1).dy)
          ..lineTo(at(0.8, 0.1).dx, at(0.8, 0.1).dy)
          ..lineTo(at(0.54, 0.5).dx, at(0.54, 0.5).dy)
          ..lineTo(at(0.8, 0.9).dx, at(0.8, 0.9).dy)
          ..lineTo(at(0.2, 0.9).dx, at(0.2, 0.9).dy)
          ..lineTo(at(0.46, 0.5).dx, at(0.46, 0.5).dy)
          ..close();
        canvas.drawPath(path, fill);
        canvas.drawPath(path, line);
      case CityStatusIconKind.check:
        final centre = at(0.5, 0.5);
        canvas.drawCircle(centre, s / 2 - inset, fill);
        canvas.drawCircle(centre, s / 2 - inset, line);
        final tick = Path()
          ..moveTo(at(0.28, 0.52).dx, at(0.28, 0.52).dy)
          ..lineTo(at(0.44, 0.68).dx, at(0.44, 0.68).dy)
          ..lineTo(at(0.74, 0.34).dx, at(0.74, 0.34).dy);
        canvas.drawPath(tick, line..strokeWidth = width * 1.4);
      case CityStatusIconKind.tile:
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.1, s * 0.1, s * 0.8, s * 0.8).deflate(inset),
          Radius.circular(s * 0.14),
        );
        canvas.drawRRect(rect, fill);
        canvas.drawRRect(rect, line);
      case CityStatusIconKind.bolt:
        final path = cityBoltPath(at(0.5, 0.5), s * 0.94);
        canvas.drawPath(path, fill);
        canvas.drawPath(path, line);
    }
  }

  @override
  bool shouldRepaint(_IconPainter old) => old.kind != kind;
}

/// A right-pointing arrow with an ink outline, between the picker's face and the bridge. [size] defaults to the icon floor.
class CityArrowIcon extends StatelessWidget {
  const CityArrowIcon({super.key, this.size});

  final double? size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size ?? cityIconMinSize(_screenOf(context)),
      child: const CustomPaint(painter: _ArrowPainter()),
    ),
  );
}

class _ArrowPainter extends CustomPainter {
  const _ArrowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    Offset at(double x, double y) => Offset(x * s, y * s);
    final path = Path()
      ..moveTo(at(0.08, 0.36).dx, at(0.08, 0.36).dy)
      ..lineTo(at(0.54, 0.36).dx, at(0.54, 0.36).dy)
      ..lineTo(at(0.54, 0.12).dx, at(0.54, 0.12).dy)
      ..lineTo(at(0.94, 0.5).dx, at(0.94, 0.5).dy)
      ..lineTo(at(0.54, 0.88).dx, at(0.54, 0.88).dy)
      ..lineTo(at(0.54, 0.64).dx, at(0.54, 0.64).dy)
      ..lineTo(at(0.08, 0.64).dx, at(0.08, 0.64).dy)
      ..close();
    canvas.drawPath(path, Paint()..color = CityPalette.gold);
    canvas.drawPath(
      path,
      Paint()
        ..color = CityPalette.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(s * 0.08, 1.0)
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_ArrowPainter old) => false;
}

/// A bridge with a red x over it: the gate that closes a road. The x is the city palette's red with an ink outline, so
/// it keeps 4.5:1 against the ink. [size] defaults to the icon floor; [label] is the semantics label (none: left out).
class CityClosedBridgeIcon extends StatelessWidget {
  const CityClosedBridgeIcon({super.key, this.size, this.label});

  final double? size;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final icon = SizedBox.square(
      dimension: size ?? cityIconMinSize(_screenOf(context)),
      child: const CustomPaint(painter: _ClosedBridgePainter()),
    );
    if (label == null) return ExcludeSemantics(child: icon);
    return Semantics(
      label: label,
      container: true,
      child: ExcludeSemantics(child: icon),
    );
  }
}

class _ClosedBridgePainter extends CustomPainter {
  const _ClosedBridgePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final width = math.max(s * 0.07, 1.0);
    Offset at(double x, double y) => Offset(x * s, y * s);
    final line = Paint()
      ..color = CityPalette.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    // The deck: a plank with an arch under it.
    final deck = RRect.fromRectAndRadius(Rect.fromPoints(at(0.06, 0.52), at(0.94, 0.7)), Radius.circular(s * 0.06));
    final arch = Path()
      ..moveTo(at(0.18, 0.7).dx, at(0.18, 0.7).dy)
      ..quadraticBezierTo(at(0.5, 0.4).dx, at(0.5, 0.4).dy, at(0.82, 0.7).dx, at(0.82, 0.7).dy)
      ..close();
    canvas.drawPath(arch, Paint()..color = CityPalette.wood);
    canvas.drawPath(arch, line);
    canvas.drawRRect(deck, Paint()..color = CityPalette.tan);
    canvas.drawRRect(deck, line);
    // The red x on top, with an ink edge: two strokes, the ink one wider.
    final a = at(0.22, 0.06);
    final b = at(0.78, 0.62);
    final c = at(0.78, 0.06);
    final d = at(0.22, 0.62);
    Paint stroke(Color color, double w) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(a, b, stroke(CityPalette.ink, s * 0.26));
    canvas.drawLine(c, d, stroke(CityPalette.ink, s * 0.26));
    canvas.drawLine(a, b, stroke(CityPalette.bad, s * 0.15));
    canvas.drawLine(c, d, stroke(CityPalette.bad, s * 0.15));
  }

  @override
  bool shouldRepaint(_ClosedBridgePainter old) => false;
}
