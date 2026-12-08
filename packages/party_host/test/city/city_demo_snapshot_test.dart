import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_life_lamps.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart' show cityPlazaTileIndex;
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:party_host/src/city/rules.dart';

/// cityDemoSnapshot (startseq slice 1): a snapshot of the standard board for the title scene and the map lobby.
/// Seats follow the city's road order: cog-hill, candy-harbour, pepper-park, lantern-ridge, then their lanes.

Set<String> _litLamps(CitySnapshot snapshot) {
  final built = cityLampBuilt(CityScene.from(snapshot));
  return {
    for (final spot in cityLampSpots())
      if ((built[spot.roadId] ?? 0) > spot.tileIndex) cityLampKey(spot.roadId, spot.tileIndex),
  };
}

void main() {
  test('with no arguments: the standard board, no tokens, nothing built, no lit lamps, no Bolts strip', () {
    final snapshot = cityDemoSnapshot();
    expect(snapshot.rules, same(CityRules.standard));
    expect(snapshot.board.districts.map((d) => d.id), [
      'cog-hill',
      'candy-harbour',
      'pepper-park',
      'lantern-ridge',
      'cog-hill-lane',
      'candy-harbour-lane',
      'pepper-park-lane',
      'lantern-ridge-lane',
    ]);
    expect(snapshot.tokens, isEmpty);
    expect(snapshot.tilesBuilt, isEmpty);
    expect(snapshot.bolts, isNull);
    expect(snapshot.hasRoadworks, isFalse);
    expect(_litLamps(snapshot), isEmpty);
  });

  test('builtPerRoad {0: 6} builds seat 0 (cog-hill) to 6 and lights its lamps on tiles 0, 2 and 4', () {
    final snapshot = cityDemoSnapshot(builtPerRoad: const {0: 6});
    expect(snapshot.tilesBuilt, {'cog-hill': 6});
    final lit = _litLamps(snapshot);
    final cogSpots = cityLampSpots().where((s) => s.roadId == 'cog-hill').toList();
    expect(cogSpots, isNotEmpty);
    expect(lit, {for (final s in cogSpots) cityLampKey(s.roadId, s.tileIndex)});
    // No lobby players, so the one demo token is an away (dimmed) token that only seats the road.
    expect(snapshot.tokens.single.roadId, 'cog-hill');
    expect(snapshot.tokens.single.absent, isTrue);
  });

  test('builtPerRoad {0: 3, 2: 1} lights only the lamps below each road\'s count', () {
    final snapshot = cityDemoSnapshot(builtPerRoad: const {0: 3, 2: 1});
    expect(_litLamps(snapshot), {
      for (final s in cityLampSpots())
        if ((s.roadId == 'cog-hill' && s.tileIndex < 3) || (s.roadId == 'pepper-park' && s.tileIndex < 1))
          cityLampKey(s.roadId, s.tileIndex),
    });
  });

  test('3 lobby players: 3 tokens, one per seat in order, on Plaza cells, nothing built, no lit lamps', () {
    final snapshot = cityDemoSnapshot(lobbyPlayerIds: const ['ann', 'bo', 'cy']);
    expect(snapshot.tokens.map((t) => t.playerId), ['ann', 'bo', 'cy']);
    expect(snapshot.tokens.map((t) => t.roadId), ['cog-hill', 'candy-harbour', 'pepper-park']);
    for (final token in snapshot.tokens) {
      expect(token.tilePosition, cityPlazaTileIndex);
      expect(token.absent, isFalse);
      expect(isCityPlazaCell(cityRoadCells[token.roadId]![token.tilePosition]), isTrue, reason: token.playerId);
    }
    expect(snapshot.tilesBuilt, isEmpty, reason: 'no seat is walked: nothing is built');
    expect(_litLamps(snapshot), isEmpty);
    // The scene seats each token on its own seat.
    expect(CityScene.from(snapshot).tokens.map((t) => t.seat), [0, 1, 2]);
  });

  test('lobby players and builtPerRoad together: a built road with a lobby player keeps that player\'s token only', () {
    final snapshot = cityDemoSnapshot(builtPerRoad: const {0: 6, 3: 6}, lobbyPlayerIds: const ['ann']);
    expect(snapshot.tokens.where((t) => t.roadId == 'cog-hill').map((t) => t.playerId), ['ann']);
    expect(snapshot.tokens.where((t) => t.roadId == 'lantern-ridge'), hasLength(1));
    expect(snapshot.tilesBuilt, {'cog-hill': 6, 'lantern-ridge': 6});
  });

  test('more than 8 lobby players or a seat outside 0..7 is rejected', () {
    expect(() => cityDemoSnapshot(lobbyPlayerIds: [for (var i = 0; i < 9; i++) 'p$i']), throwsArgumentError);
    expect(() => cityDemoSnapshot(builtPerRoad: const {8: 1}), throwsArgumentError);
    expect(() => cityDemoSnapshot(lobbyPlayerIds: const ['a', 'a']), throwsArgumentError);
  });
}
