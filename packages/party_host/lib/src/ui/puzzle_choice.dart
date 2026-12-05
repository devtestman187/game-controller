import 'package:puzzle_game/puzzle_game.dart';

/// Which puzzle to play: a specific one, or a random one of a level.
final class PuzzleChoice {
  const PuzzleChoice({required this.level, this.puzzleId, this.seatsPerSide});

  /// The level to play, or to pick a puzzle from.
  final Level level;

  /// The puzzle picked, or null for one of [level] at random.
  final String? puzzleId;

  /// How many players each side seats when a City Rush night seats its whole roster (nightSeatsPerSide), whatever
  /// the host's "players per side" setting says. Null: today's rule, the host setting limited by the level. It lives
  /// here, not on the join screen, because the round that follows reads the same number through the same choice.
  final int? seatsPerSide;
}
