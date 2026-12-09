/// The City Rush board as a 13x13 grid of tiles, the tables that place the roads, districts and
/// Plaza on it, and the 2:1 isometric projection that draws it on a screen (M17 map3 g1).
///
/// Pure geometry on dart:ui: no widgets and no drawing. Nothing imports this file yet; the map
/// painters move onto it in later jobs.
library;

import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import '../rules.dart';

/// One tile of the board: column [gx] and row [gy], both 0 to [cityGridSide] - 1.
typedef CityCell = ({int gx, int gy});

/// Tiles along each side of the board.
const cityGridSide = 13;

/// Width of the design stage in units. The board is laid out on this and scaled to the screen.
const cityStageWidth = 1920.0;

/// Height of the design stage in units.
const cityStageHeight = 1080.0;

/// Width of one tile's diamond top in units. The diamond is 2:1, so it is half as tall.
const cityTileUnits = 129.5;

/// The vertical center of the board in design units. The top vertex sits at 500 - 420.875 = 79.125, low enough that
/// the top district's lamp disc (half a tile up and 14 units in radius) stays on the stage; the bottom vertex sits at
/// 920.875, just above the Bolts strip (y 930); the side vertices sit at x 118.25 and 1801.75.
const cityBoardCentreY = 500.0;

/// Horizontal center of the stage in design units, where the apex of tile (0, 0) sits.
const _stageCenterX = cityStageWidth / 2;

/// Horizontal step of one tile in design units: half a tile's width, per tile of x or y.
const _isoStepX = cityTileUnits / 2;

/// Vertical step of one tile in design units: half a tile's height, per tile of x or y.
const _isoStepY = cityTileUnits / 4;

/// Divides the board's tile span into the rise from its center to its apex: 13 tiles of
/// [cityTileUnits] over 4 gives 420.875 units, the 2:1 diamond's half-height for the whole board.
const _boardRiseDivisor = 4.0;

/// First and last tile index of the Center Plaza along each axis (a 3x3 block).
const _plazaFirst = 5;
const _plazaLast = 7;

/// Where the rule's road of each corner runs: five outside tiles, then the Plaza tile it ends on.
/// Each lane runs beside its corner's road and enters the Plaza on a side-middle tile.
const cityRoadCells = <String, List<CityCell>>{
  'cog-hill': [(gx: 3, gy: 2), (gx: 3, gy: 3), (gx: 4, gy: 3), (gx: 4, gy: 4), (gx: 4, gy: 5), (gx: 5, gy: 5)],
  'candy-harbour': [(gx: 9, gy: 2), (gx: 9, gy: 3), (gx: 8, gy: 3), (gx: 8, gy: 4), (gx: 8, gy: 5), (gx: 7, gy: 5)],
  'pepper-park': [(gx: 9, gy: 10), (gx: 9, gy: 9), (gx: 8, gy: 9), (gx: 8, gy: 8), (gx: 8, gy: 7), (gx: 7, gy: 7)],
  'lantern-ridge': [(gx: 3, gy: 10), (gx: 3, gy: 9), (gx: 4, gy: 9), (gx: 4, gy: 8), (gx: 4, gy: 7), (gx: 5, gy: 7)],
  'cog-hill-lane': [(gx: 4, gy: 2), (gx: 5, gy: 2), (gx: 5, gy: 3), (gx: 5, gy: 4), (gx: 6, gy: 4), (gx: 6, gy: 5)],
  'candy-harbour-lane': [
    (gx: 10, gy: 4),
    (gx: 9, gy: 4),
    (gx: 9, gy: 5),
    (gx: 9, gy: 6),
    (gx: 8, gy: 6),
    (gx: 7, gy: 6),
  ],
  'pepper-park-lane': [
    (gx: 8, gy: 10),
    (gx: 7, gy: 10),
    (gx: 7, gy: 9),
    (gx: 7, gy: 8),
    (gx: 6, gy: 8),
    (gx: 6, gy: 7),
  ],
  'lantern-ridge-lane': [
    (gx: 2, gy: 8),
    (gx: 3, gy: 8),
    (gx: 3, gy: 7),
    (gx: 3, gy: 6),
    (gx: 4, gy: 6),
    (gx: 5, gy: 6),
  ],
};

/// The top-left tile of each corner's 2x2 district of houses and trees.
const cityDistrictBlocks = <String, CityCell>{
  'cog-hill': (gx: 0, gy: 0),
  'candy-harbour': (gx: 11, gy: 0),
  'pepper-park': (gx: 11, gy: 11),
  'lantern-ridge': (gx: 0, gy: 11),
};

/// Every road id in seat order: the four corners, then their four lanes.
final cityRoadIds = <String>[
  ...CityRules.standard.corners,
  for (final corner in CityRules.standard.corners) '$corner${CityRules.standard.laneSuffix}',
];

/// The seat (0 to 7) that owns [roadId], in [cityRoadIds] order.
///
/// Throws an [ArgumentError] when [roadId] names no road on the board.
int citySeatOf(String roadId) {
  final seat = cityRoadIds.indexOf(roadId);
  if (seat < 0) {
    throw ArgumentError.value(roadId, 'roadId', 'is not a city road');
  }
  return seat;
}

