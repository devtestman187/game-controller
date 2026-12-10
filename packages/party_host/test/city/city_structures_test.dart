import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart' show RoundResult;
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_props.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/city_snapshot.dart';
import 'package:party_host/src/city/structures.dart';
import 'package:party_host/src/city/stubs.dart' show RoundPlacing;

/// A night of p1 (cog-hill), p2 (candy-harbour) and p3 (pepper-park).
CityNight _night() => CityNight.start(playerIds: const ['p1', 'p2', 'p3']);

/// A Shape Race result whose winners built a piece of [shape] sides (0 is a circle).
RoundResult _race(Set<String> winners, {int shape = 3}) => RoundResult(
  game: 'puzzle',
  winners: winners,
  isTeam: true,
  stats: {
    for (final id in winners) id: {'snaps': 2, 'shape': shape},
  },
);

RoundResult _bumper(Set<String> winners) => RoundResult(game: 'arena', winners: winners);

/// Every cell a structure may never take: all roads, the district blocks, the Plaza and the trees.
Set<CityCell> _closed() => {
  for (final road in cityRoadCells.values) ...road,
  for (final block in cityDistrictBlocks.values)
    for (var dy = 0; dy < 2; dy++)
      for (var dx = 0; dx < 2; dx++) (gx: block.gx + dx, gy: block.gy + dy),
  for (var gx = 5; gx <= 7; gx++)
    for (var gy = 5; gy <= 7; gy++) (gx: gx, gy: gy),
  ...cityTreeCells(),
};

