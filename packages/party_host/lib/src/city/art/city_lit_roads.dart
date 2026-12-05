/// The opening's "goal" picture (opening1a): every player's whole road, from its start to the Center Plaza, lit in
/// the player's color with chevrons that point toward the Plaza, and a gold ring around the fountain.
///
/// Pure drawing on dart:ui over a [CityStage]; it reads only the tokens, so a corner or lane nobody plays stays dark.
library;

import 'dart:ui' show Canvas, Color, Offset, Paint, PaintingStyle, Path, Rect, StrokeCap, StrokeJoin;

import 'package:toy_look/toy_look.dart';

import 'city_grid.dart';
import 'city_scene.dart';
import 'city_tiles.dart' show cityPlazaFountainCell;

/// How opaque a lit tile is at full progress.
const _fillAlpha = 0.85;

/// A chevron's half-length along the road and half-width across it, and its stroke, as shares of a tile's width.
const _chevronHalfLengthShare = 0.12;
const _chevronHalfWidthShare = 0.17;
const _chevronStrokeShare = 0.05;

/// The Plaza ring around the fountain: its width as a share of a tile's width (the ellipse is half as tall) and its
/// stroke.
const _ringWidthShare = 1.6;
const _ringStrokeShare = 0.07;

/// Paints the road of every player in [tokens], tile by tile from the start to the Plaza, in the player's color
/// ([colorOf] first, then the seat's), at [progress] from 0 (nothing is drawn) to 1 (fully lit); and the Plaza ring.
///
/// A road nobody stands on is not touched, so with fewer than four players the empty corners stay dark.
void paintCityLitRoads(
  Canvas canvas,
  CityStage stage,
  List<CityTokenScene> tokens,
  double progress, {
  CityColorOf? colorOf,
}) {
  if (progress <= 0) return;
  final share = progress.clamp(0.0, 1.0);
  final seen = <String>{};
  final fountain = stage.centreOf(cityPlazaFountainCell);
  for (final token in tokens) {
    final cells = cityRoadCells[token.roadId];
    if (cells == null || !seen.add(token.roadId)) continue;
    final colour = colorOf?.call(token.playerId) ?? cityPlayerColour(token.seat);
    for (final cell in cells) {
      _fillTile(canvas, stage, cell, colour.withValues(alpha: _fillAlpha * share));
    }
    for (var i = 0; i < cells.length; i++) {
      final here = stage.centreOf(cells[i]);
      final target = i + 1 < cells.length ? stage.centreOf(cells[i + 1]) : fountain;
      _chevron(canvas, stage, here, target - here, share);
    }
  }
  _ring(canvas, stage, fountain, share);
}

void _fillTile(Canvas canvas, CityStage stage, CityCell cell, Color colour) {
  canvas.drawPath(Path()..addPolygon(stage.diamond(cell), true), Paint()..color = colour);
}

/// A "V" on [centre] pointing along [along], in paper.
void _chevron(Canvas canvas, CityStage stage, Offset centre, Offset along, double share) {
  if (along.distance == 0) return;
  final forward = along / along.distance;
  final across = Offset(-forward.dy, forward.dx);
  final length = stage.tileWidth * _chevronHalfLengthShare;
  final width = stage.tileWidth * _chevronHalfWidthShare;
  final path = Path()
    ..moveTo(centre.dx - forward.dx * length + across.dx * width, centre.dy - forward.dy * length + across.dy * width)
    ..lineTo(centre.dx + forward.dx * length, centre.dy + forward.dy * length)
    ..lineTo(centre.dx - forward.dx * length - across.dx * width, centre.dy - forward.dy * length - across.dy * width);
  canvas.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stage.tileWidth * _chevronStrokeShare
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = CityPalette.paper.withValues(alpha: share),
  );
}

/// The gold ring around the fountain.
void _ring(Canvas canvas, CityStage stage, Offset fountain, double share) {
  final width = stage.tileWidth * _ringWidthShare;
  canvas.drawOval(
    Rect.fromCenter(center: fountain, width: width, height: width / 2),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stage.tileWidth * _ringStrokeShare
      ..color = CityPalette.gold.withValues(alpha: share),
  );
}
