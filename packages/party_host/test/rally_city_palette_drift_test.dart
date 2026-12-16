import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_v7_palette.dart';
import 'package:rally_game/rally_game.dart';

// Rally's Toy Town v7 ground, road and curb values are copies of City Rush's (rally_v7_look.dart says so). This test
// fails if either side changes one colour without the other, so the two looks cannot drift apart unnoticed.
void main() {
  test('the shared grass shades match City Rush, by day and at night', () {
    expect(rallyV7GrassDay, equals(cityV7GrassDay));
    expect(rallyV7GrassNight, equals(cityV7GrassNight));
  });

  test('the shared road surface matches City Rush, by day and at night', () {
    expect(rallyV7RoadDay, equals(cityV7RoadDay));
    expect(rallyV7RoadNight, equals(cityV7RoadNight));
  });

  test('the shared curb top matches City Rush, by day and at night', () {
    expect(rallyV7CurbDay, equals(cityV7CurbDay));
    expect(rallyV7CurbNight, equals(cityV7CurbNight));
  });
}
