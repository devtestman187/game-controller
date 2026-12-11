import 'package:flutter/widgets.dart';

import '../city/art/city_scene.dart';
import '../city/stop_cards.dart';
import '../city/stop_reveal_steps.dart';
import '../night/city_stop_provider.dart';
import '../text/map_home_text.dart';
import '../text/shop_text.dart';
import 'city_sentence.dart';

/// The players who saved at [reveal] (none while the stop is open).
Set<String> revealSavers(List<StopReveal>? reveal) => {
  for (final r in reveal ?? const <StopReveal>[])
    if (r.saved) r.playerId,
};

/// The players whose road crew built a tile at [reveal], in the reveal's order, each with whether Roadworks was their
/// default pick (none while the stop is open).
Map<String, bool> revealRoadCrew(List<StopReveal>? reveal) => {
  for (final r in reveal ?? const <StopReveal>[])
    if (r.roadCrew) r.playerId: r.byDefault,
};

/// What the gate did at the reveal of [stop] as sentence parts: who opened whose bridge, where it was put when nobody
/// opened it, or that no gate was picked. Each named player is a face of the seat [seatOf] gives (a name with no seat
/// stays words). Null while the stop is open or when no gate pick ran.
List<SentencePart>? revealGateParts(
  CityStopState stop,
  String Function(String id) nameOf,
  int? Function(String id) seatOf,
) {
  final reveal = stop.reveal;
  final picker = stop.controller.gateWinner;
  if (reveal == null || picker == null) return null;
  final target = stop.controller.gateTarget;
  if (target == null) return const [SentencePart.words(ShopText.noGate)];
  final isOpened = reveal.any((r) => r.playerId == target && r.openedGate);
  // The names come in the order the line says them: the opener alone when opened, else the picker then the target.
  if (isOpened) {
    return sentenceParts([
      SentenceName(nameOf(target), seatOf(target)),
    ], (n) => MapHomeText.gateOpened(n[0], nameOf(picker)));
  }
  return sentenceParts([
    SentenceName(nameOf(picker), seatOf(picker)),
    SentenceName(nameOf(target), seatOf(target)),
  ], (n) => ShopText.gatePutOn(n[0], n[1]));
}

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
    this.saverIds = const {},
    this.gateParts,
    this.roadCrew = const {},
  });

  /// The players whose road crew built a tile at the reveal, each with whether Roadworks was their default pick.
  final Map<String, bool> roadCrew;

  /// The road crew's lines at the reveal, one per player, named with [nameOf].
  List<String> crewLines(String Function(String id) nameOf) => [
    for (final id in roadCrew.keys) ShopText.roadCrewBanner(nameOf(id)),
  ];

  /// The same lines as sentence parts: the words of [crewLines] with each name as a face of the seat [seatOf] gives (the
  /// name stays words for a null seat).
  List<List<SentencePart>> crewParts(String Function(String id) nameOf, int? Function(String id) seatOf) => [
    for (final id in roadCrew.keys)
      sentenceParts([SentenceName(nameOf(id), seatOf(id))], (n) => ShopText.roadCrewBanner(n[0])),
  ];

  /// The note on each line once the tiles are down: a saver's Bolts, a road crew player's Roadworks (and that it was the
  /// default).
  Map<String, String> revealNotes(int saveBonus) => {
    for (final id in saverIds) id: MapHomeText.plusBolts(saveBonus),
    for (final MapEntry(key: id, value: isDefault) in roadCrew.entries)
      id: ShopText.roadworks + (isDefault ? ShopText.byDefault : ''),
  };

  /// The players who saved at the reveal: their lines say what the save paid once the tiles are down.
  final Set<String> saverIds;

  /// What the gate did at the reveal ("Sam opened Ava's bridge") as sentence parts, or null for no gate line.
  final List<SentencePart>? gateParts;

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
