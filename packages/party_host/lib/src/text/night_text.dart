/// Every word the party night's screens show a player (M14 c1, design section
/// 4), in one place like [HostText] (M13, design section 7): the picker's card,
/// the start card, the round's Next, the scoreboard and its final scores, and
/// the question asked when the host leaves.
///
/// The words are short and common (G5), for a child reading from the couch; a
/// number always stands beside an icon or a word, never alone. They live here
/// rather than in [HostText], which is near its limit and has another job
/// adding to it. The awards' own names and lines are the catalogue's data
/// (`night_awards.dart`), as a game's puzzle names are the puzzle data's.
abstract final class NightText {
  // The game picker's card.
  static const partyNight = 'Party night';
  static const partyNightLine = '3 or 5 rounds, points, awards';

  // The start card.
  static const rounds = 'Rounds';
  static const threeRounds = '3 rounds';
  static const fiveRounds = '5 rounds';

  /// A City Rush night's length, fixed at five games, shown in the header's pill in place of the round chips.
  static const cityRushGames = 'City Rush: 5 games';
  static const awardsTitle = "The night's three awards";
  static const catLine = "The cat visits the side that's ahead.";
  static const bumperRound = 'Bumper Round';

  /// The start button's label while no player has joined: it goes live when the first seat does.
  static const waitingForPlayer = 'Waiting for a player...';
  static const soon = 'Soon';

  /// One player's phone is an old app, which plays the round with simple buttons:
  /// "Bartholome has an old app and will play with simple buttons."
  static String oldApp(String name) => '$name has an old app and will play with simple buttons.';

  /// Two or more such phones, counted rather than named so the line stays one
  /// line on the TV: "2 players have an old app and will play with simple buttons."
  static String oldAppCount(int count) => '$count players have an old app and will play with simple buttons.';

  /// Which round the host is about to pick a game for: "Pick round 1".
  static String pickRound(int round) => 'Pick round $round';

  // The results' buttons in a night.
  static const next = 'Next';

  /// Ended the night on the round just played, beside Next before the night's
  /// last round (B-021); [endNight] is the question asked when the host leaves.
  static const endNightNow = 'End night';

  // The scoreboard.
  static String roundOf(int round, int of) => 'Round $round of $of';
  static String gameOf(int game, int of) => 'Game $game of $of';
  static const lastRoundBanner = 'Last round: double points!';
  // City Rush's last game (lesstext M4): the bolt and "x2" beside it say the bonus is Bolts (rules.dart doubles them).
  static const lastGameBanner = 'Last game!';

  /// The red chip under the last-round banner: the points multiplier the last round pays.
  static const lastRoundChip = 'x2';
  static const finalScores = 'Final scores';
  static const backToGames = 'Back to games';

  /// The between-games footer's button that opens the game settings, and that screen's title.
  static const settings = 'Settings';
  static const gameSettings = 'Game settings';

  /// Under a City Rush champion's name: the Plaza distance alone decided it.
  static const crownPlaza = 'Closest to the Plaza';

  /// Under a City Rush champion's name: a tie on distance was broken by Bolts.
  static const crownPlazaBolts = 'Closest to the Plaza, most Bolts';

  /// Under each City Rush champion's name when distance and Bolts were both level.
  static const crownPlazaShared = 'Closest to the Plaza, shared';

  /// The scoreboard's footer when the night picks the next game: what comes next and why (no reason: just the game).
  static String nextGame(String game, String? why) => why == null ? 'Next: $game' : 'Next: $game, $why';
  static const startNow = 'Start now';

  /// What a round added to a player's total: "+7".
  static String roundPoints(int points) => '+$points';

  /// A player's place, shared with the players level with them: "1", "3=".
  static String place(int place, {required bool tied}) => tied ? '$place=' : '$place';

  /// A player's name on a row: their nickname, or their number when they have
  /// none ("P3"). A player the night never met has neither number nor name.
  static String playerName(String? nickname, int number) => nickname ?? 'P$number';

  // The awards' reveal between the last results and the final scores (design
  // section 6, frame 6).
  static const notWon = 'Not won tonight';

  /// What an award adds to a winner's total: "+3 points".
  static String awardPoints(int points) => '+$points points';

  // Leaving the night.
  static const endNight = 'End the party night?';
  static const yes = 'Yes';
  static const no = 'No';

  /// The host's line when a game in the night ended because the host was away too long.
  static const awayTooLong = 'The game ended because you were away too long.';
}
