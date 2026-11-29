import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/city_snapshot.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/city/stubs.dart';

/// Plays [games] solo rounds of the stub placing: `p1` earns 5 Bolts a round and `p2` 3.
CityNight _nightAfter(int games) {
  final night = CityNight.start(playerIds: const ['p1', 'p2']);
  for (var game = 0; game < games; game++) {
    night.applyRound(const StubRoundPlacing());
  }
  return night;
}

/// The JSON of a new night, with its `built` entry set to [built] for a test to damage.
Map<String, Object?> _jsonWithBuilt(Object? built) => (_nightAfter(0).toJson())..['built'] = built;

void main() {
  const rules = CityRules.standard;

  group('tiles built on a night', () {
    test('a new night has no tile built for anyone', () {
      final night = _nightAfter(0);

      expect(night.tilesBuilt('p1'), 0);
      expect(night.tilesBuilt('p2'), 0);
      expect(night.tilesLeft('p1'), rules.roadLength);
    });

    test('building 2 tiles spends 6 Bolts at 3 each, and the token stands on tile 1', () {
      final night = _nightAfter(4); // p2 holds 12 Bolts

      night.build('p2', 2);

      expect(night.bolts('p2'), 6);
      expect(night.tilesBuilt('p2'), 2);
      expect(night.tokenOf('p2')!.tilePosition, 1);
      expect(night.tilesLeft('p2'), rules.roadLength - 2);
    });

    test('the sixth tile built puts the token on the Plaza', () {
      final night = _nightAfter(4); // p1 holds 20 Bolts, enough for six tiles at 3 each

      for (var tile = 0; tile < rules.roadLength; tile++) {
        night.build('p1', 1);
      }

      expect(night.tilesBuilt('p1'), rules.roadLength);
      expect(night.tilesLeft('p1'), 0);
      expect(night.tokenOf('p1')!.tilePosition, rules.roadLength - 1);
      expect(night.roadOf('p1')[rules.roadLength - 1], isA<Plaza>());
    });

    test('building over the cap throws and changes nothing', () {
      final night = _nightAfter(4);

      expect(() => night.build('p1', rules.buildCap + 1), throwsArgumentError);
      expect(night.bolts('p1'), 20);
      expect(night.tilesBuilt('p1'), 0);
      expect(night.tokenOf('p1')!.tilePosition, 0);
    });

    test('building fewer than 1 tile throws and changes nothing', () {
      final night = _nightAfter(4);

      expect(() => night.build('p1', 0), throwsArgumentError);
      expect(night.bolts('p1'), 20);
      expect(night.tilesBuilt('p1'), 0);
    });

    test('building over the Bolts held throws and changes nothing', () {
      final night = _nightAfter(2); // p2 holds 6 Bolts, not enough for 3 tiles at 3 each

      expect(() => night.build('p2', 3), throwsStateError);
      expect(night.bolts('p2'), 6);
      expect(night.tilesBuilt('p2'), 0);
    });

    test('building over the tiles left throws and changes nothing', () {
      final night = _nightAfter(4); // p1 holds 20 Bolts, so the Bolts would pay for the extra tile
      night.build('p1', 3);
      night.build('p1', 3);

      expect(() => night.build('p1', 1), throwsArgumentError);
      expect(night.bolts('p1'), 2);
      expect(night.tilesBuilt('p1'), rules.roadLength);
    });

    test('building for an absent player does nothing: no spend and no tile', () {
      final night = _nightAfter(4);
      night.setAbsent('p2', true);

      night.build('p2', 2);

      expect(night.bolts('p2'), 12);
      expect(night.tilesBuilt('p2'), 0);
      expect(night.tokenOf('p2')!.tilePosition, 0);
    });

    test('building while the next tile is gated throws and changes nothing', () {
      final night = _nightAfter(4);
      night.board.placeGate(Gate(roadId: night.tokenOf('p2')!.roadId, tileIndex: 0, kind: GateKind.brokenBridge));

      expect(night.nextTileGated('p2'), isTrue);
      expect(night.nextTileGated('p1'), isFalse);
      expect(() => night.build('p2', 1), throwsStateError);
      expect(night.bolts('p2'), 12);
      expect(night.tilesBuilt('p2'), 0);
    });

    test('the next tile is no longer gated once the gate is open', () {
      final night = _nightAfter(4);
      night.board.placeGate(Gate(roadId: night.tokenOf('p2')!.roadId, tileIndex: 0, kind: GateKind.brokenBridge));

      night.board.openGate();

      expect(night.nextTileGated('p2'), isFalse);
      night.build('p2', 1);
      expect(night.tilesBuilt('p2'), 1);
    });

    test('saveBolts adds the save bonus', () {
      final night = _nightAfter(4);

      night.saveBolts('p1');

      expect(night.bolts('p1'), 20 + rules.saveBonus);
    });

    test('saveBolts adds the save bonus for an absent player too', () {
      final night = _nightAfter(4);
      night.setAbsent('p2', true);

      night.saveBolts('p2');

      expect(night.bolts('p2'), 12 + rules.saveBonus);
    });

    test('a night with tiles built restores from its JSON with the same counts', () {
      final night = _nightAfter(4);
      night.build('p2', 2);

      final restored = CityNight.tryFromJson(night.toJson());

      expect(restored, isNotNull);
      expect(restored!.tilesBuilt('p2'), 2);
      expect(restored.tilesBuilt('p1'), 0);
    });

    test('a save with no built key restores with no tile built', () {
      final json = _nightAfter(4).toJson()..remove('built');

      final restored = CityNight.tryFromJson(json);

      expect(restored, isNotNull);
      expect(restored!.tilesBuilt('p1'), 0);
      expect(restored.tilesBuilt('p2'), 0);
    });

    test('a built count above the road length does not restore', () {
      final json = _jsonWithBuilt({'p1': rules.roadLength + 1, 'p2': 0});

      expect(CityNight.tryFromJson(json), isNull);
    });

    test('a built count below zero does not restore', () {
      final json = _jsonWithBuilt({'p1': 0, 'p2': -1});

      expect(CityNight.tryFromJson(json), isNull);
    });

    test('a late joiner gets the smallest built count of the present players', () {
      final night = _nightAfter(4); // p1 holds 20 Bolts, p2 holds 12
      night.build('p1', 3);
      night.build('p2', 1);

      night.lateJoin('p3');

      expect(night.tilesBuilt('p3'), 1);
    });

    test('citySnapshot holds the built count by road id, one token per player, the Bolts and no roadworks', () {
      final night = _nightAfter(4);
      night.build('p2', 2);
      final roadOfP2 = night.tokenOf('p2')!.roadId;

      final snapshot = citySnapshot(night);

      expect(snapshot.tilesBuilt[roadOfP2], 2);
      expect(snapshot.tilesBuilt[night.tokenOf('p1')!.roadId], 0);
      expect(snapshot.tokens, hasLength(2));
      expect(snapshot.bolts!.of('p2'), 6);
      expect(snapshot.hasRoadworks, isFalse);
    });

    test('citySnapshot with showBolts false shows no Bolts', () {
      final snapshot = citySnapshot(_nightAfter(4), showBolts: false);

      expect(snapshot.bolts, isNull);
    });
  });

  group('roadworks and the road crew', () {
    CityNight fourPlayers({bool kids = false}) => CityNight.start(playerIds: const ['a', 'b', 'c', 'd'], kids: kids);

    test('crewBuild lays the next tile for no Bolts and moves the token onto it', () {
      final night = fourPlayers();

      night.crewBuild('a');
      night.crewBuild('a');

      expect(night.bolts('a'), 0);
      expect(night.tilesBuilt('a'), 2);
      expect(night.tokenOf('a')!.tilePosition, 1);
    });

    test('crewBuild throws StateError on a gated next tile and changes nothing', () {
      final night = fourPlayers();
      night.board.placeGate(Gate(roadId: night.tokenOf('a')!.roadId, tileIndex: 0, kind: GateKind.brokenBridge));

      expect(() => night.crewBuild('a'), throwsStateError);
      expect(night.tilesBuilt('a'), 0);
      expect(night.tokenOf('a')!.tilePosition, 0);
    });

    test('crewBuild throws StateError on a complete road and changes nothing', () {
      final night = fourPlayers();
      for (var tile = 0; tile < rules.roadLength; tile++) {
        night.crewBuild('a');
      }

      expect(() => night.crewBuild('a'), throwsStateError);
      expect(night.tilesBuilt('a'), rules.roadLength);
    });

    test('roadworksFor is true for the one last place, the place the round gave last', () {
      final night = fourPlayers();
      night.applyRound(const StubRoundPlacing());

      expect(night.lastPlaces, {'a': 1, 'b': 2, 'c': 3, 'd': 4});
      expect(night.roadworksFor('d'), isTrue);
      expect(night.roadworksFor('c'), isFalse);
      expect(night.roadworksFor('a'), isFalse);
    });

    test('roadworksFor is true for every player tied for last', () {
      final night = fourPlayers();
      night.applyRound(const StubRoundPlacing(), teamWinners: {'a', 'b'});

      expect(night.lastPlaces, {'a': 1, 'b': 1, 'c': 2, 'd': 2});
      expect(night.roadworksFor('c'), isTrue);
      expect(night.roadworksFor('d'), isTrue);
      expect(night.roadworksFor('a'), isFalse);
    });

    test('roadworksFor is false for everyone when everyone is tied first', () {
      final night = fourPlayers();
      night.applyRound(const StubRoundPlacing(), teamDraw: true);

      expect(night.lastPlaces, {'a': 1, 'b': 1, 'c': 1, 'd': 1});
      for (final id in night.playerIds) {
        expect(night.roadworksFor(id), isFalse, reason: id);
      }
    });

    test('roadworksFor is false with no round applied, so lastPlaces is empty', () {
      final night = fourPlayers();

      expect(night.lastPlaces, isEmpty);
      expect(night.roadworksFor('d'), isFalse);
    });

    test('roadworksFor is false while the last place\'s next tile is gated', () {
      final night = fourPlayers();
      night.applyRound(const StubRoundPlacing());
      night.board.placeGate(Gate(roadId: night.tokenOf('d')!.roadId, tileIndex: 0, kind: GateKind.brokenBridge));

      expect(night.roadworksFor('d'), isFalse);
    });

    test('roadworksFor is false once the last place\'s road is complete', () {
      final night = fourPlayers();
      night.applyRound(const StubRoundPlacing());
      for (var tile = 0; tile < rules.roadLength; tile++) {
        night.crewBuild('d');
      }

      expect(night.tilesLeft('d'), 0);
      expect(night.roadworksFor('d'), isFalse);
    });

    test('roadworksFor is false for an absent last place', () {
      final night = fourPlayers();
      night.applyRound(const StubRoundPlacing());
      night.setAbsent('d', true);

      expect(night.roadworksFor('d'), isFalse);
    });

    test('roadworksFor is false for the last place of a Kids night', () {
      final night = fourPlayers(kids: true);
      night.applyRound(const StubRoundPlacing());

      expect(night.lastPlaces['d'], 4);
      expect(night.roadworksFor('d'), isFalse);
    });
  });
}
