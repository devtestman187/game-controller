/// The City Rush gate: one broken bridge on a road tile, and the marker pill that names it (M17 map3 g2).
///
/// The closed bridge is a water tile with four of its six planks and a red "!" sign on a pole; the
/// open bridge has all six planks, paper rails on posts and a green pennant. The marker is a pill
/// above the tile, pushed outward from the board's centre line so it clears the Plaza and the
/// tokens, with a tail down to the tile.
///
/// Nothing imports this file yet; the board painter moves onto it in a later job.
library;

import 'dart:math' as math;
import 'dart:ui' show Canvas, Color, Offset, Paint, PaintingStyle, Path, Radius, Rect, RRect, StrokeCap, StrokeJoin;

import 'package:flutter/painting.dart' show FontWeight, TextDirection, TextPainter, TextSpan, TextStyle;
import 'package:toy_look/toy_look.dart';

import 'city_grid.dart';

/// The last road tile a gate may stand on: tiles 0 to 4 of a road, the five outside tiles.
const cityGateLastTile = 4;

/// The ink outline of the bridge and the marker, in stage units, and the least it may be on screen.
const _inkUnits = 1.4;
const _minInkPx = 1.0;

/// The least a gate marker's text may be on screen, in physical pixels.
const _minPhysicalFontPx = 12.0;

/// The marker pill's height in stage units: 30 on the TV and tablet, 42 on the phone host.
const _markerUnits = 30.0;
const _markerPhoneUnits = 42.0;

/// The text's font size as a share of the pill's height, and the pill's height as a multiple of
/// the font size: the pill grows when the 12-pixel floor makes the text larger.
const _fontShareOfHeight = 0.5;
const _lineShare = 1.25;

/// The pill's inner spacing as shares of its height: padding at each end, the icon disc, and the gap
/// between the disc and the text.
const _padShare = 0.4;
const _iconShare = 0.6;
const _gapShare = 0.25;

/// The width of the tail's base as a share of the pill's height.
const _tailShare = 0.5;

/// How far the pill's centre sits above the tile's centre, in stage units.
/// 115, not the spec's 75: a token head reaches 57 units above its tile, the previous tile's head 87
/// above the gate's centre, and the phone pill is 45 units tall, so only about 115 clears both.
const _liftUnits = 115.0;

/// How far the pill's sticker shadow falls below it, in stage units.
const _stickerDropUnits = 4.0;

/// The bridge's planks: six across the span, planks 3 and 4 (counted from 1) missing when closed.
/// The planks run between [_plankU0] and [_plankU1] across the tile, each with a gap of
/// [_plankGapShare] of its slot along the tile.
const _plankCount = 6;
const _missingPlanks = {2, 3};
const _plankU0 = 0.2;
const _plankU1 = 0.8;
const _plankGapShare = 0.06;

/// The rails of an open bridge: a band [_railRiseUnits] above the deck and [_railThickUnits] thick,
/// on posts [_postThickUnits] wide.
const _railRiseUnits = 14.0;
const _railThickUnits = 3.0;
const _postThickUnits = 4.0;

/// The pole that holds the closed sign or the open pennant, its height and thickness in stage units.
const _poleUnits = 56.0;
const _poleThickUnits = 4.0;

/// The closed sign's disc radius in stage units, and the pennant's size.
const _signRadiusUnits = 14.0;
const _flagWidthUnits = 22.0;
const _flagHeightUnits = 14.0;

/// The tile of [roadId] a gate stands on, or the error a bad id or tile index earns.
CityCell _gateCell(String roadId, int tileIndex) {
  final road = cityRoadCells[roadId] ?? (throw ArgumentError.value(roadId, 'roadId', 'is not a city road'));
  if (tileIndex < 0 || tileIndex > cityGateLastTile) {
    throw RangeError.range(tileIndex, 0, cityGateLastTile, 'tileIndex');
  }
  return road[tileIndex];
}

/// Draws the gate on the road tile [tileIndex] of [roadId]: a closed bridge, or an open one.
void paintCityGate(
  Canvas canvas,
  CityStage stage,
  ToyLook look, {
  required String roadId,
  required int tileIndex,
  required bool open,
}) {
  final cell = _gateCell(roadId, tileIndex);
  final diamond = stage.diamond(cell);
  if (!open) {
    toyShape(canvas, _polygon(diamond), CityPalette.water, _inkStyle(stage, look), shade: look.shade);
  }
  _paintPlanks(canvas, stage, look, diamond, open: open);
  final base = stage.centreOf(cell);
  if (open) {
    _paintRails(canvas, stage, look, diamond);
    _paintPennant(canvas, stage, look, base);
  } else {
    _paintSign(canvas, stage, look, base);
  }
}

