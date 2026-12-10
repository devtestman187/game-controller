/// The winner structures of a City Rush night: one cosmetic building for each winner of each game, as data. A
/// structure changes no Bolts and no score. This file holds the record, how a round's result picks its kind, where
/// it stands on the 13x13 board, and its JSON; the night keeps the list and the map painters draw it.
library;

import 'package:game_kit/game_kit.dart' show RoundResult;

import 'art/city_grid.dart';
import 'art/city_life_lamps.dart' show cityLampSpots;
import 'art/city_props.dart' show cityTreeCells;
import 'rules.dart';

/// What a structure looks like: a trophy kiosk for any game but Shape Race, or the shape a Shape Race winner built.
enum StructureKind {
  /// A small trophy kiosk in the winner's color: every game except Shape Race.
  trophyKiosk,

  /// A Shape Race winner's finishing piece was a circle.
  shapeCircle,

  /// ... a triangle (3 corners).
  shapeTriangle,

  /// ... a four-cornered piece (square or rectangle).
  shapeQuad,

  /// ... a pentagon.
  shapePentagon,

  /// ... a hexagon.
  shapeHexagon,

  /// ... a piece with seven or more corners, or one this list has no name for.
  shapeOther;

  /// The kind of a built piece with [corners] corners as Shape Race reports it in the `shape` stat: 0 is a circle.
  static StructureKind ofShapeCode(int corners) => switch (corners) {
    0 => shapeCircle,
    3 => shapeTriangle,
    4 => shapeQuad,
    5 => shapePentagon,
    6 => shapeHexagon,
    _ => shapeOther,
  };
}

/// One structure: whose it is, what it is, the board tile it stands on and the game number it was won in.
final class CityStructure {
  /// Creates a structure of [kind] for [ownerId] on [cell], won in game [round] (the first game is 1).
  const CityStructure({required this.ownerId, required this.kind, required this.cell, required this.round});

  /// The winner it belongs to.
  final String ownerId;

  /// What it looks like.
  final StructureKind kind;

  /// The ground tile it stands on.
  final CityCell cell;

  /// The game number of the night it was won in.
  final int round;
}

/// The Shape Race game name in a [RoundResult].
const _shapeRaceGame = 'puzzle';

/// The kind of structure [id] earns in [result]: the shape they built (the `shape` stat) after a Shape Race, else the
/// trophy kiosk. A Shape Race result with no shape stat for [id] also gives the kiosk.
StructureKind structureKindOf(RoundResult result, String id) {
  if (result.game != _shapeRaceGame) return StructureKind.trophyKiosk;
  final code = result.stats[id]?['shape'];
  return code == null ? StructureKind.trophyKiosk : StructureKind.ofShapeCode(code);
}

/// The ground tile for a new structure of the player whose road is [roadId] with [built] tiles built, or null when
/// the board has no free ground. It stands beside the newest built road tile (the Plaza is not one); with none built,
/// beside the cell of the district block nearest the centre. The four sides are tried nearest the board centre first,
/// then lower column, then lower row; with none free the nearest free tile in that same order wins. [taken] holds the
/// cells of the structures already standing. Same inputs, same tile: no clock and no random.
CityCell? structureCell({required String roadId, required int built, required Set<CityCell> taken}) {
  final road = cityRoadCells[roadId];
  if (road == null) return null;
  final newest = built < 1 ? null : road[(built < road.length ? built : road.length - 1) - 1];
  final anchor = newest ?? _districtEdgeCell(roadId);
  final free = _freeGround()..removeAll(taken);
  for (final side in _byCentre(_sidesOf(anchor), anchor)) {
    if (free.contains(side)) return side;
  }
  final nearest = _byCentre([...free], anchor, byAnchor: true);
  return nearest.isEmpty ? null : nearest.first;
}

