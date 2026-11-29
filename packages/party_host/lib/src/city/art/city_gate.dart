/// The City Rush gate: one broken bridge on a road tile, and the sticker pill that names it (M17 map3fix3).
///
/// The closed bridge is a water tile with four of its six planks, a plank hanging from the gap and a pole with a
/// red "!" triangle; the open bridge has all six planks, paper rails on posts and a green pennant. The marker is a
/// tail-free pill at a fixed anchor from the table in `city_gate_anchors.dart`.
library;

import 'dart:math' as math;
import 'dart:ui'
    show Canvas, Color, Offset, Paint, PaintingStyle, Path, Radius, Rect, RRect, Size, StrokeCap, StrokeJoin;

import 'package:flutter/painting.dart' show FontWeight, TextDirection, TextPainter, TextSpan;
import 'package:toy_look/toy_look.dart';

import 'city_gate_anchors.dart';
import 'city_grid.dart';

part 'city_gate_art.dart';

/// The last road tile a gate may stand on: tiles 0 to 4 of a road, the five outside tiles.
const cityGateLastTile = 4;

/// The least a gate marker's text may be on screen, in physical pixels.
const _minPhysicalFontPx = 12.0;

/// The marker pill's height in stage units: 30 on the TV and tablet, 42 on the phone host.
const _markerUnits = 30.0;
const _markerPhoneUnits = 42.0;

/// The text's font size as a share of the pill's height, and the pill's height as a multiple of
/// the font size: the pill grows when the 12-pixel floor makes the text larger.
const _fontShareOfHeight = 0.5;
const _lineShare = 1.25;

/// The pill's inner spacing as shares of its height: padding at each end, the dot's slot, and the gap
/// between the dot and the text. The closed pill's red dot is [_closedDotShare] of its slot.
const _padShare = 0.4;
const _iconShare = 0.6;
const _gapShare = 0.25;
const _closedDotShare = 0.6;

/// The red dot of a closed pill, the same red as the sign.
const _closedDotColor = CityPalette.bad;

/// How far the pill's sticker shadow falls below it, in stage units.
const _stickerDropUnits = 4.0;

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
}) => _paintBridge(canvas, stage, look, _gateCell(roadId, tileIndex), open: open);

/// The size in pixels of the gate marker's pill: [_markerUnits] high (42 on the [phone] host) at [unit] pixels
/// to a stage unit, no smaller than 12 physical pixels of text at [pixelRatio], and as wide as its text needs.
Size cityGatePillSize({required bool open, required bool phone, required double unit, required double pixelRatio}) {
  final fontPx = _fontPx(phone: phone, unit: unit, pixelRatio: pixelRatio);
  final heightPx = math.max((phone ? _markerPhoneUnits : _markerUnits) * unit, fontPx * _lineShare);
  final label = _label(_text(open), fontPx, CityPalette.ink);
  final widthPx = heightPx * (2 * _padShare + _iconShare + _gapShare) + label.width;
  label.dispose();
  return Size(widthPx, heightPx);
}

/// The rectangle of the gate marker's pill for [tileIndex] of [roadId] on the screen, in pixels: the tile's
/// center plus the table's anchor, in stage units.
Rect cityGateMarkerRect(
  CityStage stage, {
  required String roadId,
  required int tileIndex,
  required bool open,
  required bool phone,
  required double pixelRatio,
}) {
  final cell = _gateCell(roadId, tileIndex);
  final anchor = cityGateAnchor(roadId, tileIndex, phone: phone);
  final size = cityGatePillSize(open: open, phone: phone, unit: stage.unit, pixelRatio: pixelRatio);
  return Rect.fromCenter(center: stage.centreOf(cell) + anchor * stage.unit, width: size.width, height: size.height);
}

/// Draws the gate marker for [tileIndex] of [roadId]: its sticker shadow, the pill, the dot (a tick when open)
/// and the text.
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
  final rect = cityGateMarkerRect(
    stage,
    roadId: roadId,
    tileIndex: tileIndex,
    open: open,
    phone: phone,
    pixelRatio: pixelRatio,
  );
  final style = _inkStyle(stage, look);
  final body = RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2));
  canvas.drawRRect(body.shift(Offset(0, _stickerDropUnits * stage.unit)), Paint()..color = CityPalette.shadow);
  toyShape(
    canvas,
    Path()..addRRect(body),
    open ? CityPalette.gateOpenFill : CityPalette.gateClosedFill,
    style,
    shade: look.shade,
  );

  final slot = rect.height * _iconShare;
  final dotCenter = Offset(rect.left + rect.height * _padShare + slot / 2, rect.center.dy);
  final dotRadius = open ? slot / 2 : slot * _closedDotShare / 2;
  final dot = Path()..addOval(Rect.fromCircle(center: dotCenter, radius: dotRadius));
  toyShape(canvas, dot, open ? CityPalette.good : _closedDotColor, style, shade: look.shade);
  if (open) _tick(canvas, dotCenter, dotRadius);

  final fontPx = _fontPx(phone: phone, unit: stage.unit, pixelRatio: pixelRatio);
  final label = _label(_text(open), fontPx, look.colors.ink);
  final textLeft = rect.left + rect.height * _padShare + slot + rect.height * _gapShare;
  label.paint(canvas, Offset(textLeft, rect.center.dy - label.height / 2));
  label.dispose();
}

/// What the pill says.
String _text(bool open) => open ? 'Bridge open' : 'Bridge closed';

/// The pill's font size in pixels: its share of the pill's height, and at least 12 physical pixels.
double _fontPx({required bool phone, required double unit, required double pixelRatio}) =>
    math.max((phone ? _markerPhoneUnits : _markerUnits) * _fontShareOfHeight * unit, _minPhysicalFontPx / pixelRatio);

/// A text run in [color] at [fontPx] screen pixels, bold. The caller disposes it.
TextPainter _label(String text, double fontPx, Color color) => TextPainter(
  text: TextSpan(
    text: text,
    style: ToyType.frame.body.copyWith(color: color, fontSize: fontPx, fontWeight: FontWeight.w700),
  ),
  textDirection: TextDirection.ltr,
)..layout();
