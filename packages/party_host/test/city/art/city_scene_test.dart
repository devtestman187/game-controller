import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';

const _twoPlayers = 2;
const _fourPlayers = 4;
const _fivePlayers = 5;
const _eightPlayers = 8;

/// A board for [players] players: the corners in order, then the lanes beside them, each road
/// [CityRules.roadLength] tiles long and ending at its Plaza.
Board _boardFor(int players) {
  final rules = CityRules.standard;
  final starts = [
    for (final corner in rules.corners) (id: corner, laneOf: null),
    for (final corner in rules.corners) (id: '$corner${rules.laneSuffix}', laneOf: corner),
  ];
  return Board(
    districts: [
      for (final start in starts.take(players))
        District(
          id: start.id,
          laneOf: start.laneOf,
          road: [for (var i = 0; i < rules.roadLength - 1; i++) Tile('${start.id}/t$i'), Plaza('${start.id}/plaza')],
        ),
    ],
  );
}

CityScene _sceneOf(
  Board board, {
  Map<String, int> built = const {},
  List<Token> tokens = const [],
  Bolts? bolts,
  bool hasRoadworks = false,
}) {
  final snapshot = CitySnapshot(
    board: board,
    rules: CityRules.standard,
    tilesBuilt: built,
    tokens: tokens,
    bolts: bolts,
    hasRoadworks: hasRoadworks,
  );
  return CityScene.from(snapshot);
}