/// The cell of the district block of [roadId]'s corner that is nearest the board centre.
CityCell _districtEdgeCell(String roadId) {
  final lane = CityRules.standard.laneSuffix;
  final corner = roadId.endsWith(lane) ? roadId.substring(0, roadId.length - lane.length) : roadId;
  final block = cityDistrictBlocks[corner] ?? (gx: 0, gy: 0);
  final cells = [
    for (var dy = 0; dy < 2; dy++)
      for (var dx = 0; dx < 2; dx++) (gx: block.gx + dx, gy: block.gy + dy),
  ];
  return _byCentre(cells, (gx: cityGridSide ~/ 2, gy: cityGridSide ~/ 2)).first;
}

List<CityCell> _sidesOf(CityCell cell) => [
  (gx: cell.gx + 1, gy: cell.gy),
  (gx: cell.gx - 1, gy: cell.gy),
  (gx: cell.gx, gy: cell.gy + 1),
  (gx: cell.gx, gy: cell.gy - 1),
];

/// [cells] ordered nearest the board centre first (or nearest [from] when [byAnchor]), then lower column, then lower row.
List<CityCell> _byCentre(List<CityCell> cells, CityCell from, {bool byAnchor = false}) {
  const centre = (gx: cityGridSide ~/ 2, gy: cityGridSide ~/ 2);
  final target = byAnchor ? from : centre;
  int distance(CityCell c) => (c.gx - target.gx) * (c.gx - target.gx) + (c.gy - target.gy) * (c.gy - target.gy);
  return [...cells]..sort((a, b) {
    final byDistance = distance(a).compareTo(distance(b));
    if (byDistance != 0) return byDistance;
    return a.gx != b.gx ? a.gx.compareTo(b.gx) : a.gy.compareTo(b.gy);
  });
}

/// Every ground tile on the board a structure may stand on: not a road tile, a district block, the Plaza, a tree
/// or a lamp's tile. Fresh on every call.
Set<CityCell> _freeGround() {
  final closed = <CityCell>{
    for (final road in cityRoadCells.values) ...road,
    for (final block in cityDistrictBlocks.values)
      for (var dy = 0; dy < 2; dy++)
        for (var dx = 0; dx < 2; dx++) (gx: block.gx + dx, gy: block.gy + dy),
    ...cityTreeCells(),
    for (final spot in cityLampSpots()) spot.open,
  };
  return {
    for (var gx = 0; gx < cityGridSide; gx++)
      for (var gy = 0; gy < cityGridSide; gy++)
        if (!closed.contains((gx: gx, gy: gy)) && !isCityPlazaCell((gx: gx, gy: gy))) (gx: gx, gy: gy),
  };
}

/// [structure] as JSON.
Map<String, Object?> structureJson(CityStructure structure) => {
  'owner': structure.ownerId,
  'kind': structure.kind.name,
  'gx': structure.cell.gx,
  'gy': structure.cell.gy,
  'round': structure.round,
};

/// The structures [json] holds. An entry that is damaged, names a player not in [owners], an unknown kind, a tile off
/// the board or one already taken is left out: structures are cosmetic, so they never refuse a save. A save from
/// before structures (null) holds none.
List<CityStructure> structuresFromJson(Object? json, List<String> owners) {
  if (json is! List<Object?>) return [];
  final structures = <CityStructure>[];
  final taken = <CityCell>{};
  for (final item in json) {
    if (item is! Map<String, Object?>) continue;
    final owner = item['owner'];
    final kindName = item['kind'];
    final gx = item['gx'];
    final gy = item['gy'];
    final round = item['round'];
    if (owner is! String || kindName is! String || gx is! int || gy is! int || round is! int) continue;
    if (!owners.contains(owner) || round < 1) continue;
    if (gx < 0 || gy < 0 || gx >= cityGridSide || gy >= cityGridSide) continue;
    final kind = StructureKind.values.where((k) => k.name == kindName).firstOrNull;
    if (kind == null || !taken.add((gx: gx, gy: gy))) continue;
    structures.add(CityStructure(ownerId: owner, kind: kind, cell: (gx: gx, gy: gy), round: round));
  }
  return structures;
}
