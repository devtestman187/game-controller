/// Every word the "Meet the city" opening shows (opening1a), in one place like [ShopText] and [NightSetupText]: short
/// common words, for a child reading from the couch. The numbers (games, price, multiplier, pay) come from the City
/// Rush rules through `OpeningPlan`, never from literals in the screens.
///
/// The words follow the mockups: opening-tv, opening-iphone-host and short-opening.
abstract final class OpeningText {
  // The beat titles of the long opening, and the short opening's one title.
  static const meetTheCity = 'Meet the city';
  static const findYourSpot = 'Find your spot';
  static const theGoal = 'The goal';
  static const howBoltsWork = 'How Bolts work';
  static const shortTitle = 'City Rush';

  /// Beat 1's caption.
  static const fourCorners = 'Four corners. One Center Plaza in the middle.';

  // Beat 3: the goal.
  static const buildYourRoad = 'Build your road.';

  /// The goal for a team or party night: "Closest to the Plaza after 5 games wins."
  static String closestWins(int games) => 'Closest to the Plaza after $games games wins.';

  /// The goal for a night with one player: "Reach the Plaza in 5 games."
  static String reachPlaza(int games) => 'Reach the Plaza in $games games.';

  // Beat 4: how Bolts work.
  static const everyGamePays = 'Every game pays Bolts.';

  /// Not shown in a solo night, where there is no one to beat.
  static const winEarnMore = 'Win, earn more Bolts.';
  static const shapeRacePays = 'Shape Race pays';
  static const winningTeam = 'Winning team';
  static const otherTeam = 'Other team';

  /// A team box's pay: "3 each".
  ///
  /// provisional (tune5, seating)
  static String paysEach(int bolts) => '$bolts each';

  /// The solo box's pay under "Shape Race pays": "5".
  ///
  /// provisional (tune5, seating)
  static String soloPays(int bolts) => '$bolts';

  /// The solo box's whole line, one text: "Shape Race pays 5".
  ///
  /// provisional (tune5, seating)
  static String soloLine(int bolts) => '$shapeRacePays ${soloPays(bolts)}';

  /// The last game's line: "The last game pays x2".
  ///
  /// provisional (tune5, seating)
  static String lastGamePays(int multiplier) => 'The last game pays x$multiplier';

  static const boltsBuild = 'Bolts build your road.';

  /// The price line: "3 Bolts a tile".
  ///
  /// provisional (tune5, seating)
  static String boltsATile(int price) => price == 1 ? '1 Bolt a tile' : '$price Bolts a tile';

  /// The banner that names game 1: "Game 1: Shape Race".
  static String gameOne(String name) => 'Game 1: $name';

  // The Skip button: the TV names the host's button, the phone host just taps.
  static const skipTv = 'Host: Skip';
  static const skipPhone = 'Skip';

  /// The button that steps to the next card (and ends the opening on the last one).
  static const next = 'Next';

  /// The card counter pill: "2 of 4".
  static String cardCounter(int number, int total) => '$number of $total';

  static const _districtNames = {
    'cog-hill': 'Cog Hill',
    'candy-harbour': 'Candy Harbor',
    'pepper-park': 'Pepper Park',
    'lantern-ridge': 'Lantern Ridge',
  };
  static const _laneSuffix = '-lane';

  /// The district name for a road id: a corner is "Cog Hill", the lane beside it "Cog Hill Lane". An unknown id
  /// is returned as it is.
  static String districtName(String roadId) {
    final corner = _districtNames[roadId];
    if (corner != null) return corner;
    if (roadId.endsWith(_laneSuffix)) {
      final base = _districtNames[roadId.substring(0, roadId.length - _laneSuffix.length)];
      if (base != null) return '$base Lane';
    }
    return roadId;
  }
}
