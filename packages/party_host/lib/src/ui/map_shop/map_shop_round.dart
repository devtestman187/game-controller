import 'package:flutter/foundation.dart' show VoidCallback;
import 'package:protocol/protocol.dart' show ChoiceCard;

/// What a choice round looks like to the map shop's rail and cards, as plain values: the cards, what is held, whether it
/// is locked in, and the clock. The joined phone fills it from its choices state, the host phone from its stop round.
class MapShopRound {
  const MapShopRound({
    required this.cards,
    required this.pickedId,
    required this.count,
    required this.locked,
    required this.isPaused,
    required this.leftMs,
  });

  /// The cards of the round.
  final List<ChoiceCard> cards;

  /// The card held, or null.
  final String? pickedId;

  /// How many of [pickedId] are held.
  final int count;

  /// Whether the choice is locked in.
  final bool locked;

  /// Whether the round's countdown stands still.
  final bool isPaused;

  /// The time left to choose now, in milliseconds, on the clock of the device that draws it.
  final int Function() leftMs;
}

/// What a tap on the rail does, as callbacks.
class MapShopActions {
  const MapShopActions({required this.onPick, required this.onStep, required this.onLock, required this.onUndo});

  /// Takes the card, or clears it when it is the one held.
  final void Function(String cardId) onPick;

  /// Moves the count of a counted card by [delta] (1 to its cap); a card not held yet is taken.
  final void Function(String cardId, int delta) onStep;

  /// Locks the choice in.
  final VoidCallback onLock;

  /// Takes the lock back.
  final VoidCallback onUndo;
}
