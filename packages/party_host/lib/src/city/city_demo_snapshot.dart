/// A City Rush snapshot made for show, not for a night (startseq): the title scene's built roads and the map lobby's
/// tokens. It is internal to the package; nothing exports it.
library;

import 'art/city_grid.dart' show cityRoadIds;
import 'art/city_scene.dart';
import 'board.dart';
import 'city_night.dart' show boardOf;
import 'rules.dart';

/// The index of the Plaza tile on a road: the last tile, where a token has arrived.
int get _plazaIndex => CityRules.standard.roadLength - 1;

/// The snapshot of the standard board that shows [builtPerRoad] and [lobbyPlayerIds].
///
/// [builtPerRoad] maps a seat (0 to 7, in [cityRoadIds] order: the four corners, then their lanes) to how many tiles of
/// its road are built, so the road's tiles and lamps show built. A road needs a token on it to draw as built, so each
/// such road without a lobby player gets one demo token: an away (dimmed) token with the id `demo:<roadId>`, standing
/// on the last built tile. It is not invisible; a caller that wants no characters at all lights lamps with the map's
/// `lampLit` instead.
///
/// [lobbyPlayerIds] are the players waiting in the lobby, in seat order: player i gets seat i. Each token stands on the
/// Plaza tile of that seat's road, unseated from the walk (no road built). The map draws it in the seat's color, or the
/// color the map's `colorOf` gives that player.
///
/// Throws [ArgumentError] for more than 8 lobby players, a repeated player id, or a seat outside 0 to 7.
CitySnapshot cityDemoSnapshot({Map<int, int> builtPerRoad = const {}, List<String> lobbyPlayerIds = const []}) {
  final seats = cityRoadIds.length;
  if (lobbyPlayerIds.length > seats) {
    throw ArgumentError.value(lobbyPlayerIds, 'lobbyPlayerIds', 'a night seats at most $seats players');
  }
  if (lobbyPlayerIds.toSet().length != lobbyPlayerIds.length) {
    throw ArgumentError.value(lobbyPlayerIds, 'lobbyPlayerIds', 'a player id must be listed only once');
  }
  for (final seat in builtPerRoad.keys) {
    if (seat < 0 || seat >= seats) {
      throw ArgumentError.value(builtPerRoad, 'builtPerRoad', 'seat $seat is not 0 to ${seats - 1}');
    }
  }
  final tokens = <Token>[
    for (var seat = 0; seat < lobbyPlayerIds.length; seat++)
      Token(playerId: lobbyPlayerIds[seat], roadId: cityRoadIds[seat], tilePosition: _plazaIndex),
  ];
  final tilesBuilt = <String, int>{};
  for (final entry in builtPerRoad.entries) {
    final roadId = cityRoadIds[entry.key];
    tilesBuilt[roadId] = entry.value;
    if (entry.key < lobbyPlayerIds.length) continue;
    tokens.add(
      Token(
        playerId: 'demo:$roadId',
        roadId: roadId,
        tilePosition: (entry.value - 1).clamp(0, _plazaIndex),
        absent: true,
      ),
    );
  }
  return CitySnapshot(
    board: boardOf(CityRules.standard),
    rules: CityRules.standard,
    tilesBuilt: tilesBuilt,
    tokens: tokens,
    bolts: null,
    hasRoadworks: false,
  );
}
