import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/city_night.dart';

/// A night of [boltsById] players (in map order) that hold exactly those Bolts, built through the save format.
CityNight _nightWithBolts(Map<String, int> boltsById) {
  final json =
      jsonDecode(jsonEncode(CityNight.start(playerIds: boltsById.keys.toList()).toJson())) as Map<String, Object?>;
  json['bolts'] = boltsById;
  final night = CityNight.tryFromJson(json);
  expect(night, isNotNull);
  return night!;
}

void main() {
  group('late join Bolts: level with the fewest present player', () {
    test('holders of 9, 4 and 7 present: the joiner starts with 4', () {
      final night = _nightWithBolts({'p1': 9, 'p2': 4, 'p3': 7});

      night.lateJoin('p4');

      expect(night.bolts('p4'), 4);
    });

    test('an away player with the lowest Bolts is ignored', () {
      final night = _nightWithBolts({'p1': 9, 'p2': 1, 'p3': 7});
      night.setAbsent('p2', true);

      night.lateJoin('p4');

      expect(night.bolts('p4'), 7);
    });

    test('with nobody present the joiner starts with the fewest of all players', () {
      final night = _nightWithBolts({'p1': 9, 'p2': 3, 'p3': 7});
      for (final id in ['p1', 'p2', 'p3']) {
        night.setAbsent(id, true);
      }

      night.lateJoin('p4');

      expect(night.bolts('p4'), 3);
    });

    test('players who hold no Bolts give the joiner 0, never a negative number', () {
      final night = CityNight.start(playerIds: ['p1', 'p2']);

      night.lateJoin('p3');

      expect(night.bolts('p3'), 0);
    });

    test('a second joiner levels with the fewest present player, the first joiner included', () {
      final night = _nightWithBolts({'p1': 9, 'p2': 5});
      night.lateJoin('p3');
      night.saveBolts('p1');

      night.lateJoin('p4');

      expect(night.bolts('p3'), 5);
      expect(night.bolts('p4'), 5);
    });
  });
}
