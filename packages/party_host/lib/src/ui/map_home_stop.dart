import 'package:flutter/widgets.dart';

import '../city/art/city_scene.dart';
import '../city/stop_reveal_steps.dart';

/// What a running stop adds to the map home: the clock, who has locked in, the lock-in hold and the reveal.
class MapHomeStop {
  /// Creates the stop's state: game [game] with [secondsLeft] of [totalSeconds] on the timer and [seatCount] seats, of
  /// which [lockedIds] have locked in.
  const MapHomeStop({
    required this.game,
    required this.secondsLeft,
    required this.totalSeconds,
    required this.lockedIds,
    required this.seatCount,
    this.holdSeconds,
    this.isReveal = false,
    this.before,
    this.revealSteps,
    this.onRevealStep,
    this.banner,
  });

  /// The stop's game number in the night, from 1.
  final int game;

  /// The seconds left to choose.
  final int secondsLeft;

  /// The seconds the pick lasts in all, the dial ring's full circle.
  final int totalSeconds;

  /// The players who have locked in.
  final Set<String> lockedIds;

  /// How many players take part in the stop.
  final int seatCount;

  /// The seconds of the lock-in hold, 5 down to 1, shown as "Building in" over the map; null when no hold runs.
  final int? holdSeconds;

  /// Whether the stop is over and its choices are shown.
  final bool isReveal;

  /// The board before the stop, from which the reveal starts, and the tiles it shows one by one; with both set and
  /// [isReveal] the map plays the reveal.
  final CitySnapshot? before;
  final List<RevealStep>? revealSteps;

  /// Called as the reveal shows each tile, for its sound.
  final void Function(RevealStep step)? onRevealStep;

  /// The gate banner (who picks and why, or where the gate went), or null for none.
  final Widget? banner;
}
