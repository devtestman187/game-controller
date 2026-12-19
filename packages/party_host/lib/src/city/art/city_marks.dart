/// The City Rush map's name pills and its Bolts strip, drawn on a [CityStage] (M17 map3 b1).
///
/// A name is a paper or district pill with its text in ink. The Bolts strip is a row of paper pills,
/// one per player, each with the player's character, a gold Bolt and the Bolts number.
///
/// Nothing imports this file yet; the map painters pick it up in a later job.
library;

import 'dart:math' as math;
import 'dart:ui' show Canvas, Color, Offset, Paint, Path, Radius, RRect, Rect, Size;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/painting.dart' show FontWeight, TextDirection, TextPainter, TextSpan;
import 'package:toy_look/toy_look.dart';

import 'city_character.dart';
import 'city_grid.dart';
import 'city_scene.dart';

/// The district names' font size in stage units on every frame: 28 units, the TV and tablet base. The map is drawn
/// at 0.58 screen px per unit at its smallest (a 1280x800 tablet beside the rail), and 28 units is then 16 px, 2
/// percent of 800: the readability floor for a place label.
const _districtUnits = 28.0;

/// The "Center Plaza" name's font size in stage units: 15.5 on the TV and tablet, so the pill is smaller than a
/// district's and about 200 units wide in the test font; 36 on the phone host, where the district names are
/// dropped and the Plaza name is the only one left. On the TV and tablet it is under the readability floor (it would
/// need 28 units, and a pill that wide puts the cog-hill and lane lamp poles under it); the readability test lists it.
const _plazaUnits = 15.5;
const _plazaPhoneUnits = 36.0;

/// How far a district's pill is mixed toward white: its color plus 30 percent white.
const _districtLightenShare = 0.3;

/// The least a name's text may be on screen, in physical pixels, however small the stage is drawn.
const _minNamePx = 12.0;

/// The least a Bolts number may be on screen, in physical pixels.
const _minBoltsPx = 14.0;

/// The Bolts numbers' font size in stage units: 40 on the TV and tablet, 46 on the phone host.
const _boltsUnits = 40.0;
const _boltsPhoneUnits = 46.0;

/// The pill's padding beside and above or below its text, as shares of the font size.
const _pillPadXShare = 0.7;
const _pillPadYShare = 0.35;

/// The ink outline in stage units, and the least it may be in screen pixels so it stays visible.
const _outlineUnits = 2.0;
const _minOutlinePx = 1.0;

/// How far a pill or card's sticker shadow falls below it, in stage units.
const _stickerDropUnits = 4.0;

/// The Plaza name's center on the stage: its pill's bottom (y 442) sits just above the fountain's star top, y 448, and
/// the pill still covers the head of a token standing on the Plaza end of a road.
const _plazaCenter = Offset(960, 426);

/// The Plaza name's center on the phone host's stage. Every road's tokens cross the middle of the board, so no spot
/// near the fountain is out of reach of a token's head and ring. The center is x 672; the legend card ends at x 518,
/// and city_hud_real_font_test.dart measures the pill's clearance of it with Fredoka. The pill's bottom sits just
/// above the Bolts strip (y 930).
const _plazaPhoneCenter = Offset(672, 890);

/// The ink of a district name: the dark map ink, which keeps 4.5:1 on every lightened district fill (the Sunny look's
/// own ink gave Candy Harbor 4.34:1).
const cityDistrictInk = Color(0xFF120D2E);

/// The district names and their centers on the stage, one per corner. Cog Hill's center sits right of its lamp
/// (x 960), so the lamp's pole and disc stand beside its pill rather than behind it.
const _districts = [
  (cornerId: 'cog-hill', label: 'Cog Hill', center: Offset(1230, 60)),
  (cornerId: 'candy-harbour', label: 'Candy Harbor', center: Offset(1721, 381)),
  (cornerId: 'lantern-ridge', label: 'Lantern Ridge', center: Offset(206, 381)),
  (cornerId: 'pepper-park', label: 'Pepper Park', center: Offset(1257, 889)),
];