void main() {
  group('winner structures: kinds', () {
    test('a Shape Race winner gets one structure of the shape built, beside the newest built tile', () {
      final night = _night()..crewBuild('p3');
      night.applyRound(const _NoPlacing(), teamWinners: {'p3'});
      night.placeStructures(_race({'p3'}));

      expect(night.structures, hasLength(1));
      final s = night.structures.single;
      expect(s.ownerId, 'p3');
      expect(s.kind, StructureKind.shapeTriangle);
      expect(s.round, 1);
      // pepper-park's first road tile is (9, 10). Its four sides are all taken: (10, 10) is a tree, (9, 11) holds a
      // lamp, (8, 10) and (9, 9) are road tiles. The nearest free tiles are then (10, 9) and (10, 11), equally far;
      // the lower row goes first.
      expect(s.cell, (gx: 10, gy: 9));
    });

    test('a circle and a square piece give the circle and square shapes; five and six sides likewise', () {
      for (final (code, kind) in [
        (0, StructureKind.shapeCircle),
        (4, StructureKind.shapeQuad),
        (5, StructureKind.shapePentagon),
        (6, StructureKind.shapeHexagon),
        (9, StructureKind.shapeOther),
      ]) {
        final night = _night();
        night.applyRound(const _NoPlacing(), teamWinners: {'p1'});
        night.placeStructures(_race({'p1'}, shape: code));
        expect(night.structures.single.kind, kind, reason: 'code $code');
      }
    });

    test('a Shape Race winner with no shape stat gets the trophy kiosk', () {
      final night = _night();
      night.applyRound(const _NoPlacing(), teamWinners: {'p1'});
      night.placeStructures(RoundResult(game: 'puzzle', winners: {'p1'}, isTeam: true));
      expect(night.structures.single.kind, StructureKind.trophyKiosk);
    });

    test('a shared win with two winners adds two structures, one each', () {
      final night = _night();
      night.applyRound(const _NoPlacing(), teamWinners: {'p1', 'p2'});
      night.placeStructures(_race({'p1', 'p2'}));
      expect(night.structures.map((s) => s.ownerId).toSet(), {'p1', 'p2'});
      expect(night.structures, hasLength(2));
      expect(night.structures.first.cell, isNot(night.structures.last.cell));
    });

    test('a non-Shape-Race winner gets a trophy kiosk even when a shape stat is present', () {
      final night = _night();
      night.applyRound(const _NoPlacing(), teamWinners: {'p2'});
      night.placeStructures(
        RoundResult(
          game: 'arena',
          winners: {'p2'},
          stats: {
            'p2': {'shape': 3},
          },
        ),
      );
      expect(night.structures.single.kind, StructureKind.trophyKiosk);
    });

    test('a round with no winner adds none', () {
      final night = _night();
      night.applyRound(const _NoPlacing(), teamDraw: true);
      night.placeStructures(RoundResult(game: 'puzzle', draw: true, isTeam: true));
      expect(night.structures, isEmpty);
    });

    test('a winner who is not in the night gets none', () {
      final night = _night();
      night.applyRound(const _NoPlacing(), teamWinners: {'p1'});
      night.placeStructures(_bumper({'stranger'}));
      expect(night.structures, isEmpty);
    });
  });

  group('winner structures: placement', () {
    test('with no built tile it goes beside the district edge toward the centre', () {
      final night = _night();
      night.applyRound(const _NoPlacing(), teamWinners: {'p1'});
      night.placeStructures(_bumper({'p1'}));
      // cog-hill's district is the 2x2 block at (0, 0); its inner cell is (1, 1), whose free sides toward the
      // centre are (1, 2) and (2, 1) at equal distance, the lower column first.
      expect(night.structures.single.cell, (gx: 1, gy: 2));
    });

    test('the same night and inputs give the same structures', () {
      List<CityStructure> play() {
        final night = _night()
          ..crewBuild('p2')
          ..crewBuild('p3');
        night.applyRound(const _NoPlacing(), teamWinners: {'p2', 'p3'});
        night.placeStructures(_race({'p2', 'p3'}));
        night.applyRound(const _NoPlacing(), teamWinners: {'p1'});
        night.placeStructures(_bumper({'p1'}));
        return night.structures;
      }

      final a = play();
      final b = play();
      expect(
        [for (final s in a) (s.ownerId, s.kind, s.cell, s.round)],
        [for (final s in b) (s.ownerId, s.kind, s.cell, s.round)],
      );
      expect(a, hasLength(3));
    });

    test('a structure never takes a road, district, Plaza or tree tile, or another structure, or leaves the board', () {
      final night = _night();
      for (var round = 0; round < 5; round++) {
        night.crewBuild('p1');
        night.applyRound(const _NoPlacing(), teamWinners: {'p1', 'p2', 'p3'});
        night.placeStructures(_bumper({'p1', 'p2', 'p3'}));
      }
      final closed = _closed();
      final seen = <CityCell>{};
      expect(night.structures, hasLength(15));
      for (final s in night.structures) {
        expect(closed.contains(s.cell), isFalse, reason: '${s.cell} is not ground');
        expect(s.cell.gx, inInclusiveRange(0, cityGridSide - 1));
        expect(s.cell.gy, inInclusiveRange(0, cityGridSide - 1));
        expect(seen.add(s.cell), isTrue, reason: '${s.cell} holds two structures');
      }
    });
  });

  group('winner structures: Bolts and crowns', () {
    test('applyRound results and the crown are the same with and without structures', () {
      CityNight play({required bool withStructures}) {
        final night = _night();
        for (var round = 0; round < 3; round++) {
          night.crewBuild('p1');
          final awards = night.applyRound(const _NoPlacing(), teamWinners: {'p1', 'p3'});
          expect(awards, isNotEmpty);
          if (withStructures) night.placeStructures(_race({'p1', 'p3'}));
        }
        return night;
      }

      final plain = play(withStructures: false);
      final decorated = play(withStructures: true);
      expect(decorated.structures, hasLength(6));
      for (final id in plain.playerIds) {
        expect(decorated.bolts(id), plain.bolts(id), reason: id);
        expect(decorated.tilesBuilt(id), plain.tilesBuilt(id), reason: id);
      }
      expect(decorated.lastPlaces, plain.lastPlaces);
      expect(decorated.champions(), plain.champions());
      expect(decorated.gamesPlayed, plain.gamesPlayed);
    });
  });

  group('winner structures: save and snapshot', () {
    test('toJson and tryFromJson keep the structures', () {
      final night = _night()..crewBuild('p3');
      night.applyRound(const _NoPlacing(), teamWinners: {'p3', 'p1'});
      night.placeStructures(_race({'p3', 'p1'}, shape: 5));
      final restored = CityNight.tryFromJson(night.toJson())!;
      expect(restored.structures, hasLength(2));
      for (var i = 0; i < 2; i++) {
        expect(restored.structures[i].ownerId, night.structures[i].ownerId);
        expect(restored.structures[i].kind, StructureKind.shapePentagon);
        expect(restored.structures[i].cell, night.structures[i].cell);
        expect(restored.structures[i].round, 1);
      }
    });

    test('a save from before structures (no structures key) loads empty, and the next round adds one', () {
      final json = _night().toJson()..remove('structures');
      final night = CityNight.tryFromJson(json)!;
      expect(night.structures, isEmpty);
      night.applyRound(const _NoPlacing(), teamWinners: {'p2'});
      night.placeStructures(_bumper({'p2'}));
      expect(night.structures, hasLength(1));
    });

    test('a damaged structure entry is left out and does not refuse the save', () {
      final json = _night().toJson();
      json['structures'] = [
        {'owner': 'p1', 'kind': 'trophyKiosk', 'gx': 1, 'gy': 2, 'round': 1},
        {'owner': 'ghost', 'kind': 'trophyKiosk', 'gx': 1, 'gy': 3, 'round': 1},
        {'owner': 'p1', 'kind': 'nonsense', 'gx': 1, 'gy': 4, 'round': 1},
        {'owner': 'p1', 'kind': 'trophyKiosk', 'gx': 99, 'gy': 4, 'round': 1},
        'junk',
      ];
      final night = CityNight.tryFromJson(json)!;
      expect(night.structures, hasLength(1));
      expect(night.structures.single.cell, (gx: 1, gy: 2));
    });

    test('the city snapshot lists the structures as plain data', () {
      final night = _night();
      night.applyRound(const _NoPlacing(), teamWinners: {'p1'});
      night.placeStructures(_bumper({'p1'}));
      final snapshot = citySnapshot(night);
      expect(snapshot.structures, hasLength(1));
      expect(snapshot.structures.single.kind, StructureKind.trophyKiosk);
      expect(snapshot.structures.single.ownerId, 'p1');
      expect(snapshot.structures.single.cell, night.structures.single.cell);
    });
  });
}

/// A placing for a team round, which never reads it.
final class _NoPlacing implements RoundPlacing {
  const _NoPlacing();

  @override
  Map<String, int> placeRound(List<String> playerIds) => {for (final id in playerIds) id: 1};
}
