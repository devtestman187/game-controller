import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/city_snapshot.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/city/stubs.dart';

import 'city_art_support.dart';

/// A two-player night after two stub rounds: p1 holds 10 Bolts and p2 holds 6, enough for p1 to build two tiles.
CityNight _nightWithBolts() {
  final night = CityNight.start(playerIds: const ['p1', 'p2']);
  night.applyRound(const StubRoundPlacing());
  night.applyRound(const StubRoundPlacing());
  return night;
}

/// The token of [playerId] as the scene draws it.
CityTokenScene _sceneToken(CitySnapshot snapshot, String playerId) =>
    CityScene.from(snapshot).tokens.singleWhere((token) => token.playerId == playerId);

/// The layout of [night]'s board on the TV room, so tile centres can be compared.
CityLayout _layoutOf(CityNight night) => CityLayout.compute(size: tvSize, board: night.board, rules: night.rules);

void main() {
  group('a token stands on the last built tile of its road, max(0, built - 1)', () {
    test('after a build of two and three crew tiles, p1 stands on tile 1 and p2 on tile 2', () {
      final night = _nightWithBolts();
      night.build('p1', 2);
      for (var i = 0; i < 3; i++) {
        night.crewBuild('p2');
      }
      final snapshot = citySnapshot(night);
      final layout = _layoutOf(night);

      final p1 = _sceneToken(snapshot, 'p1');
      final p2 = _sceneToken(snapshot, 'p2');
      expect(night.tilesBuilt('p1'), 2);
      expect(p1.tilePosition, 1, reason: 'two built tiles, so the token is on the second');
      expect(night.tilesBuilt('p2'), 3);
      expect(p2.tilePosition, 2, reason: 'three built tiles, so the token is on the third');

      for (final token in [p1, p2]) {
        final built = night.tilesBuilt(token.playerId);
        final lastBuilt = layout.tileCenter(token.roadId, built - 1);
        final nextUnbuilt = layout.tileCenter(token.roadId, built);
        expect(layout.tileCenter(token.roadId, token.tilePosition), lastBuilt, reason: '${token.playerId} centre');
        expect(
          layout.tileCenter(token.roadId, token.tilePosition),
          isNot(nextUnbuilt),
          reason: '${token.playerId} next',
        );
      }
    });

    test('with no tile built, the token stands on tile 0', () {
      final night = _nightWithBolts();
      final snapshot = citySnapshot(night);

      expect(night.tilesBuilt('p1'), 0);
      expect(_sceneToken(snapshot, 'p1').tilePosition, 0);
      expect(_sceneToken(snapshot, 'p2').tilePosition, 0);
    });

    test('six tiles built put p1 on the Plaza, the last tile of the road', () {
      final night = _nightWithBolts();
      night.build('p1', 2);
      for (var i = 0; i < 4; i++) {
        night.crewBuild('p1');
      }
      final token = _sceneToken(citySnapshot(night), 'p1');
      final plazaIndex = night.rules.roadLength - 1;

      expect(night.tilesBuilt('p1'), night.rules.roadLength);
      expect(token.tilePosition, plazaIndex, reason: 'six built tiles, so the token is on the Plaza');
      // Each road's own Plaza tile is its last tile, so its centre is not the tile before it.
      final layout = _layoutOf(night);
      expect(layout.tileCenter(token.roadId, plazaIndex), isNot(layout.tileCenter(token.roadId, plazaIndex - 1)));
    });
  });

  test('the render fixture rule puts a token on the last built tile, not the first unbuilt one', () {
    final roadId = boardFor(2).districts.first.id;
    const tokenTile = 2;
    CitySnapshot snapshotWith(int built) => CitySnapshot(
      board: boardFor(2),
      rules: CityRules.standard,
      tilesBuilt: {roadId: built},
      tokens: [Token(playerId: 'p0', roadId: roadId, tilePosition: tokenTile)],
      bolts: null,
      hasRoadworks: false,
    );

    // Negative case, the old fixture rule: built = the token's tile leaves the token on the first unbuilt tile.
    final oldRuleBuilt = tokenTile;
    expect(
      _sceneToken(snapshotWith(oldRuleBuilt), 'p0').tilePosition,
      oldRuleBuilt,
      reason: 'old rule: two built, so tile 2 is the first unbuilt',
    );

    // The fixed rule, built = the token's tile + 1, leaves the token on the last built tile.
    final newRuleBuilt = tokenTile + 1;
    expect(
      _sceneToken(snapshotWith(newRuleBuilt), 'p0').tilePosition,
      newRuleBuilt - 1,
      reason: 'new rule: three built, so tile 2 is the last built',
    );
  });
}
