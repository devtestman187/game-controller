import '../city/city_night.dart';
import '../city/rules.dart';
import '../text/night_setup_text.dart';
import '../text/opening_text.dart';
import 'variant.dart';

/// One beat of the opening, with the seconds it lasts. The long opening plays the first four (20 s); the short one
/// plays [shortFrame] alone (8 s).
enum OpeningBeat {
  meetTheCity(4),
  findYourSpot(6),
  theGoal(5),
  howBolts(5),
  shortFrame(8);

  const OpeningBeat(this.seconds);

  /// How long the beat lasts, in seconds.
  final int seconds;
}

/// What beat 4's pay boxes show. Provisional until tune5 and seating.
enum OpeningPay {
  /// "Winning team" and "Other team": game 1 is a Shape Race with two sides (2 to 8 players).
  team,

  /// "Shape Race pays 5": one player, game 1 a Shape Race.
  solo,

  /// No boxes: game 1 is unknown, or is not a Shape Race.
  none,
}

/// One player of the opening: who, where they sit and which road is theirs.
final class OpeningPlayer {
  const OpeningPlayer({required this.playerId, required this.seat, required this.roadId, required this.district});

  final String playerId;

  /// The seat, 0 to 7: the four corners in order, then the lane beside each corner.
  final int seat;

  /// The id of the player's road, as the board names it.
  final String roadId;

  /// The road's name for the screen ("Cog Hill", "Cog Hill Lane").
  final String district;
}

/// What the opening shows and for how long, as plain data. It is built once from the [CityNight] frozen at
/// `night.start`, so a phone that joins or drops afterward does not change it; it never reads the live roster.
final class OpeningPlan {
  const OpeningPlan._({
    required this.long,
    required this.beats,
    required this.players,
    required this.hasLanes,
    required this.price,
    required this.saveBonus,
    required this.games,
    required this.lastGameMultiplier,
    required this.gameName,
    required this.kids,
    required this.pay,
    required this.winnerBolts,
    required this.loserBolts,
    required this.soloBolts,
  });

  /// The plan for [night]: the long opening or, when [long] is false, the short one. [gameOne] is game 1, or null
  /// when it is not known yet (a rotating picker before a button is pressed). [kids] is the night settings' Kids flag.
  factory OpeningPlan.from({required CityNight night, required bool kids, required bool long, VariantGame? gameOne}) {
    final rules = night.rules;
    final seats = [...rules.corners, for (final corner in rules.corners) '$corner${rules.laneSuffix}'];
    final players = [
      for (final id in night.playerIds)
        if (night.tokenOf(id) case final token?)
          OpeningPlayer(
            playerId: id,
            seat: seats.indexOf(token.roadId),
            roadId: token.roadId,
            district: OpeningText.districtName(token.roadId),
          ),
    ]..sort((a, b) => a.seat.compareTo(b.seat));
    final count = players.length;
    final isShapeRace = gameOne == VariantGame.shapeRace;
    // Shape Race has two sides, so 2 to 8 players have a winning and another team: 2 to 4 by the host's setting,
    // 5 to 8 because a City Rush night seats the whole roster (night_seats.dart). Game 1 at 5 to 8 is never an Easy
    // Shape Race, which could not seat everyone; a Bumper Round game 1 has no sides and no boxes.
    final pay = switch ((isShapeRace, count)) {
      (true, 1) => OpeningPay.solo,
      (true, >= 2 && <= 8) => OpeningPay.team,
      _ => OpeningPay.none,
    };
    return OpeningPlan._(
      long: long,
      beats: long
          ? const [OpeningBeat.meetTheCity, OpeningBeat.findYourSpot, OpeningBeat.theGoal, OpeningBeat.howBolts]
          : const [OpeningBeat.shortFrame],
      players: List.unmodifiable(players),
      hasLanes: count > rules.corners.length,
      price: rules.tileCost,
      saveBonus: rules.saveBonus,
      games: rules.nightGames,
      lastGameMultiplier: rules.lastGameMultiplier,
      gameName: gameOne == null ? null : NightSetupText.gameName(gameOne),
      kids: kids,
      pay: pay,
      winnerBolts: pay == OpeningPay.team ? teamWinnerBolts : null,
      loserBolts: pay == OpeningPay.team ? teamLoserBolts : null,
      soloBolts: pay == OpeningPay.solo ? rules.placementBolts.first : null,
    );
  }

  /// Whether this is the long opening (four beats, 20 s) rather than the short one (one frame, 8 s).
  final bool long;

  /// The beats, in order.
  final List<OpeningBeat> beats;

  /// The players in seat order.
  final List<OpeningPlayer> players;

  /// Whether the roster fills lanes as well as corners (5 to 8 players).
  final bool hasLanes;

  /// The Bolts one tile costs, from the rules for this roster size.
  final int price;

  /// The Bolts a Save gives, from the rules: the night's own save bonus.
  final int saveBonus;

  /// The games in the night, from the rules.
  final int games;

  /// The factor the last game's pay is multiplied by, from the rules.
  final int lastGameMultiplier;

  /// Game 1's name for the banner, or null when game 1 is not known.
  final String? gameName;

  /// Whether the night is a Kids night.
  final bool kids;

  /// Which pay boxes beat 4 shows.
  final OpeningPay pay;

  /// A winning team player's Bolts for a game, when [pay] is [OpeningPay.team]; otherwise null.
  final int? winnerBolts;

  /// The other team's Bolts for a game, when [pay] is [OpeningPay.team]; otherwise null.
  final int? loserBolts;

  /// The Bolts for first place, when [pay] is [OpeningPay.solo]; otherwise null.
  final int? soloBolts;

  /// How many players the night started with.
  int get playerCount => players.length;

  /// Whether there is one player.
  bool get solo => playerCount == 1;

  /// The opening's length in seconds.
  int get totalSeconds => beats.fold(0, (sum, beat) => sum + beat.seconds);
}
