/// The static day shadows of the city map (map redesign 4d1): houses, big trees and the pond rim cast a skewed violet
/// silhouette, #3B3A8C at 35%, on the ground. They are plain filled paths, never blurred, and drawn only by day. They sit
/// in the static layer, so they read only the fixed block table, the fixed tree cells and the pond, never the board.
///
/// The sun is up and to the left, so every shadow falls to the right and a little down the screen. A shadow is clipped
/// to the board's top, so none hangs over the slab's edge.
library;

import 'dart:ui' show Canvas, Offset, Paint, Path;

import 'package:toy_look/toy_look.dart' show ToyLight;

import 'city_grid.dart';

/// The shadow colour: #3B3A8C at 35% (alpha 0x59 of 255), from ToyLight.
const cityShadowColour = ToyLight.shadowViolet;

/// How far a shadow reaches along the grid's x axis (screen right and down) per tile of the thing's height.
const cityShadowReachPerHeight = 1.5;

/// The convex hull of [points] (Andrew's monotone chain), as a closed path in one fixed winding, so several hulls
/// drawn as one path never cancel each other out.
Path _hull(List<Offset> points) {
  final sorted = [...points]..sort((a, b) => a.dx != b.dx ? a.dx.compareTo(b.dx) : a.dy.compareTo(b.dy));
  double cross(Offset o, Offset a, Offset b) => (a.dx - o.dx) * (b.dy - o.dy) - (a.dy - o.dy) * (b.dx - o.dx);
  final lower = <Offset>[];
  for (final p in sorted) {
    while (lower.length >= 2 && cross(lower[lower.length - 2], lower.last, p) <= 0) {
      lower.removeLast();
    }
    lower.add(p);
  }
  final upper = <Offset>[];
  for (final p in sorted.reversed) {
    while (upper.length >= 2 && cross(upper[upper.length - 2], upper.last, p) <= 0) {
      upper.removeLast();
    }
    upper.add(p);
  }
  lower.removeLast();
  upper.removeLast();
  return Path()..addPolygon([...lower, ...upper], true);
}

/// The shadow of a box standing on the tile [cell] and [heightTiles] tall: the tile's diamond swept along the sun's
/// direction by [cityShadowReachPerHeight] times the height, as one path.
Path cityBoxShadow(CityStage stage, CityCell cell, double heightTiles) {
  final reach = cityShadowReachPerHeight * heightTiles;
  final gx = cell.gx.toDouble(), gy = cell.gy.toDouble();
  return _hull([
    for (final corner in [(gx, gy), (gx + 1, gy), (gx + 1, gy + 1), (gx, gy + 1)]) ...[
      stage.project(corner.$1, corner.$2),
      stage.project(corner.$1 + reach, corner.$2),
    ],
  ]);
}

/// The shadow of the pond rim: the pond's outline (grid coordinates) moved [shift] tiles along the sun's direction. The
/// water is drawn over it, so only a crescent on the sunny side's far edge shows.
Path cityRimShadow(CityStage stage, List<Offset> outline, double shift) {
  final path = Path();
  for (var i = 0; i < outline.length; i++) {
    final p = stage.project(outline[i].dx + shift, outline[i].dy);
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  return path..close();
}

/// Fills [shadow] with the shadow colour, clipped to the board's top. Hard edged: no blur, no mask filter.
void paintCityShadow(Canvas canvas, CityStage stage, Path shadow) {
  final last = cityGridSide.toDouble();
  final board = Path()
    ..addPolygon([
      stage.project(0, 0),
      stage.project(last, 0),
      stage.project(last, last),
      stage.project(0, last),
    ], true);
  canvas
    ..save()
    ..clipPath(board)
    ..drawPath(shadow, Paint()..color = cityShadowColour)
    ..restore();
}
