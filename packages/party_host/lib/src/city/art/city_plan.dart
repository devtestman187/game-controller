/// The tiles a joined phone has planned (opening1b): the next tiles of a player's road, tinted in the road owner's color with a
/// dashed edge, and an "Up to here" chip with a tail on the first of them.
///
/// Pure drawing and geometry on dart:ui over a [CityStage]; [CityOverlayPainter] calls these between the road tiles and the
/// tokens. Without a [CityPlan] the map is painted as before.
library;

import 'dart:math' as math;
import 'dart:ui' show Canvas, Color, Offset, Paint, PaintingStyle, Path, PathOperation, Radius, RRect, Rect;

import 'package:flutter/painting.dart' show FontWeight, TextDirection, TextPainter, TextSpan;
import 'package:toy_look/toy_look.dart';

import 'city_grid.dart';

/// The planned tiles' fill over the tile under it, the dash and the gap of the edge as shares of a tile's width, and the
/// edge's stroke as a share of it (never under [_minStrokePx]).
const _tintAlpha = 0.55;
const _dashShare = 0.1;
const _gapShare = 0.06;
const _strokeShare = 0.035;
const _minStrokePx = 1.5;

/// The chip's font size and padding in screen px, its tail's length and half-width, and the space kept round it.
const _chipFontPx = 15.0;
const _chipPadX = 12.0;
const _chipPadY = 4.0;
const _tailLengthPx = 9.0;
const _tailHalfPx = 6.0;
const _chipMarginPx = 4.0;

/// How the plan's tiles are named: the first tile of the plan on road [roadId] is [first], [count] tiles long.
final class CityPlan {
  /// Plans [count] tiles of road [roadId] from tile [first], with the chip reading [label]. The tiles take the color of the
  /// road's owner, as the built tiles' studs do.
  const CityPlan({required this.roadId, required this.first, required this.count, required this.label});

  /// The road the tiles are on.
  final String roadId;

  /// The index of the first planned tile: the tile after the built ones.
  final int first;

  /// How many tiles are planned.
  final int count;

  /// The chip's words.
  final String label;

  /// The planned tiles' indexes on the road: none past the last tile before the Plaza (the Plaza is never built on).
  List<int> get indexes {
    final last = (cityRoadCells[roadId]?.length ?? 0) - 1;
    return [
      for (var i = first; i < first + count && i < last; i++)
        if (i >= 0) i,
    ];
  }

  @override
  bool operator ==(Object other) =>
      other is CityPlan &&
      other.roadId == roadId &&
      other.first == first &&
      other.count == count &&
      other.label == label;

  @override
  int get hashCode => Object.hash(roadId, first, count, label);
}

/// Where the chip of [plan] goes: its body and the tip of its tail, on the screen of [stage]. The tip is the first planned
/// tile's middle. The body is above it, moved sideways and then up until it covers none of [avoid] (the tokens), and kept
/// inside [bounds] (the screen part free of buttons). Null when nothing is planned.
({Rect body, Offset tip})? cityPlanChip(CityStage stage, CityPlan plan, {List<Rect> avoid = const [], Rect? bounds}) {
  final indexes = plan.indexes;
  if (indexes.isEmpty) return null;
  final tip = stage.centreOf(cityRoadCells[plan.roadId]![indexes.first]);
  final text = _text(plan.label, const Color(0xFF000000));
  final width = text.width + 2 * _chipPadX;
  final height = text.height + 2 * _chipPadY;
  text.dispose();
  final area = bounds ?? Offset.zero & stage.size;
  final home = Rect.fromLTWH(tip.dx - width / 2, tip.dy - _tailLengthPx - height, width, height);
  Rect inside(Rect rect) => rect.shift(
    Offset(
      math.max(area.left + _chipMarginPx - rect.left, math.min(0, area.right - _chipMarginPx - rect.right)),
      math.max(area.top + _chipMarginPx - rect.top, math.min(0, area.bottom - _chipMarginPx - rect.bottom)),
    ),
  );
  bool clear(Rect rect) => avoid.every((token) => !rect.overlaps(token.inflate(_chipMarginPx / 2)));
  final step = width / 2 + _chipMarginPx;
  for (final up in [0.0, height + _chipMarginPx, 2 * (height + _chipMarginPx)]) {
    for (final side in [0.0, -1.0, 1.0, -2.0, 2.0]) {
      final candidate = inside(home.shift(Offset(side * step, -up)));
      if (clear(candidate)) return (body: candidate, tip: tip);
    }
  }
  return (body: inside(home), tip: tip);
}

/// Paints the planned tiles of [plan]: each a tint of [color] over the tile, with a dashed edge in [color].
void paintCityPlanTiles(Canvas canvas, CityStage stage, CityPlan plan, Color color) {
  final stroke = math.max(_minStrokePx, stage.tileWidth * _strokeShare);
  for (final index in plan.indexes) {
    final diamond = Path()..addPolygon(stage.diamond(cityRoadCells[plan.roadId]![index]), true);
    canvas.drawPath(diamond, Paint()..color = color.withValues(alpha: _tintAlpha));
    canvas.drawPath(
      _dashed(diamond, stage.tileWidth * _dashShare, stage.tileWidth * _gapShare),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = color,
    );
  }
}

/// Paints the "Up to here" chip of [plan] where [cityPlanChip] puts it: a pill with a tail to the first planned tile.
void paintCityPlanChip(
  Canvas canvas,
  CityStage stage,
  ToyLook look,
  CityPlan plan, {
  List<Rect> avoid = const [],
  Rect? bounds,
}) {
  final chip = cityPlanChip(stage, plan, avoid: avoid, bounds: bounds);
  if (chip == null) return;
  final body = chip.body;
  final round = RRect.fromRectAndRadius(body, Radius.circular(body.height / 2));
  final tailX = chip.tip.dx.clamp(body.left + body.height / 2, body.right - body.height / 2);
  final tail = Path()
    ..moveTo(tailX - _tailHalfPx, body.bottom - 1)
    ..lineTo(tailX + _tailHalfPx, body.bottom - 1)
    ..lineTo(chip.tip.dx, chip.tip.dy)
    ..close();
  final shape = Path.combine(PathOperation.union, Path()..addRRect(round), tail);
  canvas.drawPath(shape.shift(const Offset(0, 3)), Paint()..color = CityPalette.shadow);
  toyShape(
    canvas,
    shape,
    look.colors.star,
    ToyShapeStyle(ink: look.colors.ink, outlineWidth: look.sizes.outlineWidth, shadowAlpha: 0),
    shade: look.shade,
  );
  final text = _text(plan.label, look.colors.ink);
  text.paint(canvas, body.center - Offset(text.width / 2, text.height / 2));
  text.dispose();
}

TextPainter _text(String text, Color ink) => TextPainter(
  text: TextSpan(
    text: text,
    style: ToyType.frame.body.copyWith(color: ink, fontSize: _chipFontPx, fontWeight: FontWeight.w700),
  ),
  textDirection: TextDirection.ltr,
)..layout();

/// [path] cut into dashes of [dash] length with [gap] between them.
Path _dashed(Path path, double dash, double gap) {
  final out = Path();
  for (final metric in path.computeMetrics()) {
    for (var at = 0.0; at < metric.length; at += dash + gap) {
      out.addPath(metric.extractPath(at, math.min(at + dash, metric.length)), Offset.zero);
    }
  }
  return out;
}
