import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/look_settings.dart' show MapTime;
import 'package:toy_look/toy_look.dart' show LookChoice;

/// A night for two players whose first game is day when [firstGameDay] is true.
CityNight _night({bool firstGameDay = false}) =>
    CityNight.start(playerIds: const ['p1', 'p2'], firstGameDay: firstGameDay);

void main() {
  group('the Map setting, Mix: game 0 follows the Look palette at night start, then the games alternate', () {
    test('with Look Sunny at night start, the games run day, night, day', () {
      final night = _night(firstGameDay: firstGameIsDay(LookChoice.sunny, DateTime(2026, 12, 12, 21)));

      expect(
        [for (var game = 0; game < 3; game++) night.boardTimeFor(game, mapTime: MapTime.mix)],
        [true, false, true],
      );
    });

    test('with Look Night at night start, the games run night, day, night', () {
      final night = _night(firstGameDay: firstGameIsDay(LookChoice.night, DateTime(2026, 12, 12, 12)));

      expect(
        [for (var game = 0; game < 3; game++) night.boardTimeFor(game, mapTime: MapTime.mix)],
        [false, true, false],
      );
    });
  });

  group('the Map setting, Day and Night hold one time for every game', () {
    test('Day is day for every game, whatever the first game was', () {
      for (final firstGameDay in [true, false]) {
        final night = _night(firstGameDay: firstGameDay);
        expect(
          [for (var game = 0; game < 4; game++) night.boardTimeFor(game, mapTime: MapTime.day)],
          [true, true, true, true],
        );
      }
    });

    test('Night is night for every game, whatever the first game was', () {
      for (final firstGameDay in [true, false]) {
        final night = _night(firstGameDay: firstGameDay);
        expect(
          [for (var game = 0; game < 4; game++) night.boardTimeFor(game, mapTime: MapTime.night)],
          [false, false, false, false],
        );
      }
    });
  });

  group('the first game\'s time is fixed at night start and saved', () {
    test('a Sunny or day first game is saved and restores as the first game of Mix', () {
      final night = _night(firstGameDay: true);

      expect(night.toJson()['firstGameDay'], isTrue);
      final restored = CityNight.tryFromJson(night.toJson())!;
      expect(
        [for (var game = 0; game < 3; game++) restored.boardTimeFor(game, mapTime: MapTime.mix)],
        [true, false, true],
      );
    });

    test('a night for a night first game saves false and restores as night first', () {
      final night = _night();

      expect(night.toJson()['firstGameDay'], isFalse);
      final restored = CityNight.tryFromJson(night.toJson())!;
      expect(restored.boardTimeFor(0, mapTime: MapTime.mix), isFalse);
      expect(restored.boardTimeFor(1, mapTime: MapTime.mix), isTrue);
    });

    test('a save without the field restores and reads Night', () {
      final json = _night(firstGameDay: true).toJson()..remove('firstGameDay');

      final restored = CityNight.tryFromJson(json)!;

      expect(restored.boardTimeFor(0, mapTime: MapTime.mix), isFalse);
      expect(restored.boardTimeFor(1, mapTime: MapTime.mix), isTrue);
    });
  });

  group('the Auto Look resolves by the clock at night start', () {
    test('Auto is day from 7:00 to 18:59 and night from 19:00', () {
      expect(firstGameIsDay(LookChoice.auto, DateTime(2026, 12, 12, 7)), isTrue);
      expect(firstGameIsDay(LookChoice.auto, DateTime(2026, 12, 12, 18, 59)), isTrue);
      expect(firstGameIsDay(LookChoice.auto, DateTime(2026, 12, 12, 19)), isFalse);
      expect(firstGameIsDay(LookChoice.auto, DateTime(2026, 12, 12, 6, 59)), isFalse);
    });
  });
}
