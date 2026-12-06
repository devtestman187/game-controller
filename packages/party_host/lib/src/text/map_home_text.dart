/// Every word the TV's map home screen adds (map-home B3), apart from the night's own texts in [NightText] and the
/// shop's in [ShopText]. [HostText] is at its line limit, so these live here.
abstract final class MapHomeText {
  /// The header's first line, once game [game] of [games] is played: "After game 4 of 5".
  static String afterGame(int game, int games) => 'After game $game of $games';

  /// The header's second line between games: why the crown stands where it does.
  static const closestLeads = 'Closest to the Plaza leads';

  /// The header's second line at a stop with four players or fewer: where the shop is (the count has its own pill).
  static const shopOnPhone = 'Shop: on your phone';

  /// The header's second line at a stop with five players or more, where no pill has room for the count.
  static String lockedIn(int locked, int seats) => '$locked of $seats locked in';

  /// A line's distance to the Plaza: "3 to go", or that the player stands in it.
  static String toGo(int tiles) => tiles <= 0 ? 'At the Plaza' : '$tiles to go';

  /// A line's status while the stop is open and the player has not locked in.
  static const choosing = 'Choosing';

  /// The banner of the round just played: who won it, from the points it paid.
  static String roundWon(List<String> names) => switch (names.length) {
    1 => '${names.first} won the round',
    2 => '${names.first} and ${names.last} won the round',
    _ => '${names.take(names.length - 1).join(', ')} and ${names.last} won the round',
  };
}