/// The rectangle of the gate marker's pill for [tileIndex] of [roadId] on the screen, in pixels.
///
/// The pill is [_markerUnits] high (42 on the phone host) and no smaller than 12 physical pixels of
/// text at [pixelRatio]. It sits above the tile, pushed outward from the board's centre line by half its
/// width, and is kept inside the stage, its sticker shadow too.
Rect cityGateMarkerRect(
  CityStage stage, {
  required String roadId,
  required int tileIndex,
  required bool open,
  required bool phone,
  required double pixelRatio,
}) {
  final cell = _gateCell(roadId, tileIndex);
  return _markerRect(stage, cell, _markerFor(stage, open: open, phone: phone, pixelRatio: pixelRatio));
}

/// Draws the gate marker for [tileIndex] of [roadId]: its tail to the tile, its sticker shadow, the
/// pill with its icon and text. The tail reaches the tile; the pill sits clear of the tokens on the
/// tile and on the one before it, see [cityGateMarkerRect].
void paintCityGateMarker(
  Canvas canvas,
  CityStage stage,
  ToyLook look, {
  required String roadId,
  required int tileIndex,
  required bool open,
  required bool phone,
  required double pixelRatio,
}) {
  final cell = _gateCell(roadId, tileIndex);
  final marker = _markerFor(stage, open: open, phone: phone, pixelRatio: pixelRatio);
  final rect = _markerRect(stage, cell, marker);
  final tip = stage.centreOf(cell);
  final style = _inkStyle(stage, look);
  final tailHalf = marker.heightPx * _tailShare / 2;
  final edge = _isBelow(cell) ? rect.top : rect.bottom;
  final tail = [Offset(rect.center.dx - tailHalf, edge), Offset(rect.center.dx + tailHalf, edge), tip];
  toyShape(canvas, _polygon(tail), marker.fill, style, shade: look.shade);

  final body = RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2));
  canvas.drawRRect(body.shift(Offset(0, _stickerDropUnits * stage.unit)), Paint()..color = CityPalette.shadow);
  toyShape(canvas, Path()..addRRect(body), marker.fill, style, shade: look.shade);

  final icon = marker.heightPx * _iconShare;
  final iconCentre = Offset(rect.left + marker.heightPx * _padShare + icon / 2, rect.center.dy);
  final disc = Path()..addOval(Rect.fromCircle(center: iconCentre, radius: icon / 2));
  toyShape(canvas, disc, open ? CityPalette.good : CityPalette.bad, style, shade: look.shade);
  if (open) {
    _tick(canvas, iconCentre, icon / 2);
  } else {
    _exclamation(canvas, iconCentre, icon / 2);
  }

  final label = _label(marker.text, marker.fontPx, look.colors.ink);
  final textLeft = rect.left + marker.heightPx * _padShare + icon + marker.heightPx * _gapShare;
  label.paint(canvas, Offset(textLeft, rect.center.dy - label.height / 2));
  label.dispose();
}

/// The ink outline shared by the bridge, the marker and the sign. The look's own shadow is off here:
/// the marker draws its sticker shadow itself.
ToyShapeStyle _inkStyle(CityStage stage, ToyLook look) =>
    ToyShapeStyle(ink: look.colors.ink, outlineWidth: math.max(_inkUnits * stage.unit, _minInkPx), shadowAlpha: 0);

/// The marker's size on one frame, in screen pixels, and what it says.
typedef _GateMarker = ({String text, Color fill, double fontPx, double heightPx, double widthPx});

