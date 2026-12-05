/// The opening's marks on the City Rush map (opening1a): a name tag for each landed player, a short lead line from the tag
/// to the token, a landing ring under the token, and the lit roads of the goal beat ([paintCityLitRoads]).
///
/// Pure drawing on dart:ui over a [CityStage]; [CityOverlayPainter] calls [paintCityOpening] around its tokens, and
/// without [CityOpeningMarks] the map is painted as before.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;
import 'dart:ui' show Canvas, Color, Offset, Paint, PaintingStyle, Radius, Rect, RRect, StrokeCap;

import 'package:toy_look/toy_look.dart';

import 'city_character.dart';
import 'city_grid.dart';
import 'city_lit_roads.dart';
import 'city_opening_label.dart';
import 'city_scene.dart';

/// What the opening adds to the map at one moment. Everything is by player id.
final class CityOpeningMarks {
  /// Marks with nothing to show: no tags, no rings, no lit roads.
  const CityOpeningMarks({
    this.names = const {},
    this.details = const {},
    this.landing = const {},
    this.litProgress = 0,
    this.leadLines = true,
  });

  /// The name each tag shows. A player with no name gets no tag.
  final Map<String, String> names;

  /// A second, smaller line under a name, such as the player's district. Optional per player.
  final Map<String, String> details;

  /// How far each player has landed, 0 to 1. A player not in the map has not landed: no tag, line or ring.
  final Map<String, double> landing;

  /// How far the roads are lit, 0 (dark) to 1.
  final double litProgress;

  /// Whether a lead line joins each tag to its token.
  final bool leadLines;

  /// How far [playerId] has landed, 0 when unknown.
  double landingOf(String playerId) => math.min(1.0, math.max(0.0, landing[playerId] ?? 0.0));

  @override
  bool operator ==(Object other) =>
      other is CityOpeningMarks &&
      other.litProgress == litProgress &&
      other.leadLines == leadLines &&
      _same(other.names, names) &&
      _same(other.details, details) &&
      _same(other.landing, landing);

  @override
  int get hashCode => Object.hash(
    litProgress,
    leadLines,
    Object.hashAllUnordered(names.entries.map((e) => Object.hash(e.key, e.value))),
    Object.hashAllUnordered(details.entries.map((e) => Object.hash(e.key, e.value))),
    Object.hashAllUnordered(landing.entries.map((e) => Object.hash(e.key, e.value))),
  );

  static bool _same<V>(Map<String, V> a, Map<String, V> b) =>
      a.length == b.length && a.entries.every((e) => b.containsKey(e.key) && b[e.key] == e.value);
}

/// The name's font size on the stage, in stage units, and the detail line's share of it.
const _nameUnits = 26.0;
const _detailShare = 0.7;

/// The least a tag's name may be, in screen pixels, however small the stage is drawn.
const _minNamePx = 11.0;

/// The widest a line of a tag may be before it is cut with an ellipsis, in stage units.
const _maxTextUnits = 250.0;

/// A tag's padding beside and above or below its text, as shares of the name's font size.
const _padXShare = 0.6;
const _padYShare = 0.3;

/// A tag's corner radius as a share of its height: a pill for one line, softer for two.
const _pillShare = 0.5;
const _twoLineShare = 0.3;

/// The space between a tag and the token's head, ring and badge, and a tag's sticker shadow drop, in stage units.
const _gapUnits = 16.0;
const _dropUnits = 4.0;

/// The ink outline of a tag, the lead line's stroke and the landing ring's stroke, in stage units; the least they
/// may be on screen is [_minStrokePx].
const _outlineUnits = 2.0;
const _lineUnits = 5.0;
const _landingStrokeUnits = 4.0;
const _minStrokePx = 1.5;

/// The landing ring's width as a share of a tile's width (it is half as tall), the share it starts at when a player
/// begins to land, and how opaque the soft disc inside it is.
const _landingWidthShare = 0.9;
const _landingStartShare = 0.6;
const _landingDiscAlpha = 0.3;

/// A fill lighter than this (relative luminance) takes ink text; a darker one takes paper.
const _lightFillLuminance = 0.35;

/// Which side of its token a road's tag stands on: -1 left or above, 0 centered, 1 right or below. Chosen so the two
/// tags of a corner (its road and its lane, a tile apart) and the tags of neighboring corners never meet.
const _sides = <String, ({int x, int y})>{
  'cog-hill': (x: -1, y: 0),
  'cog-hill-lane': (x: 1, y: 0),
  'candy-harbour': (x: 1, y: 0),
  'candy-harbour-lane': (x: 0, y: 1),
  'pepper-park': (x: 1, y: 0),
  'pepper-park-lane': (x: -1, y: 0),
  'lantern-ridge': (x: -1, y: 0),
  'lantern-ridge-lane': (x: 0, y: -1),
};