/// Whether [cell] lies in the 3x3 Center Plaza.
bool isCityPlazaCell(CityCell cell) {
  bool inPlaza(int index) => index >= _plazaFirst && index <= _plazaLast;
  return inPlaza(cell.gx) && inPlaza(cell.gy);
}

/// A camera on the board (opening1b): where the stage lands on a screen when it is not simply fitted to it. [focus] is
/// the point of the stage, in stage units, that is drawn at [at] on the screen, and one tile's diamond is [tileWidth]
/// wide. [visible] is the part of the screen that is free of buttons: what a mark may not leave. Without a camera the
/// stage is fitted to the screen, as the TV and the host phone draw it.
final class CityCamera {
  /// Creates a camera: [focus] (stage units) drawn at [at] (screen px), tiles [tileWidth] px wide.
  const CityCamera({required this.tileWidth, required this.focus, required this.at, this.visible});

  /// The width of one tile's diamond on the screen.
  final double tileWidth;

  /// The point of the stage, in stage units, that [at] shows.
  final Offset focus;

  /// Where on the screen [focus] is drawn.
  final Offset at;

  /// The screen part free of buttons, or null for the whole screen.
  final Rect? visible;

  /// The camera [t] of the way from [a] to [b] (0 is [a], 1 is [b]); [visible] is [b]'s.
  static CityCamera lerp(CityCamera a, CityCamera b, double t) {
    if (t >= 1) return b;
    return CityCamera(
      tileWidth: a.tileWidth + (b.tileWidth - a.tileWidth) * t,
      focus: Offset.lerp(a.focus, b.focus, t)!,
      at: Offset.lerp(a.at, b.at, t)!,
      visible: b.visible,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CityCamera &&
      other.tileWidth == tileWidth &&
      other.focus == focus &&
      other.at == at &&
      other.visible == visible;

  @override
  int get hashCode => Object.hash(tileWidth, focus, at, visible);
}

/// The middle of [cell] in stage units, whatever the screen.
Offset cityCellCentreUnits(CityCell cell) {
  final stage = CityStage.fit(const Size(cityStageWidth, cityStageHeight));
  return stage.centreOf(cell);
}

/// The design stage scaled and centered on a screen of [size]: its scale, where its top left
/// corner lands, and the projection from tile coordinates to screen positions.
final class CityStage {
  const CityStage._({required this.size, required this.unit, required this.origin, this.hasCamera = false});

  /// Fits the design stage into [size], keeping its 16:9 shape and centering it. The spare bands
  /// are left for the backdrop. With a [camera] the stage is placed as it says instead.
  factory CityStage.fit(Size size, {CityCamera? camera}) {
    if (camera != null) {
      final unit = camera.tileWidth / cityTileUnits;
      return CityStage._(size: size, unit: unit, origin: camera.at - camera.focus * unit, hasCamera: true);
    }
    final unit = math.min(size.width / cityStageWidth, size.height / cityStageHeight);
    final origin = Offset((size.width - cityStageWidth * unit) / 2, (size.height - cityStageHeight * unit) / 2);
    return CityStage._(size: size, unit: unit, origin: origin);
  }

  /// Whether a [CityCamera] placed this stage (the joined phone's map) and not the screen's fit (the TV and the host
  /// phone).
  final bool hasCamera;

  /// The screen size this stage was fitted to.
  final Size size;

  /// Screen pixels per design unit: the stage's scale.
  final double unit;

  /// Where the stage's top left corner lands on the screen.
  final Offset origin;

  /// The stage's rectangle on the screen.
  Rect get rect => Rect.fromLTWH(origin.dx, origin.dy, cityStageWidth * unit, cityStageHeight * unit);

  /// The width of one tile's diamond on the screen.
  double get tileWidth => cityTileUnits * unit;

  /// Screen position of the point at tile coordinates [gx], [gy], raised [height] tiles.
  ///
  /// The apex of tile (0, 0) sits at the stage's center x, and [gx] runs down and to the right.
  Offset project(double gx, double gy, [double height = 0]) {
    final boardTop = cityBoardCentreY - cityGridSide * cityTileUnits / _boardRiseDivisor;
    final x = _stageCenterX + (gx - gy) * _isoStepX;
    final y = boardTop + (gx + gy) * _isoStepY - height * cityTileUnits;
    return origin + Offset(x, y) * unit;
  }

  /// Screen position of the center of [cell].
  Offset centreOf(CityCell cell) => project(cell.gx + 0.5, cell.gy + 0.5);

  /// The four corners of [cell]'s diamond on the screen, from the top corner clockwise: top,
  /// right, bottom, left. [height] raises the whole diamond, in tiles.
  List<Offset> diamond(CityCell cell, [double height = 0]) {
    final gx = cell.gx.toDouble();
    final gy = cell.gy.toDouble();
    return [
      project(gx, gy, height),
      project(gx + 1, gy, height),
      project(gx + 1, gy + 1, height),
      project(gx, gy + 1, height),
    ];
  }
}