/// The marker for [open] or closed on this frame: its text, fill and size. The font is at least
/// 12 physical pixels, and the pill grows to hold the text.
_GateMarker _markerFor(CityStage stage, {required bool open, required bool phone, required double pixelRatio}) {
  final baseUnits = phone ? _markerPhoneUnits : _markerUnits;
  final fontPx = math.max(baseUnits * _fontShareOfHeight * stage.unit, _minPhysicalFontPx / pixelRatio);
  final heightPx = math.max(baseUnits * stage.unit, fontPx * _lineShare);
  final text = open ? 'Bridge open' : 'Bridge closed';
  final label = _label(text, fontPx, CityPalette.ink);
  final spacing = heightPx * (2 * _padShare + _iconShare + _gapShare);
  final widthPx = spacing + label.width;
  label.dispose();
  return (
    text: text,
    fill: open ? CityPalette.gateOpenFill : CityPalette.gateClosedFill,
    fontPx: fontPx,
    heightPx: heightPx,
    widthPx: widthPx,
  );
}

/// The pill's rectangle: centred [_liftUnits] above the tile, and pushed outward by half its width
/// when the tile lies off the board's centre line. The centre line runs where gx equals gy.
Rect _markerRect(CityStage stage, CityCell cell, _GateMarker marker) {
  final side = (cell.gx - cell.gy).sign;
  final lift = _isBelow(cell) ? _liftUnits : -_liftUnits;
  final centre = stage.centreOf(cell) + Offset(side * marker.widthPx / 2, lift * stage.unit);
  final rect = Rect.fromCenter(center: centre, width: marker.widthPx, height: marker.heightPx);
  // Kept inside the stage: on the narrow phone stage a far tile's pill would poke out by a pixel or two,
  // and on an edge row it could poke out above or below, its sticker shadow included.
  final shiftX = math.max(stage.rect.left - rect.left, 0.0) + math.min(stage.rect.right - rect.right, 0.0);
  final bottom = rect.bottom + _stickerDropUnits * stage.unit;
  final shiftY = math.max(stage.rect.top - rect.top, 0.0) + math.min(stage.rect.bottom - bottom, 0.0);
  return rect.shift(Offset(shiftX, shiftY));
}

/// Draws the bridge's planks across the tile. A closed bridge leaves out [_missingPlanks].
void _paintPlanks(Canvas canvas, CityStage stage, ToyLook look, List<Offset> diamond, {required bool open}) {
  final style = _inkStyle(stage, look);
  for (var i = 0; i < _plankCount; i++) {
    if (!open && _missingPlanks.contains(i)) continue;
    final v0 = i / _plankCount + _plankGapShare;
    final v1 = (i + 1) / _plankCount - _plankGapShare;
    final plank = [
      _onDiamond(diamond, _plankU0, v0),
      _onDiamond(diamond, _plankU1, v0),
      _onDiamond(diamond, _plankU1, v1),
      _onDiamond(diamond, _plankU0, v1),
    ];
    toyShape(canvas, _polygon(plank), i.isOdd ? CityPalette.woodDark : CityPalette.wood, style, shade: look.shade);
  }
}

/// Draws the open bridge's two paper rails along its edges, each on a post at both ends.
void _paintRails(Canvas canvas, CityStage stage, ToyLook look, List<Offset> diamond) {
  final style = _inkStyle(stage, look);
  final rise = Offset(0, -_railRiseUnits * stage.unit);
  final thick = Offset(0, _railThickUnits * stage.unit);
  final postWidth = Offset(_postThickUnits * stage.unit, 0);
  for (final u in const [_plankU0, _plankU1]) {
    final near = _onDiamond(diamond, u, 0);
    final far = _onDiamond(diamond, u, 1);
    final rail = [near + rise, far + rise, far + rise + thick, near + rise + thick];
    toyShape(canvas, _polygon(rail), CityPalette.paper, style, shade: look.shade);
    for (final foot in [near, far]) {
      final post = [foot, foot + postWidth, foot + postWidth + rise, foot + rise];
      toyShape(canvas, _polygon(post), CityPalette.wood, style, shade: look.shade);
    }
  }
}

/// Draws the closed bridge's sign: a pole from [base] with a red disc on top, carrying a "!".
void _paintSign(Canvas canvas, CityStage stage, ToyLook look, Offset base) {
  final top = _paintPole(canvas, stage, look, base);
  final radius = _signRadiusUnits * stage.unit;
  final disc = Path()..addOval(Rect.fromCircle(center: top, radius: radius));
  toyShape(canvas, disc, CityPalette.bad, _inkStyle(stage, look), shade: look.shade);
  _exclamation(canvas, top, radius);
}