/// The text color for a tag filled with [fill]: ink on a light fill, paper on a dark one.
Color cityOpeningTextOn(Color fill, ToyLook look) =>
    fill.computeLuminance() > _lightFillLuminance ? look.colors.ink : look.colors.paper;

/// One tag laid out: its screen [rect] and its text, already measured.
final class _Tag {
  _Tag(this.token, this.rect, this.name, this.detail);

  final CityTokenScene token;
  final Rect rect;
  final ui.Paragraph name;
  final ui.Paragraph? detail;

  void dispose() {
    name.dispose();
    detail?.dispose();
  }
}

/// Where each landed, named player's tag is on the screen, in [tokens]' order: the single source [paintCityOpening]
/// draws from. [headRadius] is the token's head radius, so a tag keeps clear of the head, its ring and its badge.
List<({String playerId, Rect rect})> cityOpeningTags(
  CityStage stage,
  List<CityTokenScene> tokens,
  CityOpeningMarks marks, {
  required double headRadius,
}) {
  final tags = _layoutTags(stage, tokens, marks, headRadius, (_) => const Color(0xFF000000));
  final result = [for (final tag in tags) (playerId: tag.token.playerId, rect: tag.rect)];
  for (final tag in tags) {
    tag.dispose();
  }
  return result;
}

/// Paints the opening's marks around the map's tokens: the lit roads and the landing rings under them, then
/// [paintTokens] (the caller draws the tokens there), then the lead lines and tags over them. With no [marks] it
/// only calls [paintTokens]. A [colorOf] answer is the player's chosen color; otherwise the seat's.
void paintCityOpening(
  CityOpeningMarks? marks,
  Canvas canvas,
  CityStage stage,
  CityScene scene,
  ToyLook look,
  CityColorOf? colorOf,
  double headRadius,
  void Function() paintTokens,
) {
  if (marks == null) {
    paintTokens();
    return;
  }
  paintCityLitRoads(canvas, stage, scene.tokens, marks.litProgress, colorOf: colorOf);
  for (final token in scene.tokens) {
    _paintLanding(canvas, stage, token, marks.landingOf(token.playerId), _colourOf(token, colorOf));
  }
  paintTokens();
  if (marks.litProgress > 0) paintCityPlazaLabel(canvas, stage, look);
  final tags = _layoutTags(stage, scene.tokens, marks, headRadius, (token) {
    final share = marks.landingOf(token.playerId);
    return cityOpeningTextOn(_colourOf(token, colorOf), look).withValues(alpha: share);
  });
  for (final tag in tags) {
    final share = marks.landingOf(tag.token.playerId);
    final colour = _colourOf(tag.token, colorOf);
    if (marks.leadLines) {
      final head = _headCentre(stage, tag.token, headRadius);
      _paintLead(canvas, stage, tag.rect, head, headRadius, colour.withValues(alpha: share));
    }
    _paintTag(canvas, stage, look, tag, colour, share);
    tag.dispose();
  }
}

Color _colourOf(CityTokenScene token, CityColorOf? colorOf) =>
    colorOf?.call(token.playerId) ?? cityPlayerColour(token.seat);

Offset _footOf(CityStage stage, CityTokenScene token) {
  final cells = cityRoadCells[token.roadId]!;
  return stage.centreOf(cells[token.tilePosition.clamp(0, cells.length - 1)]);
}

Offset _headCentre(CityStage stage, CityTokenScene token, double headRadius) =>
    _footOf(stage, token).translate(0, -headRadius * cityHeadRaiseShare);

double _strokeOf(CityStage stage, double units) => math.max(units * stage.unit, _minStrokePx);

/// One centered line of [text] at [fontPx] in [colour], cut with an ellipsis past [maxWidth], laid out as wide as its
/// text. The caller disposes it.
ui.Paragraph _paragraph(String text, double fontPx, Color colour, double maxWidth) {
  final family = ToyType.frame.body.fontFamily;
  final builder = ui.ParagraphBuilder(
    ui.ParagraphStyle(
      textAlign: ui.TextAlign.center,
      maxLines: 1,
      ellipsis: '…',
      fontFamily: family,
      fontSize: fontPx,
      fontWeight: ui.FontWeight.w700,
    ),
  )..pushStyle(ui.TextStyle(color: colour, fontFamily: family, fontSize: fontPx, fontWeight: ui.FontWeight.w700));
  builder.addText(text);
  final paragraph = builder.build()..layout(ui.ParagraphConstraints(width: maxWidth));
  paragraph.layout(ui.ParagraphConstraints(width: paragraph.longestLine.ceilToDouble() + 1));
  return paragraph;
}