/// The names the map paints on the four corner districts, by corner (road) id. The Godot feed sends the same names.
final cityDistrictNames = <String, String>{for (final district in _districts) district.cornerId: district.label};

/// The Bolts strip's top and height on the stage: y 930 to 1040.
const _stripTopUnits = 930.0;
const _stripHeightUnits = 110.0;

/// Each card's width, and the gap between cards, in stage units. Up to eight cards are centered.
const _cardWidthUnits = 214.0;
const _cardGapUnits = 16.0;

/// The most cards the strip fits in its band across the stage: eight cards of 214 units and their gaps.
const _maxStripCards = 8;

/// The character's head sits at this share of the card's width from its left edge.
const _headShareOfWidth = 0.19;

/// The character's head radius in stage units, and how far its foot sits above the card's bottom.
const _headRadiusUnits = 32.0;
const _footDropUnits = 14.0;

/// The gold Bolt's size in stage units, how far its center sits from the card's left edge, and the
/// space the Bolts number keeps from the card's right edge.
const _boltUnits = 36.0;
const _boltOffsetUnits = 96.0;
const _cardPadUnits = 16.0;

/// The Bolt, as points in a box from -0.5 to 0.5 on each axis: a zig-zag bolt pointing down.
const _boltShape = [
  Offset(0.15, -0.5),
  Offset(-0.3, 0.1),
  Offset(-0.02, 0.1),
  Offset(-0.15, 0.5),
  Offset(0.3, -0.1),
  Offset(0.02, -0.1),
];

/// One name on the map: its [text], its [center] in stage units, its font size in stage units and
/// the color of its pill.
final class _Pill {
  const _Pill({required this.text, required this.center, required this.fontUnits, required this.fill, this.ink});

  /// The text's colour, or null for the look's ink.
  final Color? ink;

  /// The name the pill shows.
  final String text;

  /// The pill's center on the stage, in stage units.
  final Offset center;

  /// The font size in stage units.
  final double fontUnits;

  /// The pill's fill.
  final Color fill;
}

/// Where one card of the Bolts strip sits, in stage units, and the font size of its Bolts number.
typedef _CardSlot = ({Rect rect, double numberUnits});

/// The name pills on the map, the Plaza's first, as they are drawn: on [phone] only the Plaza's.
List<_Pill> _namePills(CityStage stage, {required bool phone, required double pixelRatio}) => [
  _Pill(
    text: 'Center Plaza',
    center: phone ? _plazaPhoneCenter : _plazaCenter,
    fontUnits: _fontUnits(stage, phone ? _plazaPhoneUnits : _plazaUnits, _minNamePx, pixelRatio),
    fill: CityPalette.paper,
  ),
  if (!phone)
    for (final district in _districts)
      _Pill(
        text: district.label,
        center: district.center,
        fontUnits: _fontUnits(stage, _districtUnits, _minNamePx, pixelRatio),
        fill: cityLighten(CityPalette.districtColour(district.cornerId), _districtLightenShare),
        ink: cityDistrictInk,
      ),
];

/// Where each name pill is on the screen, the Plaza's first: the single source [paintCityNames] draws from.
/// On [phone] only the Plaza's pill is returned. [pixelRatio] is the screen's device pixel ratio.
List<Rect> cityNamePillRects(CityStage stage, {required bool phone, required double pixelRatio}) => [
  for (final pill in _namePills(stage, phone: phone, pixelRatio: pixelRatio)) _pillRect(stage, pill),
];

/// Where the Plaza name's pill is on the screen: the rectangle [paintCityNames] draws, for [phone] or not.
Rect cityPlazaPillRect(CityStage stage, {required bool phone, required double pixelRatio}) =>
    cityNamePillRects(stage, phone: phone, pixelRatio: pixelRatio).first;

