import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/city/stubs.dart';
import 'package:party_host/src/night/champion.dart';

/// The ids of [count] players, `p1` first: the slot order a night starts them in.
List<String> _players(int count) => [for (var slot = 1; slot <= count; slot++) 'p$slot'];

/// Plays [games] solo rounds of the stub placing, so the stub's `p1` is always first.
void _playSoloGames(CityNight night, int games) {
  for (var game = 0; game < games; game++) {
    night.applyRound(const StubRoundPlacing());
  }
}

/// Records the entries it is asked about and names the first entry the champion.
final class _RecordingDecider implements ChampionDecider {
  List<CityChampionEntry> seen = const [];
  @override
  Set<String> decideChampions(List<CityChampionEntry> entries) => decide(entries).ids;
  @override
  ChampionResult decide(List<CityChampionEntry> entries) {
    seen = entries;
    return ChampionResult(ids: {entries.first.playerId}, decidedBy: ChampionStep.plazaDistance);
  }
}

/// Places only the first player it is given, so a night of two or more leaves someone out.
final class _LeavingOutPlacing implements RoundPlacing {
  @override
  Map<String, int> placeRound(List<String> playerIds) => {playerIds.first: 1};
}

void main() {
  const rules = CityRules.standard;
  final corners = rules.corners;
  final lane = rules.laneSuffix;

  group('solo round Bolts', () {
    test('places 1-4 earn 5, 3, 2 and 1 Bolts, and places 5-8 earn 1 Bolt each', () {
      final night = CityNight.start(playerIds: _players(8));

      final awards = night.applyRound(const StubRoundPlacing());

      expect(awards, {'p1': 5, 'p2': 3, 'p3': 2, 'p4': 1, 'p5': 1, 'p6': 1, 'p7': 1, 'p8': 1});
      expect(night.bolts('p1'), 5);
      expect(night.bolts('p8'), 1);
    });

    test('in the last game every solo place is doubled, places 5-8 included', () {
      final night = CityNight.start(playerIds: _players(8));
      _playSoloGames(night, rules.nightGames - 1);

      final awards = night.applyRound(const StubRoundPlacing());

      expect(awards, {'p1': 10, 'p2': 6, 'p3': 4, 'p4': 2, 'p5': 2, 'p6': 2, 'p7': 2, 'p8': 2});
    });

    test('applyRound counts the games played and throws StateError after nightGames rounds', () {
      final night = CityNight.start(playerIds: _players(2));
      _playSoloGames(night, rules.nightGames);

      expect(night.gamesPlayed, rules.nightGames);
      expect(() => night.applyRound(const StubRoundPlacing()), throwsStateError);
      expect(night.gamesPlayed, rules.nightGames);
    });

    test('a placing that leaves out a player throws StateError and the game is not counted', () {
      final night = CityNight.start(playerIds: _players(2));

      expect(() => night.applyRound(_LeavingOutPlacing()), throwsStateError);
      expect(night.gamesPlayed, 0);
      expect(night.bolts('p1'), 0);

      final awards = night.applyRound(const StubRoundPlacing());

      expect(night.gamesPlayed, 1);
      expect(awards, {'p1': 5, 'p2': 3});
      expect(night.bolts('p1'), 5);
    });

    test('team winners who are not in the night throw ArgumentError and the game is not counted', () {
      final night = CityNight.start(playerIds: _players(2));

      expect(() => night.applyRound(const StubRoundPlacing(), teamWinners: {'p1', 'ghost'}), throwsArgumentError);
      expect(night.gamesPlayed, 0);
      expect(night.bolts('p1'), 0);
      expect(night.bolts('p2'), 0);
    });
  });

  group('team round Bolts', () {
    test('each team winner earns 3 Bolts and each loser 1 Bolt', () {
      final night = CityNight.start(playerIds: _players(4));

      final awards = night.applyRound(const StubRoundPlacing(), teamWinners: {'p1', 'p2'});

      expect(awards, {'p1': 3, 'p2': 3, 'p3': 1, 'p4': 1});
    });

    test('in the last game team Bolts are doubled: 6 for a winner, 2 for a loser', () {
      final night = CityNight.start(playerIds: _players(4));
      _playSoloGames(night, rules.nightGames - 1);

      final awards = night.applyRound(const StubRoundPlacing(), teamWinners: {'p1', 'p2'});

      expect(awards, {'p1': 6, 'p2': 6, 'p3': 2, 'p4': 2});
    });
  });

  group('team draw and no-winner team Bolts', () {
    test('a drawn team round pays every player 2 Bolts', () {
      final night = CityNight.start(playerIds: _players(4));

      final awards = night.applyRound(const StubRoundPlacing(), teamDraw: true);

      expect(awards, {'p1': 2, 'p2': 2, 'p3': 2, 'p4': 2});
    });

    test('in the last game a drawn team round pays every player 4 Bolts', () {
      final night = CityNight.start(playerIds: _players(4));
      _playSoloGames(night, rules.nightGames - 1);

      final awards = night.applyRound(const StubRoundPlacing(), teamDraw: true);

      expect(awards, {'p1': 4, 'p2': 4, 'p3': 4, 'p4': 4});
    });

    test('a drawn team round ignores the named winners', () {
      final night = CityNight.start(playerIds: _players(4));

      final awards = night.applyRound(const StubRoundPlacing(), teamWinners: {'p1'}, teamDraw: true);

      expect(awards, {'p1': 2, 'p2': 2, 'p3': 2, 'p4': 2});
    });
  });

  group('kids night', () {
    test('a kids night has the kids preset on its rules', () {
      final night = CityNight.start(playerIds: _players(2), kids: true);

      expect(night.rules.kidsPreset, isTrue);
    });

    test('a night that is not a kids night has no kids preset', () {
      final night = CityNight.start(playerIds: _players(2));

      expect(night.rules.kidsPreset, isFalse);
    });
  });

  group('start', () {
    test('builds one road for each of the eight starts, each ending at a Plaza', () {
      final night = CityNight.start(playerIds: _players(2));

      final starts = [...corners, for (final corner in corners) '$corner$lane'];
      expect(night.board.districts.map((district) => district.id).toList(), starts);
      for (final district in night.board.districts) {
        expect(district.road.length, rules.roadLength);
        expect(district.road.last, isA<Plaza>());
      }
    });

    test('each lane road has its corner as laneOf, and each corner road has none', () {
      final night = CityNight.start(playerIds: _players(8));

      for (final corner in corners) {
        final cornerRoad = night.board.districts.firstWhere((district) => district.id == corner);
        final laneRoad = night.board.districts.firstWhere((district) => district.id == '$corner$lane');
        expect(cornerRoad.laneOf, isNull);
        expect(laneRoad.laneOf, corner);
      }
    });

    test('each player starts on its own start road at tile 0, in slot order', () {
      final night = CityNight.start(playerIds: _players(8));

      expect(night.tokenOf('p1')?.roadId, corners[0]);
      expect(night.tokenOf('p4')?.roadId, corners[3]);
      expect(night.tokenOf('p5')?.roadId, '${corners[0]}$lane');
      expect(night.tokenOf('p8')?.roadId, '${corners[3]}$lane');
      expect(night.tokenOf('p5')?.tilePosition, 0);
      expect(night.roadOf('p5').length, rules.roadLength);
    });

    test('every player starts with no Bolts', () {
      final night = CityNight.start(playerIds: _players(3));

      expect(night.bolts('p1'), 0);
      expect(night.bolts('p3'), 0);
    });

    test('rejects a night with no players', () {
      expect(() => CityNight.start(playerIds: const []), throwsArgumentError);
    });

    test('rejects a player id listed twice', () {
      expect(() => CityNight.start(playerIds: const ['p1', 'p1']), throwsArgumentError);
    });
  });

  group('spend', () {
    test('a player may spend every Bolt they hold', () {
      final night = CityNight.start(playerIds: _players(2));
      night.applyRound(const StubRoundPlacing());

      night.spend('p1', 5);

      expect(night.bolts('p1'), 0);
    });

    test('spending more Bolts than a player holds throws StateError and leaves the Bolts', () {
      final night = CityNight.start(playerIds: _players(2));
      night.applyRound(const StubRoundPlacing());

      expect(() => night.spend('p2', 4), throwsStateError);
      expect(night.bolts('p2'), 3);
    });

    test('spending a negative amount throws ArgumentError', () {
      final night = CityNight.start(playerIds: _players(2));

      expect(() => night.spend('p1', -1), throwsArgumentError);
    });

    test('spending for a player with no token throws ArgumentError and adds no Bolts entry', () {
      final night = CityNight.start(playerIds: _players(2));

      expect(() => night.spend('ghost', 0), throwsArgumentError);
      expect(night.toJson()['bolts'], {'p1': 0, 'p2': 0});
      expect(CityNight.tryFromJson(jsonDecode(jsonEncode(night.toJson()))), isNotNull);
    });
  });

  group('moveToken', () {
    test('a token moves to a tile on its own road', () {
      final night = CityNight.start(playerIds: _players(2));

      night.moveToken('p1', 3);

      expect(night.tokenOf('p1')?.tilePosition, 3);
      expect(night.tokenOf('p1')?.roadId, corners[0]);
    });

    test('a token may not move past the Plaza or before the first tile', () {
      final night = CityNight.start(playerIds: _players(2));

      expect(() => night.moveToken('p1', rules.roadLength), throwsRangeError);
      expect(() => night.moveToken('p1', -1), throwsRangeError);
      expect(night.tokenOf('p1')?.tilePosition, 0);
    });

    test('moving an absent player\'s token does nothing and does not throw', () {
      final night = CityNight.start(playerIds: _players(2));

      night.moveToken('ghost', 3);

      expect(night.tokenOf('ghost'), isNull);
    });
  });

  group('finalRanking', () {
    test('the Plaza ranks first, then the greater distance, then the more Bolts left', () {
      final night = CityNight.start(playerIds: _players(3));
      night.applyRound(const StubRoundPlacing());
      night.moveToken('p1', rules.roadLength - 1);
      night.moveToken('p2', 3);
      night.moveToken('p3', 3);

      final ranking = night.finalRanking();

      expect(ranking, [(playerId: 'p1', place: 1), (playerId: 'p2', place: 2), (playerId: 'p3', place: 3)]);
    });
  });

  group('champions', () {
    test('the decider gets each player\'s plaza distance and Bolts, and its set is the champions', () {
      final decider = _RecordingDecider();
      final night = CityNight.start(playerIds: _players(2), decider: decider);
      night.applyRound(const StubRoundPlacing());
      night.moveToken('p1', rules.roadLength - 1);
      night.moveToken('p2', 3);

      final champions = night.champions();

      expect(champions, {'p1'});
      expect(decider.seen.map((entry) => (entry.playerId, entry.plazaDistance, entry.bolts)).toList(), [
        ('p1', 0, 5),
        ('p2', 2, 3),
      ]);
    });

    test('the default decider makes every player a champion', () {
      final night = CityNight.start(playerIds: _players(2));

      expect(night.champions(), {'p1', 'p2'});
    });
  });

  group('toJson and tryFromJson', () {
    test('a night with Bolts, moved and absent tokens and an open gate reads back as it was', () {
      final night = CityNight.start(playerIds: _players(3));
      night.applyRound(const StubRoundPlacing());
      night.moveToken('p2', 3);
      night.setAbsent('p3', true);
      night.board.placeGate(const Gate(roadId: 'candy-harbour', tileIndex: 2, kind: GateKind.potholeField));
      night.board.openGate();

      final restored = CityNight.tryFromJson(jsonDecode(jsonEncode(night.toJson())));

      expect(restored, isNotNull);
      expect(restored!.gamesPlayed, 1);
      expect([restored.bolts('p1'), restored.bolts('p2'), restored.bolts('p3')], [5, 3, 2]);
      expect(restored.tokenOf('p2')?.tilePosition, 3);
      expect(restored.tokenOf('p2')?.roadId, corners[1]);
      expect(restored.isAbsent('p3'), isTrue);
      expect(restored.isAbsent('p1'), isFalse);
      expect(restored.board.gate?.roadId, 'candy-harbour');
      expect(restored.board.gate?.tileIndex, 2);
      expect(restored.board.gate?.kind, GateKind.potholeField);
      expect(restored.board.gateOpen, isTrue);
      expect(restored.rules.kidsPreset, isFalse);
    });

    test('a kids night keeps its kids preset through the round trip', () {
      final night = CityNight.start(playerIds: _players(2), kids: true);

      final restored = CityNight.tryFromJson(jsonDecode(jsonEncode(night.toJson())));

      expect(restored?.rules.kidsPreset, isTrue);
    });

    test('a night with no gate placed reads back with no gate', () {
      final night = CityNight.start(playerIds: _players(2));

      final restored = CityNight.tryFromJson(night.toJson());

      expect(restored?.board.gate, isNull);
      expect(restored?.board.gateOpen, isFalse);
    });

    test('anything that is not a night gives null', () {
      expect(CityNight.tryFromJson(null), isNull);
      expect(CityNight.tryFromJson('not a night'), isNull);
      expect(CityNight.tryFromJson(const <String, Object?>{}), isNull);
    });

    test('a night missing one field gives null', () {
      final json = CityNight.start(playerIds: _players(2)).toJson()..remove('gamesPlayed');

      expect(CityNight.tryFromJson(json), isNull);
    });

    test('a night with no start player count gives null', () {
      final json = CityNight.start(playerIds: _players(2)).toJson()..remove('startPlayers');

      expect(CityNight.tryFromJson(json), isNull);
    });

    test('a night whose start player count is not a whole number gives null', () {
      final json = CityNight.start(playerIds: _players(2)).toJson()..['startPlayers'] = '2';

      expect(CityNight.tryFromJson(json), isNull);
    });

    test('a late join keeps the tile price of the start, so the restored night prices as the live one', () {
      final night = CityNight.start(playerIds: _players(4));
      night.lateJoin('p5');

      final restored = CityNight.tryFromJson(jsonDecode(jsonEncode(night.toJson())));

      expect(night.rules.tileCost, 3);
      expect(restored?.rules.tileCost, 3);
      expect(restored?.rules.tileCost, night.rules.tileCost);
    });

    test('a token on a road that is not a start gives null', () {
      final json = CityNight.start(playerIds: _players(2)).toJson();
      final tokens = [
        for (final token in json['tokens']! as List<Object?>)
          {...token! as Map<String, Object?>, 'roadId': 'nowhere-street'},
      ];

      expect(CityNight.tryFromJson(json..['tokens'] = tokens), isNull);
    });

    test('Bolts for a player who is not in the night give null', () {
      final json = CityNight.start(playerIds: _players(2)).toJson()..['bolts'] = {'p1': 0, 'ghost': 4};

      expect(CityNight.tryFromJson(json), isNull);
    });

    test('a start player count of 0 gives null, not a thrown ArgumentError', () {
      final json = CityNight.start(playerIds: _players(2)).toJson()..['startPlayers'] = 0;

      expect(CityNight.tryFromJson(json), isNull);
    });

    test('a start player count of 9 gives null, as a night holds at most 8 players', () {
      final json = CityNight.start(playerIds: _players(2)).toJson()..['startPlayers'] = 9;

      expect(CityNight.tryFromJson(json), isNull);
    });

    test('a start player count above the owners gives null, so the night never prices below its owners', () {
      final json = CityNight.start(playerIds: _players(2)).toJson()..['startPlayers'] = 8;

      expect(CityNight.tryFromJson(json), isNull);
    });

    test('a late-join night whose start count is below its owners still restores', () {
      final night = CityNight.start(playerIds: _players(4));
      night.lateJoin('p5');

      final restored = CityNight.tryFromJson(jsonDecode(jsonEncode(night.toJson())));

      expect(restored, isNotNull);
      expect(restored?.tokenOf('p5'), isNotNull);
    });
  });

  group('late join', () {
    test('a late player starts on the slowest present position, level with the fewest Bolts, on a free road', () {
      final night = CityNight.start(playerIds: _players(2));
      night.moveToken('p1', 3);
      night.moveToken('p2', 4);
      ['p1', 'p2'].forEach(night.saveBolts);
      final road = night.lateJoin('p3');

      expect(road, corners[2]);
      expect(night.tokenOf('p3')?.roadId, corners[2]);
      expect(night.tokenOf('p3')?.tilePosition, 3);
      expect(night.bolts('p3'), 2);
    });

    test('an absent player is left out of the slowest position', () {
      final night = CityNight.start(playerIds: _players(2));
      night.moveToken('p1', 3);
      night.moveToken('p2', 4);
      night.setAbsent('p1', true);

      night.lateJoin('p3');

      expect(night.tokenOf('p3')?.tilePosition, 4);
    });

    test('with every player absent the late player starts at the slowest of all tokens', () {
      final night = CityNight.start(playerIds: _players(2));
      night.moveToken('p1', 3);
      night.moveToken('p2', 4);
      night.setAbsent('p1', true);
      night.setAbsent('p2', true);

      night.lateJoin('p3');

      expect(night.tokenOf('p3')?.tilePosition, 3);
    });

    test('a ninth player throws StateError, as every start road is owned', () {
      final night = CityNight.start(playerIds: _players(8));

      expect(() => night.lateJoin('p9'), throwsStateError);
      expect(night.tokenOf('p9'), isNull);
    });

    test('a player already in the night throws StateError', () {
      final night = CityNight.start(playerIds: _players(2));

      expect(() => night.lateJoin('p1'), throwsStateError);
    });
  });

  group('absent tokens', () {
    test('an absent token holds through moveToken, and moves again once back', () {
      final night = CityNight.start(playerIds: _players(2));
      night.setAbsent('p1', true);

      night.moveToken('p1', 3);

      expect(night.tokenOf('p1')?.tilePosition, 0);
      expect(night.isAbsent('p1'), isTrue);

      night.setAbsent('p1', false);
      night.moveToken('p1', 3);

      expect(night.tokenOf('p1')?.tilePosition, 3);
      expect(night.isAbsent('p1'), isFalse);
    });

    test('setAbsent throws ArgumentError for a player with no token', () {
      final night = CityNight.start(playerIds: _players(2));

      expect(() => night.setAbsent('ghost', true), throwsArgumentError);
    });
  });
}
