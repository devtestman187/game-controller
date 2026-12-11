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

  /// The Save coin's text: "+2", or the night's own bonus ("+3").
  static String saveBonus(int bonus) => '+$bonus';
  static const free = 'Free';
  static const noTile = 'No tile';
  static const lockedIn = 'Ready';
  static const undo = 'Undo';
  static const waiting = 'Waiting for the others';

  // The map's own marks: the camera button and the planned tiles' chip.
  static const wholeCity = 'Whole city';
  static const myRoad = 'My road';
  static const upToHere = 'Up to here';

  /// The Bolts a player holds or a card costs: "1 Bolt", "7 Bolts".
  static String bolts(int count) => count == 1 ? '1 Bolt' : '$count Bolts';

  /// A greyed card's reason, on one line at every rail width: "Need 3 Bolts". The balance is on the rail's Bolts tile.
  static String needBolts(int cost) => 'Need ${bolts(cost)}';

  /// The pill's text: "Sam · After game 1 of 5", or "Sam · After game 1" when the total is not known.
  static String afterGame(String name, int game, int? games) =>
      games == null ? '$name · After game $game' : '$name · After game $game of $games';

  // The tap card (map-home A6): a token's standing and a gate's road.
  /// "4 to go": the tiles between a token and the Plaza.
  static String toGo(int tiles) => '$tiles to go';

  /// "2nd, 4 to go": a token card's standing line.
  static String placeToGo(String place, int tiles) => '$place, ${toGo(tiles)}';

  /// Who a token is when the phone has no name for it.
  static const someone = 'Someone';

  /// The gate's line: "Bridge on Sam's road", or "Bridge on your road" on the player's own. The kind is the board's
  /// gate kind name; a kind this build does not know reads "Gate".
  static String gateOn(String kind, {required String? owner}) {
    final what = switch (kind) {
      'brokenBridge' => 'Bridge',
      'potholeField' => 'Potholes',
      'riverFerry' => 'Ferry',
      _ => 'Gate',
    };
    return owner == null ? '$what on your road' : "$what on $owner's road";
  }

  /// How a gate opens: its road's owner builds the tile it stands on (the Open gate card), or it is open already.
  static const gateOpen = 'Open';

  /// "Sam pays 3 Bolts to open it. No new tile.", or "You pay ..." when [owner] is null (the player's own road). It never
  /// says who placed the gate: the wire does not carry that.
  static String gateOpens({required String? owner, required int cost}) =>
      '${owner == null ? 'You pay' : '$owner pays'} ${bolts(cost)} to open it. No new tile.';

  /// The words on each side of a player's name in [line], a sentence built with the name once: the name's face stands
  /// between them on the card. [line] is called with a private mark standing for the name.
  static ({String before, String after}) aroundName(String Function(String name) line) {
    const mark = '';
    final text = line(mark);
    final at = text.indexOf(mark);
    return (before: text.substring(0, at), after: text.substring(at + mark.length));
  }

  static const close = 'Close';

  // The dots' menu.
  static const connected = 'Connected';
  static const controllerMode = 'Controller mode';
  static const settings = 'Settings';
}
