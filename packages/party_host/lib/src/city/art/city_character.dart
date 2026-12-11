import 'dart:math' as math;
import 'dart:ui' show Canvas, Color, Offset, Paint, PaintingStyle, Path, Rect, StrokeCap;

import 'package:flutter/painting.dart' show FontWeight, TextDirection, TextPainter, TextSpan;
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

/// The smallest the badge digit may be on the physical screen, in pixels: below this a phone-host digit
/// cannot be read from the couch.
const cityBadgeMinFontPhysicalPx = 12.0;

/// When the digit is grown to its physical minimum, the disc's radius is this share of the font size: the
/// digit is about 0.6 em wide and 0.73 em tall, so it still fits, and the disc covers less of the face than a
/// radius equal to the font size would.
const cityBadgeGrownRadiusShare = 0.6;

/// The badge digit's font size in canvas units for a head of [headRadius]: its share of the head, but at
/// least [cityBadgeMinFontPhysicalPx] physical pixels when [pixelRatio] (physical per logical pixel) is known.
/// Without a [pixelRatio] the share alone applies.
double cityBadgeFontPx({required double headRadius, double? pixelRatio}) {
  final share = headRadius * cityBadgeRadiusShare;
  if (pixelRatio == null) return share;
  return math.max(share, cityBadgeMinFontPhysicalPx / pixelRatio);
}

/// The badge disc's bounds for a head centered on [headCentre]: at the head's bottom-right, with a radius of
/// its share of the head, or [cityBadgeGrownRadiusShare] of a grown digit when that is larger.
Rect cityBadgeRect({required Offset headCentre, required double headRadius, double? pixelRatio}) {
  final center = headCentre + Offset(headRadius, headRadius) * cityBadgeOffsetShare;
  final font = cityBadgeFontPx(headRadius: headRadius, pixelRatio: pixelRatio);
  final radius = math.max(headRadius * cityBadgeRadiusShare, font * cityBadgeGrownRadiusShare);
  return Rect.fromCircle(center: center, radius: radius);
}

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
/// and the seat's number badge. [headRadius] is in canvas units. An [absent] player's body is mixed toward
/// the board colour. With a [pixelRatio] the badge digit is kept at least 12 physical pixels. A [color] is the
/// player's chosen color and replaces the seat's own; the ring, accessory and badge stay by seat. The head
/// wears [face] and, with the ring, accessory and badge, sits [bob] canvas units lower (negative is higher); the
/// shadow stays on the ground; with [shadow] false there is none.
void paintCityCharacter(
  Canvas canvas, {
  required Offset foot,
  required double headRadius,
  required int seat,
  required ToyLook look,
  bool absent = false,
  double? pixelRatio,
  Color? color,
  ToyFace face = ToyFace.smile,
  double bob = 0,
  bool shadow = true,
}) {
  final headCentre = foot.translate(0, -headRadius * cityHeadRaiseShare + bob);
  final own = color ?? cityPlayerColour(seat);
  final body = absent ? cityMix(own, CityPalette.board, cityAbsentMixShare) : own;
  if (shadow) _paintShadow(canvas, foot, headRadius);
  _paintRing(canvas, headCentre, headRadius, cityRingFor(seat), look);
  _paintHead(canvas, headCentre, headRadius, body, look);
  paintToyFace(canvas, face, headCentre, headRadius, look.sizes.outlineWidth, look.colors);
  final accessory = ToyAccessory.values[seat % ToyAccessory.values.length];
  paintAccessory(canvas, accessory, headCentre, headRadius, body, look);
  _paintBadge(canvas, headCentre, headRadius, seat, look, pixelRatio);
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

/// The seat number (seat + 1) on a small paper disc at the head's bottom-right, on every seat, so each player
/// can be read by number as well as by colour.
void _paintBadge(Canvas canvas, Offset headCentre, double headRadius, int seat, ToyLook look, double? pixelRatio) {
  final bounds = cityBadgeRect(headCentre: headCentre, headRadius: headRadius, pixelRatio: pixelRatio);
  final centre = bounds.center;
  final disc = Path()..addOval(bounds);
  final style = ToyShapeStyle(ink: look.colors.ink, outlineWidth: look.sizes.outlineWidth);
  toyShape(canvas, disc, look.colors.paper, style, shade: look.shade);
  final number = TextPainter(
    text: TextSpan(
      text: '${seat + 1}',
      style: ToyType.frame.body.copyWith(
        color: look.colors.ink,
        fontSize: cityBadgeFontPx(headRadius: headRadius, pixelRatio: pixelRatio),
        fontWeight: FontWeight.w700,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  number.paint(canvas, centre - Offset(number.width / 2, number.height / 2));
  number.dispose();
}
