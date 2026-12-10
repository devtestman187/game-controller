/// Every word the "Try the shop" demo screen shows (phone shop, owner decision Nov 26), in one place like
/// [NightText]: the title, the cards, the countdown and each player's row.
///
/// The words are short and common (G5), for a child reading from the couch. They live here rather than in
/// [HostText], which is at its 380-line limit and has another job adding to it.
abstract final class ShopText {
  static const title = 'Spend your Bolts';
  static const currency = 'Bolts';

  // The cards.
  static const build = 'Build';
  static const save = 'Save +2';

  /// The Save card for a night whose save bonus is [bonus]: "Save +3". [save] is the standard night's.
  static String saveTitle(int bonus) => 'Save +$bonus';
  static const roadworks = 'Roadworks';

  // The Build card when the next tile is gated: one Build pays the gate, no tile is laid (M17 stop3a).
  static const openGate = 'Open bridge';
  static const openGateDetail = 'One Build opens it. No tile.';

  // The title of the gate winner's pick of a rival to gate (M17 gate3a).
  static const gatePickTitle = 'Close a bridge';

  // The TV's announcement of the gate: who picks and why, then where the gate went (M17 flow4a e4).
  static String gatePickBanner(String name) => '$name picks a bridge to close!';
  static String gateWhy(String name, int game) => '$name won game $game. A closed bridge stops one player\'s road.';
  static String gatePlaced(String name) => 'Bridge closed on $name\'s road';

  // What the map tells the players who did not pick, once the stop is revealed (M17 remoteshop1a j6).
  static String gatePutOn(String picker, String target) => '$picker closed $target\'s bridge';
  static const noGate = 'No bridge closed this time';

  // The Roadworks card's detail, and the banner when the road crew builds a player's next tile (M17 stop3b).
  static const roadworksDetail = 'Road crew builds your next tile, free';
  static String roadCrewBanner(String name) => 'Road crew! $name built a tile';

  // The callout on the TV map when a built tile takes the lead over a rival (M17 flow4b).
  static String passes(String name, String rival) => '$name passes $rival!';

  // The host phone's own shop panel (M17 stop3b).
  static const yourShop = 'Your shop';
  static const lockIn = 'Lock in';
  static const change = 'Change';

  // The host phone's Bolt balance, the road view and the reason a card is greyed (M17 flow4b s3).
  static const yourRoad = 'Your road to the Plaza';
  static const roadFinished = 'Road is finished';
  static const roadFree = 'Free';
  static const roadUpToHere = 'Up to here';

  /// The balance line: "You have 1 Bolt", "You have 3 Bolts".
  static String youHaveBolts(int bolts) => 'You have ${_bolts(bolts)}';

  /// Why a card cannot be taken for want of Bolts: "Need 3 Bolts, you have 1".
  static String needBolts(int cost, int bolts) => 'Need ${_bolts(cost)}, you have $bolts';

  static String _bolts(int count) => count == 1 ? '1 Bolt' : '$count $currency';

  // The line shown instead of a round when no phone has joined.
  static const needsPhones = 'Join with phones to try the shop';

  // A player's row while the round runs, and once it ends.
  static const lockedIn = 'ready';
  static const choosing = 'picking...';
  static const timeUp = 'Time is up';
  static const nothing = 'Nothing';
  static const byDefault = ' (by default)';

  /// The build stop's title: "Build stop · game 2 of 5".
  static String stopTitle(int game, int games) => 'Build stop · game $game of $games';

  /// The HUD legend's two rows: a tile the stop's players built, and one not built yet.
  static const legendBuilt = 'Built road';
  static const legendUnbuilt = 'Not built yet';

  /// The locked-in count: "5 of 8 locked in".
  static String lockedCount(int locked, int seats) => '$locked of $seats ready';

  /// The countdown: "12 s left".
  static String secondsLeft(int seconds) => '$seconds s left';

  /// The label over the number on the map once every seat has locked in: "Building in" 5, 4, 3, 2, 1.
  static const buildingIn = 'Building in';

  // The compact seat status, when the full row does not fit the seat column (M17 flow4b f3): no cost, a trailing
  // mark for a default.
  /// The compact seat word once the player has locked in: "ready".
  static const compactReady = 'ready';

  /// The compact seat word while the player is still choosing: "choosing".
  static const compactChoosing = 'choosing';

  /// The compact seat word for a Save: "Save".
  static const compactSave = 'Save';

  /// The compact seat word for a gate pick: "Gate".
  static const compactGate = 'Gate';

  /// The mark after a compact row whose choice was a default: "*".
  static const compactByDefault = '*';

  /// The compact Build status: "Build 2".
  static String compactBuild(int count) => '$build $count';

  /// One player's row: "Ann: Build 2 = 6 Bolts".
  static String row(String name, String what) => '$name: $what';

  /// What a stacked card came to: "Build 2 = 6 Bolts".
  static String counted(String title, int count, int total, String unit) => '$title $count = $total $unit';
}
