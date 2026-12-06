/// The words of the joined phone's opening frame and map shop (opening1b), in one place: short and common, for a child
/// reading from the couch. The opening's own words (the goal, the districts) are the host's `OpeningText`; the shop's
/// card names are the ones the host sends.
abstract final class MapShopText {
  // The opening frame.
  static const yourSpot = 'Your spot:';
  static const you = 'You';

  // The rail.
  static const time = 'Time';
  static const paused = 'Paused';
  static const less = 'Less';
  static const save = 'Save';
  static const saveBonus = '+2';
  static const free = 'Free';
  static const noTile = 'No tile';
  static const lockedIn = 'Locked in';
  static const undo = 'Undo';
  static const waiting = 'Waiting for the others';

  /// The Bolts a player holds or a card costs: "1 Bolt", "7 Bolts".
  static String bolts(int count) => count == 1 ? '1 Bolt' : '$count Bolts';

  /// A greyed card's two lines: "Need 3" over "have 1".
  static String need(int cost) => 'Need $cost';
  static String have(int bolts) => 'have $bolts';

  /// The pill's text: "Sam · After game 1 of 5", or "Sam · After game 1" when the total is not known.
  static String afterGame(String name, int game, int? games) =>
      games == null ? '$name · After game $game' : '$name · After game $game of $games';

  // The dots' menu.
  static const connected = 'Connected';
  static const controllerMode = 'Controller mode';
  static const settings = 'Settings';
}
