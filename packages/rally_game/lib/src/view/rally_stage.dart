/// The Wind-Up Rally board on a screen: the same 2:1 isometric projection as the City Rush
/// board, with Rally's 14-tile side. Pure geometry on dart:ui.
library;

import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import '../sim/rally_rules.dart';

/// Width of the design stage in units. The board is laid out on this and scaled to the screen.
const rallyStageWidth = 1920.0;

/// Height of the design stage in units.
const rallyStageHeight = 1080.0;

/// Width of one tile's diamond top in units. The diamond is 2:1, so it is half as tall.
const rallyTileUnits = 129.5;

/// Horizontal step of one tile in design units: half a tile's width, per tile of x or y.
const rallyIsoStepX = rallyTileUnits / 2;

/// Vertical step of one tile in design units: half a tile's height, per tile of x or y.
const rallyIsoStepY = rallyTileUnits / 4;

/// Divides the board's tile span into the rise from its center to its apex.
const rallyBoardRiseDivisor = 4.0;

/// The vertical center of the board in design units.
const rallyBoardCentreY = 500.0;

/// The design stage scaled and centered on a screen: its scale, where its top left corner
/// lands, and the projection from tile coordinates to screen positions.
final class RallyStage {
  const RallyStage._({required this.size, required this.unit, required this.origin});

  /// Fits the design stage into [size], keeping its 16:9 shape and centering it.
  factory RallyStage.fit(Size size) {
    final unit = math.min(size.width / rallyStageWidth, size.height / rallyStageHeight);
    final origin = Offset((size.width - rallyStageWidth * unit) / 2, (size.height - rallyStageHeight * unit) / 2);
    return RallyStage._(size: size, unit: unit, origin: origin);
  }

  /// The screen size this stage was fitted to.
  final Size size;

  /// Screen pixels per design unit: the stage's scale.
  final double unit;

  /// Where the stage's top left corner lands on the screen.
  final Offset origin;

  /// The stage's rectangle on the screen.
  Rect get rect => Rect.fromLTWH(origin.dx, origin.dy, rallyStageWidth * unit, rallyStageHeight * unit);

  /// The width of one tile's diamond on the screen.
  double get tileWidth => rallyTileUnits * unit;

  /// Screen position of the point at tile coordinates [tx], [ty], raised [height] tiles.
  ///
  /// The apex of tile (0, 0) sits at the stage's center x, and [tx] runs down and to the right.
  Offset project(double tx, double ty, [double height = 0]) {
    final boardTop = rallyBoardCentreY - RallyRules.boardTiles * rallyTileUnits / rallyBoardRiseDivisor;
    final x = rallyStageWidth / 2 + (tx - ty) * rallyIsoStepX;
    final y = boardTop + (tx + ty) * rallyIsoStepY - height * rallyTileUnits;
    return origin + Offset(x, y) * unit;
  }
}
