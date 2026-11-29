import 'dart:ui' show Canvas, Color, Offset, Paint, PaintingStyle, Path, Rect, StrokeCap;

import 'package:flutter/painting.dart' show FontWeight, TextDirection, TextPainter, TextSpan, TextStyle;
import 'package:protocol/protocol.dart' show PlayerCharacter;
import 'package:toy_look/toy_look.dart';

/// The head's centre sits this many head radii above the tile centre it stands on (27 of 30 units).
const cityHeadRaiseShare = 0.9;

/// The seat ring's radius, in head radii, around the head (spec (d): ring r*1.24).
const cityRingRadiusShare = 1.24;

/// The top highlight covers this share of the head's height, and is lightened by [cityHighlightShare].
const cityHighlightBandShare = 0.3;
const cityHighlightShare = 0.3;

/// The bottom shade starts at this share of the head's height, and is darkened by [cityShadeShare]. The
/// spec gives the band's start but not its strength; a quarter keeps it under the base colour.
const cityShadeBandShare = 0.75;
const cityShadeShare = 0.25;

/// The shadow under the foot is this many head radii wide and tall, in the spec's sticker shadow colour
/// (rgba 10,6,30 at 40%).
const cityShadowWidthShare = 1.8;
const cityShadowHeightShare = 0.6;

/// A dotted ring's dot is this many outline widths long (round caps make it a dot), with this many outline
/// widths of gap after it.
const cityDotLengthShare = 0.1;
const cityDotGapShare = 2.0;

/// The number badge sits this many head radii out from the head's centre on both axes (bottom-right), and
/// is this many head radii across in radius.
const cityBadgeOffsetShare = 0.8;
const cityBadgeRadiusShare = 0.4;

/// A character absent from the round is drawn with its body colour mixed this far toward the board colour
/// (the spec's 60%).
const cityAbsentMixShare = 0.6;

/// Which ring a seat wears: none for the first six players, dashed for the seventh and dotted for the
/// eighth.
enum CityRing { none, dashed, dotted }

/// The ring for [seat] (0 to 7): seats below the six colour slots have none, seat 6 is dashed, and seat 7
/// (and any later seat) is dotted, so players 7 and 8 read apart from players 1 and 2.
CityRing cityRingFor(int seat) {
  if (seat < PlayerCharacter.lastSlot) return CityRing.none;
  if (seat == PlayerCharacter.lastSlot) return CityRing.dashed;
  return CityRing.dotted;
}

/// Paints the player's own character on the tile centre [foot]: a shadow, the seat's ring from seat 6, a
/// toy head in the player's colour with three bands of shading and an ink outline, the seat's accessory,
/// and from seat 6 a number badge. [headRadius] is in canvas units. An [absent] player's body is mixed toward
/// the board colour.
void paintCityCharacter(
  Canvas canvas, {
  required Offset foot,
  required double headRadius,
  required int seat,
  required ToyLook look,
  bool absent = false,
}) {
  final headCentre = foot.translate(0, -headRadius * cityHeadRaiseShare);
  final own = cityPlayerColour(seat);
  final body = absent ? cityMix(own, CityPalette.board, cityAbsentMixShare) : own;
  _paintShadow(canvas, foot, headRadius);
  _paintRing(canvas, headCentre, headRadius, cityRingFor(seat), look);
  _paintHead(canvas, headCentre, headRadius, body, look);
  final accessory = ToyAccessory.values[seat % ToyAccessory.values.length];
  paintAccessory(canvas, accessory, headCentre, headRadius, body, look);
  if (seat >= PlayerCharacter.lastSlot) _paintBadge(canvas, headCentre, headRadius, seat, look);
}

void _paintShadow(Canvas canvas, Offset foot, double headRadius) {
  final shadow = Rect.fromCenter(
    center: foot,
    width: headRadius * cityShadowWidthShare,
    height: headRadius * cityShadowHeightShare,
  );
  canvas.drawOval(shadow, Paint()..color = CityPalette.shadow);
}

void _paintRing(Canvas canvas, Offset centre, double headRadius, CityRing ring, ToyLook look) {
  if (ring == CityRing.none) return;
  final path = Path()..addOval(Rect.fromCircle(center: centre, radius: headRadius * cityRingRadiusShare));
  final outline = look.sizes.outlineWidth;
  final paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = outline
    ..color = look.colors.ink;
  if (ring == CityRing.dashed) {
    paintDashedEdge(canvas, path, paint);
    return;
  }
  paint.strokeCap = StrokeCap.round;
  paintDashedEdge(canvas, path, paint, on: outline * cityDotLengthShare, off: outline * cityDotGapShare);
}

/// The head: the body colour, then the top highlight and the bottom shade clipped to the head, then the
/// ink outline on top so the bands stay inside it.
void _paintHead(Canvas canvas, Offset centre, double headRadius, Color colour, ToyLook look) {
  final head = Path()..addOval(Rect.fromCircle(center: centre, radius: headRadius));
  final diameter = headRadius * 2;
  final top = centre.dy - headRadius;
  canvas.drawPath(head, Paint()..color = colour);
  canvas.save();
  canvas.clipPath(head);
  canvas.drawRect(
    Rect.fromLTRB(centre.dx - headRadius, top, centre.dx + headRadius, top + diameter * cityHighlightBandShare),
    Paint()..color = cityLighten(colour, cityHighlightShare),
  );
  canvas.drawRect(
    Rect.fromLTRB(
      centre.dx - headRadius,
      top + diameter * cityShadeBandShare,
      centre.dx + headRadius,
      centre.dy + headRadius,
    ),
    Paint()..color = cityDarken(colour, cityShadeShare),
  );
  canvas.restore();
  canvas.drawPath(
    head,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = look.sizes.outlineWidth
      ..color = look.colors.ink,
  );
}

/// The seat number on a small paper disc at the head's bottom-right, so players 7 and 8 can be told apart
/// by number as well as by the ring.
void _paintBadge(Canvas canvas, Offset headCentre, double headRadius, int seat, ToyLook look) {
  final centre = headCentre + Offset(headRadius, headRadius) * cityBadgeOffsetShare;
  final radius = headRadius * cityBadgeRadiusShare;
  final disc = Path()..addOval(Rect.fromCircle(center: centre, radius: radius));
  final style = ToyShapeStyle(ink: look.colors.ink, outlineWidth: look.sizes.outlineWidth);
  toyShape(canvas, disc, look.colors.paper, style, shade: look.shade);
  final number = TextPainter(
    text: TextSpan(
      text: '${seat + 1}',
      style: TextStyle(color: look.colors.ink, fontSize: radius, fontWeight: FontWeight.w700),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  number.paint(canvas, centre - Offset(number.width / 2, number.height / 2));
  number.dispose();
}