void main() {
  group('CityScene.from', () {
    test('an empty board with no tokens has no built tiles, gate, cone, tokens or strip', () {
      final scene = _sceneOf(_boardFor(_fourPlayers));

      expect(scene.roads, hasLength(_fourPlayers));
      for (final road in scene.roads) {
        expect(road.builtTiles, 0, reason: road.roadId);
        expect(road.isComplete, isFalse, reason: road.roadId);
        expect(road.roadLength, CityRules.standard.roadLength);
      }
      expect(scene.tokens, isEmpty);
      expect(scene.gate, isNull);
      expect(scene.hasRoadworksCone, isFalse);
      expect(scene.strip, isEmpty);
    });

    test('mid-night, built tiles and tokens name their road and tile as the board and rules put them', () {
      final board = _boardFor(_fourPlayers);
      final tokens = [
        const Token(playerId: 'p1', roadId: 'cog-hill', tilePosition: 2),
        const Token(playerId: 'p2', roadId: 'candy-harbour', tilePosition: 4, absent: true),
      ];
      final scene = _sceneOf(
        board,
        built: const {'cog-hill': 2, 'candy-harbour': 4},
        tokens: tokens,
        bolts: const Bolts({'p1': 3}),
      );

      expect(scene.roads[0].roadId, 'cog-hill');
      expect(scene.roads[0].builtTiles, 2);
      expect(scene.roads[0].isComplete, isFalse);
      expect(scene.roads[1].builtTiles, 4);
      expect(scene.roads[1].isComplete, isFalse);
      expect(scene.tokens[0].roadId, 'cog-hill');
      expect(scene.tokens[0].tilePosition, 2);
      expect(scene.tokens[0].seat, 0);
      expect(scene.tokens[0].absent, isFalse);
      expect(scene.tokens[1].roadId, 'candy-harbour');
      expect(scene.tokens[1].tilePosition, 4);
      expect(scene.tokens[1].seat, 1);
      expect(scene.tokens[1].absent, isTrue);
      expect(scene.strip, hasLength(2));
      expect(scene.strip[0].bolts, 3);
      expect(scene.strip[1].bolts, 0);
    });

    test('a placed gate names its tile, shut, and opens for every player once opened', () {
      final board = _boardFor(_fourPlayers);
      board.placeGate(const Gate(roadId: 'cog-hill', tileIndex: 3, kind: GateKind.brokenBridge));

      final shut = _sceneOf(board);
      expect(shut.gate, isNotNull);
      expect(shut.gate!.roadId, 'cog-hill');
      expect(shut.gate!.tileIndex, 3);
      expect(shut.gate!.isOpen, isFalse);

      board.openGate();
      expect(_sceneOf(board).gate!.isOpen, isTrue);
    });

    test('roadworks puts the cone on the board and leaves the roads as they were', () {
      final scene = _sceneOf(_boardFor(_fourPlayers), hasRoadworks: true);

      expect(scene.hasRoadworksCone, isTrue);
      expect(scene.roads.every((road) => road.builtTiles == 0), isTrue);
    });

    test('a road is complete once every tile before its Plaza is built', () {
      final scene = _sceneOf(_boardFor(_fourPlayers), built: const {'candy-harbour': 5});
      final almost = _sceneOf(_boardFor(_fourPlayers), built: const {'candy-harbour': 4});

      expect(scene.roads[1].builtTiles, 5);
      expect(scene.roads[1].isComplete, isTrue);
      expect(almost.roads[1].isComplete, isFalse);
    });

    test('built tiles are kept between none and the whole road length', () {
      final scene = _sceneOf(_boardFor(_fourPlayers), built: const {'cog-hill': 99, 'candy-harbour': -2});

      expect(scene.roads[0].builtTiles, CityRules.standard.roadLength);
      expect(scene.roads[0].isComplete, isTrue);
      expect(scene.roads[1].builtTiles, 0);
    });

    test('a late joiner starts on the lateJoinTilePosition tile like any other token', () {
      final board = _boardFor(_fourPlayers);
      final tilePosition = lateJoinTilePosition([3, 1, 4]);
      final scene = _sceneOf(
        board,
        tokens: [Token(playerId: 'late', roadId: 'pepper-park', tilePosition: tilePosition)],
      );

      expect(scene.tokens.single.roadId, 'pepper-park');
      expect(scene.tokens.single.tilePosition, tilePosition);
      expect(scene.tokens.single.absent, isFalse);
    });

    test('the same snapshot gives the same scene', () {
      final board = _boardFor(_fourPlayers);
      const tokens = [Token(playerId: 'p1', roadId: 'cog-hill', tilePosition: 2)];
      final first = _sceneOf(board, built: const {'cog-hill': 2}, tokens: tokens, bolts: const Bolts({'p1': 1}));
      final second = _sceneOf(board, built: const {'cog-hill': 2}, tokens: tokens, bolts: const Bolts({'p1': 1}));

      expect([for (final road in first.roads) road.builtTiles], [for (final road in second.roads) road.builtTiles]);
      expect(first.tokens.single.tilePosition, second.tokens.single.tilePosition);
      expect(first.strip.single.bolts, second.strip.single.bolts);
    });

    test('two players still give the four corner roads, unseated for the two with no token', () {
      final scene = _sceneOf(
        _boardFor(_twoPlayers),
        tokens: const [
          Token(playerId: 'p1', roadId: 'cog-hill', tilePosition: 0),
          Token(playerId: 'p2', roadId: 'candy-harbour', tilePosition: 0),
        ],
      );

      expect([for (final road in scene.roads) road.roadId], CityRules.standard.corners);
      expect([for (final road in scene.roads) road.isSeated], [true, true, false, false]);
    });

    test('five players give exactly one lane road, the one beside the first corner', () {
      final board = _boardFor(_fivePlayers);
      final tokens = [
        for (final district in board.districts)
          Token(playerId: 'p${district.id}', roadId: district.id, tilePosition: 0),
      ];
      final scene = _sceneOf(board, tokens: tokens);
      final lanes = scene.roads.where((road) => road.roadId.endsWith(CityRules.standard.laneSuffix)).toList();

      expect(scene.roads, hasLength(_fourPlayers + 1));
      expect(lanes, hasLength(1));
      expect(lanes.single.roadId, 'cog-hill-lane');
      expect(lanes.single.seat, 4);
      expect(lanes.single.isSeated, isTrue);
    });

    test('a lane road appears only when a token joins it, so a late joiner lights up a dark road', () {
      final board = _boardFor(_fivePlayers);
      final corners = [
        for (final corner in CityRules.standard.corners) Token(playerId: 'p$corner', roadId: corner, tilePosition: 0),
      ];
      final before = _sceneOf(board, tokens: corners);
      final after = _sceneOf(
        board,
        tokens: [
          ...corners,
          const Token(playerId: 'late', roadId: 'cog-hill-lane', tilePosition: 0),
        ],
      );

      expect(before.roads, hasLength(_fourPlayers));
      expect(after.roads, hasLength(_fourPlayers + 1));
      expect(after.roads.last.roadId, 'cog-hill-lane');
      expect(after.roads.last.isSeated, isTrue);
      expect(after.roads.last.builtTiles, 0);
    });

    test('seats run 0 to 7 over the corners, then their lanes, and each token carries its road\'s seat', () {
      final board = _boardFor(_eightPlayers);
      final tokens = [
        for (final district in board.districts)
          Token(playerId: 'p${district.id}', roadId: district.id, tilePosition: 0),
      ];
      final scene = _sceneOf(board, tokens: tokens);

      expect(
        [for (final road in scene.roads) road.roadId],
        [
          'cog-hill',
          'candy-harbour',
          'pepper-park',
          'lantern-ridge',
          'cog-hill-lane',
          'candy-harbour-lane',
          'pepper-park-lane',
          'lantern-ridge-lane',
        ],
      );
      expect([for (final road in scene.roads) road.seat], [0, 1, 2, 3, 4, 5, 6, 7]);
      expect([for (final token in scene.tokens) token.seat], [0, 1, 2, 3, 4, 5, 6, 7]);
    });

    test('a token\'s seat comes from its road, whatever order the tokens came in', () {
      final scene = _sceneOf(
        _boardFor(_eightPlayers),
        tokens: const [
          Token(playerId: 'p1', roadId: 'pepper-park-lane', tilePosition: 0),
          Token(playerId: 'p2', roadId: 'cog-hill', tilePosition: 0),
          Token(playerId: 'p3', roadId: 'lantern-ridge-lane', tilePosition: 0),
          Token(playerId: 'p4', roadId: 'cog-hill-lane', tilePosition: 0),
        ],
      );

      expect([for (final token in scene.tokens) token.seat], [6, 0, 7, 4]);
    });

    test('the Bolts strip has a card per player with a token, most Bolts first and ties by player id', () {
      final scene = _sceneOf(
        _boardFor(_fourPlayers),
        tokens: const [
          Token(playerId: 'p1', roadId: 'cog-hill', tilePosition: 0),
          Token(playerId: 'p2', roadId: 'candy-harbour', tilePosition: 0),
          Token(playerId: 'p3', roadId: 'pepper-park', tilePosition: 0),
          Token(playerId: 'p4', roadId: 'lantern-ridge', tilePosition: 0, absent: true),
        ],
        bolts: const Bolts({'p1': 2, 'p2': 5, 'p3': 2, 'p4': 0, 'ghost': 9}),
      );

      expect([for (final card in scene.strip) card.playerId], ['p2', 'p1', 'p3', 'p4']);
      expect([for (final card in scene.strip) card.bolts], [5, 2, 2, 0]);
      expect([for (final card in scene.strip) card.seat], [1, 0, 2, 3]);
      expect([for (final card in scene.strip) card.absent], [false, false, false, true]);
    });

    test('a Bolts tie goes to the lower player id even when that player has the higher seat', () {
      final scene = _sceneOf(
        _boardFor(_fourPlayers),
        tokens: const [
          Token(playerId: 'b', roadId: 'cog-hill', tilePosition: 0),
          Token(playerId: 'a', roadId: 'candy-harbour', tilePosition: 0),
        ],
        bolts: const Bolts({'a': 1, 'b': 1}),
      );

      expect([for (final card in scene.strip) card.playerId], ['a', 'b']);
      expect([for (final card in scene.strip) card.seat], [1, 0]);
    });

    test('the Bolts strip is empty while the Bolts are not shown', () {
      final scene = _sceneOf(
        _boardFor(_fourPlayers),
        tokens: const [Token(playerId: 'p1', roadId: 'cog-hill', tilePosition: 0)],
      );

      expect(scene.strip, isEmpty);
    });

    test('the gate names its road and tile, a lane included', () {
      final board = _boardFor(_fivePlayers);
      board.placeGate(const Gate(roadId: 'cog-hill-lane', tileIndex: 4, kind: GateKind.brokenBridge));

      final gate = _sceneOf(board).gate!;

      expect(gate.roadId, 'cog-hill-lane');
      expect(gate.tileIndex, 4);
    });
  });
}
