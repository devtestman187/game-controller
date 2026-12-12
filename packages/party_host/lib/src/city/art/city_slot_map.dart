/// Which character colour slot each seated road wears (M17 map redesign, batch 2a): a pure function of the snapshot,
/// with no drawing and no clock.
library;

import 'city_grid.dart';
import 'city_scene.dart';

/// Looks up the character colour slot (1 to 6) a player chose, by player id. A null answer (or no lookup at all)
/// means the road takes the slot of its seat.
typedef CitySlotOf = int? Function(String playerId);

/// The colour slot (0 to 5, a character's `colourSlot` minus one) of each seated road, by seat.
///
/// A road is seated while a token stands on it. Its slot is the owner's colour slot minus one from [slotOf], or
/// seat % 6 when [slotOf] is null or answers null for that player. Several seats may share a slot. Unseated
/// roads are absent from the result.
Map<int, int> citySeatSlots(CitySnapshot snapshot, {CitySlotOf? slotOf}) {
  final slots = <int, int>{};
  for (final token in snapshot.tokens) {
    final seat = citySeatOf(token.roadId);
    final colourSlot = slotOf?.call(token.playerId);
    slots.putIfAbsent(seat, () => colourSlot == null ? seat % 6 : colourSlot - 1);
  }
  return slots;
}
