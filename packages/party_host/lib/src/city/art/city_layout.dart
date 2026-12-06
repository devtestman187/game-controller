/// Where the City Rush board sits on a screen: pure geometry, no drawing (M17 map3 l1).
///
/// The board stands on the isometric stage of `city_grid.dart`: every road tile is a cell of the
/// 13x13 grid, projected onto the screen. The four HUD rooms (title pill, timer dial, legend and
/// locked-in pill) are kept empty of road, Plaza and house tiles.
library;

import 'dart:ui' show Offset, Rect, Size;

import '../board.dart';
import '../rules.dart';
import 'city_grid.dart';

/// Half the side of the timer dial's square room in stage units: the dial's radius.
const _timerDialRadiusUnits = 90.0;

/// The centre of the timer dial in stage units.
const _timerDialCentre = Offset(1782, 126);

/// The rooms the HUD takes in stage units (see the map spec, section a): title pill, timer dial,
/// legend card and locked-in pill. No road, Plaza or house tile may reach into them.
final cityHudRooms = <Rect>[
  const Rect.fromLTWH(48, 36, 640, 82),
  Rect.fromCenter(center: _timerDialCentre, width: _timerDialRadiusUnits * 2, height: _timerDialRadiusUnits * 2),
  const Rect.fromLTWH(48, 780, 360, 150),
  const Rect.fromLTWH(1440, 830, 420, 64),
];

/// [room] (stage units) on the screen of [stage].
Rect cityScreenRect(CityStage stage, Rect room) =>
    Rect.fromPoints(stage.origin + room.topLeft * stage.unit, stage.origin + room.bottomRight * stage.unit);

/// The geometry of one board on one screen size. Build it with [CityLayout.compute]; it is
/// immutable, so a painter can keep it and compare it by identity.
final class CityLayout {
  CityLayout._(this.size, this.stage, this.camera, this._blockOf);

  /// Lays [board] out inside [size] on the isometric stage. Each road's tiles come from
  /// [cityRoadCells]; each district's house block from [cityDistrictBlocks]. A [camera] places the stage on a part of
  /// the board; without one it is fitted to the whole of [size].
  ///
  /// Throws [ArgumentError] when a district is neither a corner nor a lane of [rules], or when
  /// a road isn't [CityRules.roadLength] tiles long.
  factory CityLayout.compute({
    required Size size,
    required Board board,
    required CityRules rules,
    CityCamera? camera,
  }) {
    final blockOf = <String, CityCell>{};
    for (final district in board.districts) {
      if (district.road.length != rules.roadLength) {
        throw ArgumentError.value(district.id, 'board', 'a road must be ${rules.roadLength} tiles long');
      }
      final corner = district.laneOf ?? district.id;
      final block = cityDistrictBlocks[corner];
      if (block == null || !cityRoadCells.containsKey(district.id)) {
        throw ArgumentError.value(district.id, 'board', 'a district must be a corner or a lane beside one');
      }
      blockOf[district.id] = block;
    }
    return CityLayout._(size, CityStage.fit(size, camera: camera), camera, blockOf);
  }

  /// The screen size this layout was made for.
  final Size size;

  /// The isometric stage fitted to [size], or placed by [camera].
  final CityStage stage;

  /// The camera the stage was placed by, or null when it is fitted to [size] (the TV and the host phone).
  final CityCamera? camera;

  final Map<String, CityCell> _blockOf;

  /// The width of one tile's diamond on the screen.
  double get tileSize => stage.tileWidth;

  /// The middle of the Center Plaza.
  Offset get plazaCenter => stage.centreOf((gx: 6, gy: 6));

  /// The middle of tile [index] on road [roadId], 0 being the outer start and the last index
  /// ([CityRules.roadLength] - 1) the road's own Plaza tile.
  ///
  /// Throws [ArgumentError] for an unknown road and [RangeError] for an index off the road.
  Offset tileCenter(String roadId, int index) => stage.centreOf(_cellOf(roadId, index));

  /// The box around the diamond of tile [index] on road [roadId].
  Rect tileRect(String roadId, int index) => _boundsOf([_cellOf(roadId, index)]);

  /// The box around a district's 2x2 block of house tiles; a lane takes its corner's block.
  /// Throws [ArgumentError] for an unknown district.
  Rect districtRect(String districtId) {
    final first = _blockOf[districtId];
    if (first == null) throw ArgumentError.value(districtId, 'districtId', 'no such district on this board');
    return _boundsOf([
      for (var dx = 0; dx < 2; dx++)
        for (var dy = 0; dy < 2; dy++) (gx: first.gx + dx, gy: first.gy + dy),
    ]);
  }

  CityCell _cellOf(String roadId, int index) {
    final road = cityRoadCells[roadId];
    if (road == null) throw ArgumentError.value(roadId, 'roadId', 'no such road on this board');
    RangeError.checkValidIndex(index, road);
    return road[index];
  }

  Rect _boundsOf(List<CityCell> cells) {
    final corners = [for (final cell in cells) ...stage.diamond(cell)];
    return corners.skip(1).fold(Rect.fromPoints(corners.first, corners.first), (bounds, corner) {
      return bounds.expandToInclude(Rect.fromPoints(corner, corner));
    });
  }
}
