import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/art/city_slot_map.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';

import 'city_art_support.dart';

/// A snapshot with one token per player, each standing on the road of the seat given for that player.
CitySnapshot _onSeats(Map<String, int> seatOfPlayer) => CitySnapshot(
  board: boardFor(2),
  rules: CityRules.standard,
  tilesBuilt: const {},
  tokens: [for (final e in seatOfPlayer.entries) Token(playerId: e.key, roadId: cityRoadIds[e.value], tilePosition: 1)],
  bolts: null,
  hasRoadworks: false,
);

void main() {
  test('with no slotOf each seat takes its slot from seat % 6', () {
    expect(citySeatSlots(_onSeats({'a': 0, 'b': 7})), {0: 0, 7: 1});
  });

  test('a player the slotOf answers null for falls back to seat % 6', () {
    expect(citySeatSlots(_onSeats({'a': 6}), slotOf: (id) => null), {6: 0});
  });

  test('a null answer falls back per player while the others use their colour slot', () {
    expect(citySeatSlots(_onSeats({'a': 2, 'b': 6}), slotOf: (id) => id == 'a' ? 4 : null), {2: 3, 6: 0});
  });

  test('the colour slot is used as colourSlot minus one', () {
    expect(citySeatSlots(_onSeats({'a': 2, 'b': 5}), slotOf: (id) => id == 'a' ? 4 : 1), {2: 3, 5: 0});
  });

  test('three players sharing one colour slot keep three seats with that slot', () {
    expect(citySeatSlots(_onSeats({'a': 1, 'b': 3, 'c': 4}), slotOf: (id) => 1), {1: 0, 3: 0, 4: 0});
  });

  test('unseated roads are absent from the map', () {
    final slots = citySeatSlots(_onSeats({'a': 0, 'b': 2}));
    expect(slots.keys, unorderedEquals([0, 2]));
    expect(slots.containsKey(1), isFalse);
    expect(slots.containsKey(7), isFalse);
  });
}
