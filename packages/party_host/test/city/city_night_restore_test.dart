import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/city/stubs.dart';

/// The JSON of a night just started for two players, which restores as it is.
Map<String, Object?> _startedJson() => CityNight.start(playerIds: const ['p1', 'p2']).toJson();

/// The token list of [json]; a test edits its maps in place.
List<Object?> _tokensIn(Map<String, Object?> json) => json['tokens'] as List<Object?>;

/// The token map at [index] of [json]'s tokens.
Map<String, Object?> _tokenAt(Map<String, Object?> json, int index) => _tokensIn(json)[index] as Map<String, Object?>;

/// The JSON of a night just started for two players, with its `lastPlaces` entry set to [lastPlaces] as given.
Map<String, Object?> _jsonWithPlaces(Object? lastPlaces) {
  final json = CityNight.start(playerIds: const ['p1', 'p2']).toJson();
  json['lastPlaces'] = lastPlaces;
  return json;
}

void main() {
  group('CityNight.tryFromJson restores a night that fits its board and rejects one that does not', () {
    test('a started night restores from its own JSON', () {
      expect(CityNight.tryFromJson(_startedJson()), isNotNull);
    });

    test('two tokens on the same road do not restore', () {
      final json = _startedJson();
      _tokenAt(json, 1)['roadId'] = _tokenAt(json, 0)['roadId'];

      expect(CityNight.tryFromJson(json), isNull);
    });

    test('a gate on a road that is not on the board does not restore', () {
      final json = _startedJson();
      json['gate'] = {'roadId': 'not-a-road', 'tileIndex': 0, 'kind': GateKind.brokenBridge.name, 'open': false};

      expect(CityNight.tryFromJson(json), isNull);
    });

    test('a gate past the end of its road does not restore', () {
      final json = _startedJson();
      final roadLength = forNight(players: 2).roadLength;
      json['gate'] = {
        'roadId': _tokenAt(json, 0)['roadId'],
        'tileIndex': roadLength,
        'kind': GateKind.brokenBridge.name,
        'open': false,
      };

      expect(CityNight.tryFromJson(json), isNull);
    });

    test('a gate on the Plaza tile, the last tile of its road, is dropped and the rest restores', () {
      final json = _startedJson();
      final roadLength = forNight(players: 2).roadLength;
      json['gate'] = {
        'roadId': _tokenAt(json, 0)['roadId'],
        'tileIndex': roadLength - 1,
        'kind': GateKind.brokenBridge.name,
        'open': false,
      };

      final restored = CityNight.tryFromJson(json);

      expect(restored, isNotNull);
      expect(restored!.board.gate, isNull);
      expect(restored.toJson()['tokens'], json['tokens']);
      expect(restored.bolts('p1'), (json['bolts'] as Map<String, Object?>)['p1']);
    });
  });

  group('CityNight keeps its last-round places through a save', () {
    test('the places of the last round are saved and restore as they were', () {
      final night = CityNight.start(playerIds: const ['p1', 'p2'])..applyRound(const StubRoundPlacing());

      expect(night.toJson()['lastPlaces'], {'p1': 1, 'p2': 2});
      final restored = CityNight.tryFromJson(night.toJson());

      expect(restored, isNotNull);
      expect(restored!.lastPlaces, {'p1': 1, 'p2': 2});
      for (final id in night.playerIds) {
        expect(restored.roadworksFor(id), night.roadworksFor(id), reason: id);
      }
    });

    test('a save without lastPlaces still loads, with no places', () {
      final night = CityNight.start(playerIds: const ['p1', 'p2'])..applyRound(const StubRoundPlacing());
      final json = night.toJson()..remove('lastPlaces');

      final restored = CityNight.tryFromJson(json);

      expect(restored, isNotNull);
      expect(restored!.lastPlaces, isEmpty);
    });

    test('a list of last places loads with none and does not reject the save', () {
      final restored = CityNight.tryFromJson(_jsonWithPlaces(['p1', 'p2']));

      expect(restored, isNotNull);
      expect(restored!.lastPlaces, isEmpty);
    });

    test('a bad place is left out alone: a non-int, an id that is not a player, a place of 0', () {
      final withBadValue = CityNight.tryFromJson(_jsonWithPlaces({'p1': 'first', 'p2': 2, 'ghost': 1}));
      final withZero = CityNight.tryFromJson(_jsonWithPlaces({'p1': 0, 'p2': 2}));

      expect(withBadValue, isNotNull);
      expect(withBadValue!.lastPlaces, {'p2': 2});
      expect(withZero, isNotNull);
      expect(withZero!.lastPlaces, {'p2': 2});
    });
  });

  group('CityNight keeps which game stop is committed', () {
    test('the committed stop is saved and restores', () {
      final night = CityNight.start(playerIds: const ['p1', 'p2'])..markStopDone(2);

      expect(night.toJson()['stopDone'], 2);
      final restored = CityNight.tryFromJson(night.toJson())!;
      expect(restored.stopCommitted(2), isTrue);
      expect(restored.stopCommitted(3), isFalse);
    });

    test('a save from before the field restores with no stop committed', () {
      final json = _startedJson()..remove('stopDone');

      final restored = CityNight.tryFromJson(json);
      expect(restored, isNotNull);
      expect([for (var round = 1; round <= 5; round++) restored!.stopCommitted(round)].where((c) => c), isEmpty);
    });
  });
}
