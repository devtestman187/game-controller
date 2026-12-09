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

  /// The header's second line while the reveal puts the tiles down (T2).
  static const tilesGoingDown = 'Tiles are going down';

  /// The pill on a new tile at the reveal, at four players or fewer.
  static const plusTile = '+1 tile';

  /// The pill on a saver's line at the reveal: the Bolts the save paid.
  static String plusBolts(int bolts) => '+$bolts Bolts';

  /// The gate result: [opener] paid to open the bridge [placer] put on their road (T2-3).
  static String gateOpened(String opener, String placer) => '$opener opened $placer\'s bridge';

  /// The way on between games: pressing it starts the game of round [round].
  static String startGame(int round) => 'Start game $round';

  /// The small line over the next game's name on its title card.
  static String roundLine(int round) => 'Round $round';

  /// The host phone's next-game card: how long until the game starts by itself.
  static String startsIn(int seconds) => 'Starts in $seconds s';

  /// The next-game line while the vote has not settled the game.
  static const nextVoteWinner = 'Next: the vote winner';

  /// The banner of the round just played: who won it, from the points it paid.
  static String roundWon(List<String> names) => switch (names.length) {
    1 => '${names.first} won the round',
    2 => '${names.first} and ${names.last} won the round',
    _ => '${names.take(names.length - 1).join(', ')} and ${names.last} won the round',
  };
}