/// The tags of the landed, named players among [tokens], their text in the color [textOf] says. The caller disposes
/// each tag.
List<_Tag> _layoutTags(
  CityStage stage,
  List<CityTokenScene> tokens,
  CityOpeningMarks marks,
  double headRadius,
  Color Function(CityTokenScene token) textOf,
) {
  final nameFont = math.max(_nameUnits * stage.unit, _minNamePx);
  final maxWidth = math.max(_maxTextUnits * stage.unit, nameFont * 8);
  final tags = <_Tag>[];
  for (final token in tokens) {
    final name = marks.names[token.playerId];
    if (name == null || marks.landingOf(token.playerId) <= 0 || !cityRoadCells.containsKey(token.roadId)) continue;
    final text = textOf(token);
    final title = _paragraph('${token.seat + 1} $name', nameFont, text, maxWidth);
    final detailText = marks.details[token.playerId];
    final detail = detailText == null ? null : _paragraph(detailText, nameFont * _detailShare, text, maxWidth);
    final size = ui.Size(
      math.max(title.width, detail?.width ?? 0) + 2 * nameFont * _padXShare,
      title.height + (detail?.height ?? 0) + 2 * nameFont * _padYShare,
    );
    tags.add(_Tag(token, _place(stage, token, size, headRadius), title, detail));
  }
  return tags;
}

/// The rectangle of a tag of [size] beside [token]: on its road's side of the head, ring and badge, and moved back
/// inside the stage when it would leave it.
Rect _place(CityStage stage, CityTokenScene token, ui.Size size, double headRadius) {
  final head = _headCentre(stage, token, headRadius);
  final ring = Rect.fromCircle(center: head, radius: headRadius * cityRingRadiusShare);
  final avoid = ring.expandToInclude(cityBadgeRect(headCentre: head, headRadius: headRadius));
  final gap = _gapUnits * stage.unit;
  final side = _sides[token.roadId] ?? (x: 1, y: 0);
  final left = switch (side.x) {
    < 0 => avoid.left - gap - size.width,
    > 0 => avoid.right + gap,
    _ => head.dx - size.width / 2,
  };
  final top = switch (side.y) {
    < 0 => avoid.top - gap - size.height,
    > 0 => avoid.bottom + gap,
    _ => head.dy - size.height / 2,
  };
  final box = Rect.fromLTWH(left, top, size.width, size.height);
  final bounds = stage.rect;
  final dx = box.left < bounds.left ? bounds.left - box.left : math.min(0.0, bounds.right - box.right);
  final dy = box.top < bounds.top ? bounds.top - box.top : math.min(0.0, bounds.bottom - box.bottom);
  return box.shift(Offset(dx, dy));
}

/// The ring and soft disc under a token that has landed, growing to full size as [share] goes from 0 to 1.
void _paintLanding(Canvas canvas, CityStage stage, CityTokenScene token, double share, Color colour) {
  if (share <= 0 || !cityRoadCells.containsKey(token.roadId)) return;
  final width = stage.tileWidth * _landingWidthShare * (_landingStartShare + (1 - _landingStartShare) * share);
  final oval = Rect.fromCenter(center: _footOf(stage, token), width: width, height: width / 2);
  canvas.drawOval(oval, Paint()..color = colour.withValues(alpha: _landingDiscAlpha * share));
  canvas.drawOval(
    oval,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeOf(stage, _landingStrokeUnits)
      ..color = colour.withValues(alpha: share),
  );
}

/// The short line from the edge of [rect] nearest the head to the head's edge.
void _paintLead(Canvas canvas, CityStage stage, Rect rect, Offset head, double headRadius, Color colour) {
  final nearest = Offset(
    math.min(rect.right, math.max(rect.left, head.dx)),
    math.min(rect.bottom, math.max(rect.top, head.dy)),
  );
  final delta = head - nearest;
  if (delta.distance <= headRadius) return;
  canvas.drawLine(
    nearest,
    head - delta / delta.distance * headRadius,
    Paint()
      ..strokeWidth = _strokeOf(stage, _lineUnits)
      ..strokeCap = StrokeCap.round
      ..color = colour,
  );
}

/// One tag: its sticker shadow, its fill in the player's [colour], its ink outline and its text, all faded in by [share].
void _paintTag(Canvas canvas, CityStage stage, ToyLook look, _Tag tag, Color colour, double share) {
  final rect = tag.rect;
  final detail = tag.detail;
  final body = RRect.fromRectAndRadius(
    rect,
    Radius.circular(rect.height * (detail == null ? _pillShare : _twoLineShare)),
  );
  canvas.drawRRect(
    body.shift(Offset(0, _dropUnits * stage.unit)),
    Paint()..color = CityPalette.shadow.withValues(alpha: share),
  );
  canvas.drawRRect(body, Paint()..color = colour.withValues(alpha: share));
  canvas.drawRRect(
    body,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeOf(stage, _outlineUnits)
      ..color = look.colors.ink.withValues(alpha: share),
  );
  final spare = (rect.height - tag.name.height - (detail?.height ?? 0)) / 2;
  canvas.drawParagraph(tag.name, Offset(rect.center.dx - tag.name.width / 2, rect.top + spare));
  if (detail != null) {
    canvas.drawParagraph(detail, Offset(rect.center.dx - detail.width / 2, rect.top + spare + tag.name.height));
  }
}