/// Draws the map's names: a district pill for each corner, in its color plus 30 percent white. The "Center Plaza"
/// pill is not drawn on the map (M6); its footprint stays in [cityPlazaPillRect] for the placement checks. On [phone]
/// no name is drawn.
///
/// Font sizes never fall below [_minNamePx] physical pixels, so [pixelRatio] is the screen's device
/// pixel ratio. The opening draws its own Plaza label, after its lit roads (city_opening_label.dart).
void paintCityNames(Canvas canvas, CityStage stage, ToyLook look, {required bool phone, required double pixelRatio}) {
  final pills = _namePills(stage, phone: phone, pixelRatio: pixelRatio);
  for (final pill in pills.skip(1)) {
    _paintPill(canvas, stage, look, pill);
  }
}

/// The screen size of a paper pill reading [text] at [fontUnits] stage units.
Size cityPillSize(CityStage stage, String text, double fontUnits) =>
    _pillRect(stage, _Pill(text: text, center: Offset.zero, fontUnits: fontUnits, fill: CityPalette.paper)).size;

/// Draws a paper pill reading [text] at [fontUnits] stage units, centered on [center] (stage units).
void paintCityPill(Canvas canvas, CityStage stage, ToyLook look, String text, Offset center, double fontUnits) {
  _paintPill(canvas, stage, look, _Pill(text: text, center: center, fontUnits: fontUnits, fill: CityPalette.paper));
}

/// Draws the Bolts strip: one card per entry of [cards], in the order given, centered on the stage's
/// middle. Nothing is drawn for an empty list. On [phone] the Bolts numbers are larger.
///
/// Font sizes never fall below [_minBoltsPx] physical pixels, so [pixelRatio] is the screen's device
/// pixel ratio. A [colorOf] lookup gives a card's character the player's chosen color; null keeps the seat's.
void paintCityStrip(
  Canvas canvas,
  CityStage stage,
  ToyLook look,
  List<CityStripCard> cards, {
  required bool phone,
  required double pixelRatio,
  CityColorOf? colorOf,
}) {
  assert(cards.length <= _maxStripCards, 'the strip fits at most $_maxStripCards cards, got ${cards.length}');
  if (cards.isEmpty) {
    return;
  }
  final numberUnits = _fontUnits(stage, phone ? _boltsPhoneUnits : _boltsUnits, _minBoltsPx, pixelRatio);
  final spanUnits = cards.length * _cardWidthUnits + (cards.length - 1) * _cardGapUnits;
  final firstLeft = cityStageWidth / 2 - spanUnits / 2;
  for (var i = 0; i < cards.length; i++) {
    final left = firstLeft + i * (_cardWidthUnits + _cardGapUnits);
    final rect = Rect.fromLTWH(left, _stripTopUnits, _cardWidthUnits, _stripHeightUnits);
    final card = cards[i];
    _paintCard(canvas, stage, look, card, (rect: rect, numberUnits: numberUnits), colorOf?.call(card.playerId));
  }
}

/// A font size in stage units: [baseUnits], or more when [baseUnits] would draw under [minPx] physical
/// pixels at this stage's scale and [pixelRatio].
double _fontUnits(CityStage stage, double baseUnits, double minPx, double pixelRatio) =>
    math.max(baseUnits, minPx / (stage.unit * pixelRatio));

/// The screen position of [point] given in stage units.
Offset _stagePoint(CityStage stage, Offset point) => stage.origin + point * stage.unit;

/// The outline and shadow style of the map's pills, cards and Bolt. The sticker shadow is drawn by
/// [_paintBody], so the look's own shadow is switched off here.
ToyShapeStyle _outlineStyle(CityStage stage, ToyLook look) => ToyShapeStyle(
  ink: look.colors.ink,
  outlineWidth: math.max(_outlineUnits * stage.unit, _minOutlinePx),
  shadowAlpha: 0,
);

/// A text run in ink at [fontPx] screen pixels. The caller disposes it.
TextPainter _label(String text, double fontPx, Color ink) => TextPainter(
  text: TextSpan(
    text: text,
    style: ToyType.frame.body.copyWith(color: ink, fontSize: fontPx, fontWeight: FontWeight.w700),
  ),
  textDirection: TextDirection.ltr,
)..layout();

