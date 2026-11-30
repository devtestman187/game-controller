/// What the build stop's HUD shows: the pick's clock, the stop's place in the night, the seats that have locked in
/// and whether the pick is over.
class CityHudInfo {
  /// Creates the info. The dial's ring shows [secondsLeft] of [totalSeconds]; [game] of [games] is the title;
  /// [locked] of [seats] is the locked-in pill; [isReveal] shows "0" and "Time is up" and hides the pill.
  const CityHudInfo({
    required this.secondsLeft,
    required this.totalSeconds,
    required this.game,
    required this.games,
    required this.locked,
    required this.seats,
    this.isReveal = false,
  });

  /// The seconds left of the pick.
  final int secondsLeft;

  /// The seconds the pick lasts in all, the ring's full circle.
  final int totalSeconds;

  /// The stop's game number in the night, from 1.
  final int game;

  /// The games in the night.
  final int games;

  /// The seats that have locked in.
  final int locked;

  /// The seats in the party.
  final int seats;

  /// Whether the pick is over and the stop's results show.
  final bool isReveal;
}
