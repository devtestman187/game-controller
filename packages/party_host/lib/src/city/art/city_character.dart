import 'dart:math' as math;
import 'dart:ui'
    show BlendMode, Canvas, Color, ColorFilter, FilterQuality, Offset, Paint, PaintingStyle, Path, Rect, StrokeCap;

import 'package:flutter/painting.dart' show FontWeight, TextDirection, TextPainter, TextSpan;
import 'package:protocol/protocol.dart' show PlayerCharacter, playerColors;
import 'package:toy_look/toy_look.dart';

import 'city_pawn_sprites.dart';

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
/// shadow stays on the ground; with [shadow] false there is none. With [badge] false the number badge is not painted
/// (the default paints it, as 2D always has).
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
  CityPawnSprites? pawns,
  double nightMix = 0,
  double? minHeadRadius,
  bool badge = true,
}) {
  if (pawns != null) {
    final slot = _pawnSlot(seat, color);
    if (pawns.spriteFor('body_${pawns.colors[slot]}', daylight: true) != null) {
      _paintPawn(
        canvas,
        pawns: pawns,
        slot: slot,
        foot: foot,
        headRadius: headRadius,
        seat: seat,
        look: look,
        absent: absent,
        pixelRatio: pixelRatio,
        face: face,
        bob: bob,
        shadow: shadow,
        nightMix: nightMix,
        minHeadRadius: minHeadRadius,
        badge: badge,
      );
      return;
    }
  }
  final headCentre = foot.translate(0, -headRadius * cityHeadRaiseShare + bob);
  final own = color ?? cityPlayerColour(seat);
  final body = absent ? cityMix(own, CityPalette.board, cityAbsentMixShare) : own;
  if (shadow) _paintShadow(canvas, foot, headRadius);
  _paintRing(canvas, headCentre, headRadius, cityRingFor(seat), look);
  _paintHead(canvas, headCentre, headRadius, body, look);
  paintToyFace(canvas, face, headCentre, headRadius, look.sizes.outlineWidth, look.colors);
  final accessory = ToyAccessory.values[seat % ToyAccessory.values.length];
  paintAccessory(canvas, accessory, headCentre, headRadius, body, look);
  if (badge) _paintBadge(canvas, headCentre, headRadius, seat, look, pixelRatio);
}

/// The pawn body's head is this many pixels in radius on the sprite canvas at [cityPawnManifestTilePx] (the body crop is
/// 126 px across and its top is the head's top). A set decoded at another tile width has this times its tile width over
/// [cityPawnManifestTilePx] px in radius.
const cityPawnHeadRadiusPx = 63.0;

/// The accessory is drawn this much larger, about its own center, when the head is at the readability floor, and the
/// boost fades out as the head grows to [cityPawnBoostEndShare] times the floor.
const cityPawnFloorAccessoryScale = 1.3;
const cityPawnBoostEndShare = 1.5;

/// The color slot (0 to 5) of the body sprite: the slot whose protocol color is [color], else the seat's.
int _pawnSlot(int seat, Color? color) {
  if (color != null) {
    final found = playerColors.indexWhere((c) => Color(c) == color);
    if (found >= 0) return found;
  }
  return seat % playerColors.length;
}

/// How much larger the accessory is drawn for a head of [headRadius] against the floor [minHeadRadius].
double _accessoryScale(double headRadius, double? minHeadRadius) {
  if (minHeadRadius == null || minHeadRadius <= 0) return 1;
  final t = ((headRadius / minHeadRadius - 1) / (cityPawnBoostEndShare - 1)).clamp(0.0, 1.0);
  return cityPawnFloorAccessoryScale - (cityPawnFloorAccessoryScale - 1) * t;
}

/// The sprite name of [face]: the map shows the smile, the blink, the cheer and the oops; the effort and call faces are
/// not drawn on the map and show the smile.
String _pawnFace(ToyFace face) => switch (face) {
  ToyFace.blink => 'blink',
  ToyFace.happy => 'happy',
  ToyFace.oops => 'oops',
  ToyFace.smile || ToyFace.effort || ToyFace.call => 'smile',
};

/// The Toy Pawn sprite path: shadow, body, face, accessory and (at night) lantern from [pawns], the day set whole with the
/// night set over it at [nightMix]; the ring and badge as the code character draws them, on the sprite's head.
void _paintPawn(
  Canvas canvas, {
  required CityPawnSprites pawns,
  required int slot,
  required Offset foot,
  required double headRadius,
  required int seat,
  required ToyLook look,
  required bool absent,
  required double? pixelRatio,
  required ToyFace face,
  required double bob,
  required bool shadow,
  required double nightMix,
  required double? minHeadRadius,
  required bool badge,
}) {
  // The head's radius in this set's sprite pixels: the 256 px figure scaled to the set's tile width.
  final headPx = cityPawnHeadRadiusPx * pawns.tilePx / cityPawnManifestTilePx;
  final scale = headRadius / headPx;
  final colour = pawns.colors[slot];
  final accessory = pawns.accessories[seat % pawns.accessories.length];
  final accessoryKey = accessory == 'ears' ? 'acc_ears_$colour' : 'acc_$accessory';
  final faceKey = 'face_${absent ? 'oops' : _pawnFace(face)}';
  final grow = _accessoryScale(headRadius, minHeadRadius);
  final bodyTop = pawns.spriteFor('body_$colour', daylight: true)!.rect.top;
  final headCentre = foot + Offset(0, (bodyTop + headPx - pawns.anchor.dy) * scale + bob);
  final board = absent
      ? ColorFilter.mode(CityPalette.board.withValues(alpha: cityAbsentMixShare), BlendMode.srcATop)
      : null;

  void draw(String key, bool daylight, double opacity, {bool moves = true, double grow = 1, ColorFilter? filter}) {
    final sprite = pawns.spriteFor(key, daylight: daylight);
    if (sprite == null || opacity <= 0) return;
    var dst = Rect.fromLTWH(
      foot.dx + (sprite.rect.left - pawns.anchor.dx) * scale,
      foot.dy + (sprite.rect.top - pawns.anchor.dy) * scale + (moves ? bob : 0),
      sprite.rect.width * scale,
      sprite.rect.height * scale,
    );
    if (grow != 1) dst = Rect.fromCenter(center: dst.center, width: dst.width * grow, height: dst.height * grow);
    final image = sprite.image;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      dst,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..colorFilter = filter
        ..color = Color.fromRGBO(0, 0, 0, opacity.clamp(0.0, 1.0)),
    );
  }

  void drawSet(bool daylight, double opacity) {
    if (shadow) draw('shadow', daylight, opacity, moves: false);
    draw('body_$colour', daylight, opacity, filter: board);
    draw(faceKey, daylight, opacity);
    draw(accessoryKey, daylight, opacity, grow: grow, filter: board);
    draw('lantern', daylight, opacity, filter: board);
  }

  _paintRing(canvas, headCentre, headRadius, cityRingFor(seat), look);
  final mix = nightMix.clamp(0.0, 1.0);
  if (mix < 1) drawSet(true, 1);
  if (mix > 0) drawSet(false, mix);
  if (badge) _paintBadge(canvas, headCentre, headRadius, seat, look, pixelRatio);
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