/// Draws the open bridge's pennant: a green flag on a pole from [base].
void _paintPennant(Canvas canvas, CityStage stage, ToyLook look, Offset base) {
  final top = _paintPole(canvas, stage, look, base);
  final flag = [
    top,
    top + Offset(_flagWidthUnits * stage.unit, _flagHeightUnits * stage.unit / 2),
    top + Offset(0, _flagHeightUnits * stage.unit),
  ];
  toyShape(canvas, _polygon(flag), CityPalette.good, _inkStyle(stage, look), shade: look.shade);
}

/// Draws a pole from [base] up [_poleUnits] and returns its top.
Offset _paintPole(Canvas canvas, CityStage stage, ToyLook look, Offset base) {
  final top = base - Offset(0, _poleUnits * stage.unit);
  final half = Offset(_poleThickUnits * stage.unit / 2, 0);
  final pole = [base - half, base + half, top + half, top - half];
  toyShape(canvas, _polygon(pole), CityPalette.woodDark, _inkStyle(stage, look), shade: look.shade);
  return top;
}

/// Draws a "!" in paper on a disc of [radius] centred on [centre]: a bar and a dot.
void _exclamation(Canvas canvas, Offset centre, double radius) {
  final paint = Paint()..color = CityPalette.paper;
  final bar = RRect.fromRectAndRadius(
    Rect.fromCenter(
      center: centre - Offset(0, radius * _barLiftShare),
      width: radius * _barWidthShare * 2,
      height: radius * _barHeightShare,
    ),
    Radius.circular(radius * _barWidthShare),
  );
  canvas.drawRRect(bar, paint);
  canvas.drawCircle(centre + Offset(0, radius * _dotDropShare), radius * _dotShare, paint);
}

/// The "!" on a disc: the bar's centre above the disc's centre, its width, height, and the dot's
/// drop and radius, all as shares of the disc's radius.
const _barLiftShare = 0.2;
const _barWidthShare = 0.15;
const _barHeightShare = 0.9;
const _dotDropShare = 0.55;
const _dotShare = 0.18;

/// The tick on a disc as shares of the disc's radius: its start (left, a little below the centre), its
/// elbow (lower, left of the centre) and its tip (right, above the centre), and its stroke width.
const _tickStartX = -0.5;
const _tickStartY = 0.05;
const _tickElbowX = -0.1;
const _tickElbowY = 0.45;
const _tickTipX = 0.5;
const _tickTipY = -0.4;
const _tickStrokeShare = 0.25;

/// Draws a tick in paper on a green dot of [radius] centred on [centre].
void _tick(Canvas canvas, Offset centre, double radius) {
  final path = Path()
    ..moveTo(centre.dx + radius * _tickStartX, centre.dy + radius * _tickStartY)
    ..lineTo(centre.dx + radius * _tickElbowX, centre.dy + radius * _tickElbowY)
    ..lineTo(centre.dx + radius * _tickTipX, centre.dy + radius * _tickTipY);
  canvas.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * _tickStrokeShare
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = CityPalette.paper,
  );
}

/// A point on [diamond] at [u] along its top-right edge and [v] along its top-left edge: (0, 0) is
/// the top corner and (1, 1) the bottom one.
Offset _onDiamond(List<Offset> diamond, double u, double v) =>
    diamond[0] + (diamond[1] - diamond[0]) * u + (diamond[3] - diamond[0]) * v;

/// A closed path through [points], in order.
Path _polygon(List<Offset> points) {
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  for (final point in points.skip(1)) {
    path.lineTo(point.dx, point.dy);
  }
  return path..close();
}

/// A text run in [colour] at [fontPx] screen pixels, bold. The caller disposes it.
TextPainter _label(String text, double fontPx, Color colour) => TextPainter(
  text: TextSpan(
    text: text,
    style: TextStyle(color: colour, fontSize: fontPx, fontWeight: FontWeight.w700),
  ),
  textDirection: TextDirection.ltr,
)..layout();

/// The last diagonal (gx + gy) of the board's upper half. A tile past it, in the lower half, gets its marker
/// below the tile: above it the pill would land on the Centre Plaza's name.
const _upperHalfLastDiagonal = 12;

/// Whether the marker of [cell] hangs below the tile, not above it.
bool _isBelow(CityCell cell) => cell.gx + cell.gy > _upperHalfLastDiagonal;
