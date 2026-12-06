/// The "Center Plaza" name on the opening's lit-road frames (cleanup1 C6): a paper pill beside the Plaza with a short
/// pointer to the gold ring, drawn after the lit roads so nothing covers it, at the size of the name tags.
///
/// Pure drawing on dart:ui over a [CityStage]. The map's own name pill (city_marks.dart) stays where it is on every
/// other frame, so the in-game map does not change.
library;

import 'dart:math' as math;
import 'dart:ui' show Canvas, Offset, Paint, StrokeCap;

import 'package:toy_look/toy_look.dart';

import 'city_grid.dart';
import 'city_marks.dart';
import 'city_tiles.dart' show cityPlazaFountainCell;

/// The name tags' font size in stage units and the least it may be on screen, in pixels (as in the tags).
const _nameUnits = 26.0;
const _minNamePx = 11.0;

/// The least the label's text may be on a camera view (the joined phone), in logical px: the accepted pictures' text
/// floor, where every text is 14.5 or larger (joined-mockups NOTES, section 2).
const _minCameraNamePx = 14.5;

/// The label's right edge and its middle's height on the stage, in stage units: the free wedge between the Plaza's
/// left road arm and its bottom road column, below every road of the board, so the label is clear of all eight
/// roads at any player count.
const _rightUnits = 690.0;
const _middleUnits = 596.0;

/// The gold ring's half-width as a share of a tile's width (the ring is half as tall), and how far past it the
/// pointer stops.
const _ringHalfShare = 0.8;
const _pointerStopShare = 1.1;

/// The pointer's ink and paper strokes as shares of a tile's width.
const _inkShare = 0.085;
const _paperShare = 0.04;

/// Draws the "Center Plaza" label: its pointer, then its pill.
void paintCityPlazaLabel(Canvas canvas, CityStage stage, ToyLook look) {
  const text = 'Center Plaza';
  final fontUnits = math.max(_nameUnits, (stage.hasCamera ? _minCameraNamePx : _minNamePx) / stage.unit);
  final width = cityPillSize(stage, text, fontUnits).width / stage.unit;
  final middle = Offset(_rightUnits - width / 2, _middleUnits);
  final fountain = stage.centreOf(cityPlazaFountainCell);
  final from = stage.origin + const Offset(_rightUnits, _middleUnits) * stage.unit;
  final across = from - fountain;
  final half = stage.tileWidth * _ringHalfShare;
  final reach = 1 / math.sqrt(math.pow(across.dx / half, 2) + math.pow(across.dy / (half / 2), 2));
  final to = fountain + across * (reach * _pointerStopShare);
  for (final (share, colour) in [(_inkShare, look.colors.ink), (_paperShare, CityPalette.paper)]) {
    canvas.drawLine(
      from,
      to,
      Paint()
        ..strokeWidth = stage.tileWidth * share
        ..strokeCap = StrokeCap.round
        ..color = colour,
    );
  }
  paintCityPill(canvas, stage, look, text, middle, fontUnits);
}
