import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/rules.dart';

/// The JSON of a night just started for two players, which restores as it is.
Map<String, Object?> _startedJson() => CityNight.start(playerIds: const ['p1', 'p2']).toJson();

/// The token list of [json]; a test edits its maps in place.
List<Object?> _tokensIn(Map<String, Object?> json) => json['tokens'] as List<Object?>;

/// The token map at [index] of [json]'s tokens.
Map<String, Object?> _tokenAt(Map<String, Object?> json, int index) => _tokensIn(json)[index] as Map<String, Object?>;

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
}
