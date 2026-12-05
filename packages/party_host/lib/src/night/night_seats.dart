import 'package:puzzle_game/puzzle_game.dart' show Level, maxPerSideFor;

import 'variant.dart';

/// The fewest roster players for which a City Rush night seats everyone in a Shape Race (5 to 8 players).
const nightSeatingMinPlayers = 5;

/// The most players a night holds, so the most a Shape Race seats.
const nightSeatingMaxPlayers = 8;

/// How many players each side seats in a Shape Race of [level] on a night of [rosterSize] players, or null when
/// today's rule applies (the host's "players per side" setting, clamped by the level).
///
/// A City Rush night with 5 to 8 players seats everyone: half the roster, rounded up (5 = 3+2, 6 = 3+3, 7 = 4+3,
/// 8 = 4+4), but never above what the level's pieces allow ([maxPerSideFor]: Easy 2, Medium 4, Hard 5), so the
/// host's setting does not limit it. Quick nights and 1 to 4 players return null.
///
/// The inputs are plain values so the function stays pure. [rosterSize] is the roster frozen in the CityNight at
/// night.start, never the live phone count.
int? nightSeatsPerSide({required bool cityRush, required int rosterSize, required Level level}) {
  if (!cityRush || rosterSize < nightSeatingMinPlayers || rosterSize > nightSeatingMaxPlayers) return null;
  final wanted = (rosterSize + 1) ~/ 2;
  return maxPerSideFor(level, wanted);
}

/// Whether a Shape Race of [level] may be played on this night. A City Rush night with 5 or more players allows
/// only Medium or harder (Easy holds too few pieces for everyone to have a seat); every other night allows every
/// level, as today.
bool nightAllowsShapeLevel({required bool cityRush, required int rosterSize, required Level level}) {
  if (!cityRush || rosterSize < nightSeatingMinPlayers) return true;
  return level != Level.easy;
}

/// The variants of [pool] a night of [rosterSize] players may play: Shape Race variants below Medium are dropped on a
/// City Rush night with 5 or more players ([nightAllowsShapeLevel]); every other variant, Bumper Round of any level
/// included, stays. When no Shape Race variant is left, the other games fill those rounds. The order is kept.
List<Variant> nightPoolFor(Iterable<Variant> pool, {required bool cityRush, required int rosterSize}) => [
  for (final variant in pool)
    if (variant.game != VariantGame.shapeRace ||
        nightAllowsShapeLevel(cityRush: cityRush, rosterSize: rosterSize, level: variant.tier))
      variant,
];

/// Whether the phone [playerId] may take a seat in a Shape Race. In a City Rush night only the players in the
/// [roster] frozen at night.start can; a phone that joined later watches, so it never takes a roster player's seat.
/// On any other night every phone may, as today.
bool phoneMaySeat({required bool cityRush, required Iterable<String> roster, required String playerId}) =>
    !cityRush || roster.contains(playerId);