/// The screen rectangle of [pill]: its text, measured in [label] when the caller already has it, plus its padding.
Rect _pillRect(CityStage stage, _Pill pill, {TextPainter? label}) {
  final text = label ?? _label(pill.text, pill.fontUnits * stage.unit, CityPalette.shadow);
  final padX = pill.fontUnits * _pillPadXShare * stage.unit;
  final padY = pill.fontUnits * _pillPadYShare * stage.unit;
  final rect = Rect.fromCenter(
    center: _stagePoint(stage, pill.center),
    width: text.width + 2 * padX,
    height: text.height + 2 * padY,
  );
  if (label == null) text.dispose();
  return rect;
}

/// Test seam: when set, every pill name and Bolts number painted here reports its text, its font size in px of the
/// painting canvas and its ink box in that canvas's coordinates ([isNumber] is true for a Bolts number). It only
/// reports; it changes no drawing, no layout and no number. The readability probe sets it.
@visibleForTesting
void Function(String text, double fontPx, Rect box, {required bool isNumber})? debugCityTextSink;

/// Draws [pill]: its sticker shadow, its fill with the ink outline, and its text centered on it.
void _paintPill(Canvas canvas, CityStage stage, ToyLook look, _Pill pill) {
  final label = _label(pill.text, pill.fontUnits * stage.unit, pill.ink ?? look.colors.ink);
  final rect = _pillRect(stage, pill, label: label);
  _paintBody(canvas, stage, look, RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2)), pill.fill);
  final at = rect.center - Offset(label.width / 2, label.height / 2);
  label.paint(canvas, at);
  debugCityTextSink?.call(pill.text, pill.fontUnits * stage.unit, at & label.size, isNumber: false);
  label.dispose();
}

/// Draws a pill-shaped [body] in [fill]: its sticker shadow first, then the shape with its outline.
void _paintBody(Canvas canvas, CityStage stage, ToyLook look, RRect body, Color fill) {
  canvas.drawRRect(body.shift(Offset(0, _stickerDropUnits * stage.unit)), Paint()..color = CityPalette.shadow);
  toyShape(canvas, Path()..addRRect(body), fill, _outlineStyle(stage, look), shade: look.shade);
}

/// Draws one card: its paper pill, the player's character, a gold Bolt and the Bolts number,
/// right-aligned at the card's right edge.
void _paintCard(Canvas canvas, CityStage stage, ToyLook look, CityStripCard card, _CardSlot slot, Color? color) {
  final rect = slot.rect;
  final box = Rect.fromPoints(_stagePoint(stage, rect.topLeft), _stagePoint(stage, rect.bottomRight));
  _paintBody(canvas, stage, look, RRect.fromRectAndRadius(box, Radius.circular(box.height / 2)), CityPalette.paper);
  final headX = rect.left + rect.width * _headShareOfWidth;
  paintCityCharacter(
    canvas,
    foot: _stagePoint(stage, Offset(headX, rect.bottom - _footDropUnits)),
    headRadius: _headRadiusUnits * stage.unit,
    seat: card.seat,
    look: look,
    absent: card.absent,
    color: color,
  );
  _paintBolt(canvas, stage, look, _stagePoint(stage, Offset(rect.left + _boltOffsetUnits, rect.center.dy)));
  final number = _label('${card.bolts}', slot.numberUnits * stage.unit, look.colors.ink);
  final right = _stagePoint(stage, Offset(rect.right - _cardPadUnits, rect.center.dy));
  final numberAt = right - Offset(number.width, number.height / 2);
  number.paint(canvas, numberAt);
  debugCityTextSink?.call('${card.bolts}', slot.numberUnits * stage.unit, numberAt & number.size, isNumber: true);
  number.dispose();
}

/// Draws the gold Bolt centered on [center] (screen pixels), with the look's outline.
void _paintBolt(Canvas canvas, CityStage stage, ToyLook look, Offset center) {
  final bolt = cityBoltPath(center, _boltUnits * stage.unit);
  toyShape(canvas, bolt, CityPalette.gold, _outlineStyle(stage, look), shade: look.shade);
}

/// The Bolt's outline as a closed path in a box of [side] centered on [center].
Path cityBoltPath(Offset center, double side) =>
    Path()..addPolygon([for (final point in _boltShape) center + point * side], true);
