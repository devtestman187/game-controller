import 'dart:math';

import 'package:connection/connection.dart';
import 'package:game_kit/game_kit.dart';

import 'cat_chaos.dart';
import 'cat_view.dart';
import 'game.dart';
import 'golden_slot.dart';
import 'present.dart';
import 'present_rules.dart';
import 'puzzle.dart';
import 'puzzle_values.dart';
import 'settings.dart';
import 'snapshot.dart';
import 'split_layout.dart';

// [PuzzleSide] lives with the piece values now that the rules count a side's
// points (M14 a1); it is still imported from here by the match's callers.
export 'puzzle_values.dart' show PuzzleSide;

/// Who plays whom, from how many players joined each side (PRD v2 "Modes
/// and layout"). [solo] and [team] play on one board; the others race on
/// the split screen.
enum MatchFormat {
  solo('solo'),
  team('team'),
  oneVsOne('1v1'),
  twoVsOne('2v1'),
  twoVsTwo('2v2'),
  threeVsThree('3v3'),
  fourVsFour('4v4'),
  uneven('uneven');

  const MatchFormat(this.label);

  /// The name in analytics records.
  final String label;

  bool get split => this != solo && this != team;

  /// The format for these sides. A side holds up to four players; any unequal
  /// split other than 2 vs 1 is [uneven].
  static MatchFormat of(Map<String, PuzzleSide> teams) {
    final left = teams.values.where((s) => s == PuzzleSide.left).length;
    final right = teams.length - left;
    if (left == 0 || right == 0) return teams.length >= 2 ? team : solo;
    if (left == 1 && right == 1) return oneVsOne;
    if (left == 2 && right == 2) return twoVsTwo;
    if (left == 3 && right == 3) return threeVsThree;
    if (left == 4 && right == 4) return fourVsFour;
    if ((left == 2 && right == 1) || (left == 1 && right == 2)) return twoVsOne;
    return uneven;
  }
}

/// How a match ended.
final class MatchResult {
  const MatchResult({required this.format, required this.sides, this.winner, required this.round});

  final MatchFormat format;

  /// Each side's result (one entry on one board).
  final Map<PuzzleSide, PuzzleResult> sides;

  /// The side that won the race, or null: a draw, or a one-board game.
  final PuzzleSide? winner;

  /// The round as the party night reads it (M14 a1, N1): points, counters and
  /// a line per player. Built here, so `party_host` needs nothing of ours.
  final RoundResult round;

  /// A race that nobody won: equal pieces at time-up (including none), or
  /// both sides finishing in the same frame.
  bool get draw => format.split && winner == null;

  /// "win", "loss" or "draw" for a side in a race; on one board, "win" for a
  /// finished puzzle and "loss" at time-up.
  String outcomeFor(PuzzleSide side) {
    if (!format.split) return sides[side]?.finished == true ? 'win' : 'loss';
    if (winner == null) return 'draw';
    return winner == side ? 'win' : 'loss';
  }
}

/// One side's game in a match: who plays on it, and their rules.
final class MatchSide {
  MatchSide(this.side, this.game);

  final PuzzleSide side;
  final PuzzleGame game;
}

/// Shape Race for 1 to 4 players (PRD v2 M11): one board for a solo player
/// or a team of two, or two boards side by side, each with its own tray,
/// against one clock. On phones ([LayoutTarget.phones]) each side plays in the
/// same on-a-phone world, tray on top, and a solo player has the one side
/// (m12 §0.4–0.5). Players play only on their own side, so they stay in their
/// own half. The first side to finish wins; at time-up the side with more
/// pieces placed wins, and equal counts are a draw. Players who didn't join a
/// side just watch.
class PuzzleMatch {
  PuzzleMatch(
    this.puzzle, {
    required Map<String, PuzzleSide> teams,
    PuzzleSettings settings = PuzzleSettings.defaults,
    required Random random,
    this.target = LayoutTarget.screen,
  }) : teams = Map.unmodifiable(teams),
       format = MatchFormat.of(teams),
       seed = random.nextInt(1 << 32),
       _settings = settings,
       _golden = GoldenSlot(random) {
    // Both sides start with the same tray, mirrored, so the race is fair: the
    // layout picks the angles and sizes the tray for them. A one-board screen
    // match has no layout; one on phones shows the layout's left world.
    final layout = format.split || target == LayoutTarget.phones ? SplitLayout.of(puzzle, seed, target: target) : null;
    // The side the one board plays for: every game counts its side's points
    // (M14 a1).
    final one = teams.values.firstOrNull ?? PuzzleSide.left;
    sides = switch (layout) {
      null => [MatchSide(one, PuzzleGame(puzzle, settings: settings, random: Random(seed), side: one))],
      final SplitLayout l when format.split => [
        MatchSide(
          PuzzleSide.left,
          PuzzleGame(puzzle, settings: settings, random: Random(seed), field: l.left, angles: l.angles),
        ),
        MatchSide(
          PuzzleSide.right,
          PuzzleGame(
            puzzle,
            settings: settings,
            random: Random(seed),
            field: l.right,
            angles: l.angles,
            side: PuzzleSide.right,
          ),
        ),
      ],
      final SplitLayout l => [
        MatchSide(
          one,
          PuzzleGame(puzzle, settings: settings, random: Random(seed), field: l.left, angles: l.angles, side: one),
        ),
      ],
    };
    _cat = CatChaos(games: [for (final s in sides) s.game], oneBoard: !format.split, seed: seed, settings: settings);
    for (final s in sides) {
      s.game.cat = _cat;
      s.game.golden = format.split ? _golden : null;
    }
  }

  final Puzzle puzzle;

  /// The world the sides are laid out in (m12 §0.4), from the view's setup:
  /// the split screen, or one side per phone.
  final LayoutTarget target;

  /// The seed the trays were laid out from, kept so a snapshot can rebuild
  /// the same layout.
  final int seed;

  /// Each player's side.
  final Map<String, PuzzleSide> teams;
  final MatchFormat format;

  /// One side, or left then right.
  late final List<MatchSide> sides;

  /// The cat both sides' games ask about a shoo (M14 a2).
  late final CatChaos _cat;

  /// The hot-potato present (M17 r3b): on Calm and Lively it replaces the cat's knock (owner Q4).
  final _present = PresentRules();
  final GoldenSlot _golden;

  PuzzleSettings _settings;

  MatchResult? _result;

  /// Null until the match is over.
  MatchResult? get result => _result;

  /// The cat while it is out (M14 a2), as the frame carries it; null while it
  /// is away.
  CatView? get cat => _cat.view;

  /// The present while it is out (M17 r3c); null while it is away.
  PresentState? get present => _present.state;

  /// The target the golden slot glows on (M17 race1c r3e), or null while none does.
  int? get golden => _golden.slot;
  set settings(PuzzleSettings s) {
    for (final side in sides) {
      side.game.settings = s;
    }
    _cat.settings = s;
    _settings = s;
  }

  /// The game a side plays (on one board, the only one).
  PuzzleGame gameOf(PuzzleSide side) => (sides.where((s) => s.side == side).firstOrNull ?? sides.first).game;

  /// The side a player plays on, or null for someone watching.
  PuzzleSide? sideOf(String playerId) => teams[playerId];

  /// The game a player plays in, or null for someone watching.
  PuzzleGame? gameFor(String playerId) => teams.containsKey(playerId) ? gameOf(teams[playerId]!) : null;

  /// Advances every side by [dt] with its players' controls (players who
  /// aren't in [inputs] are away), and decides the winner once a side
  /// finishes or time runs out.
  List<({PuzzleSide side, PuzzleEvent event})> update(
    double dt,
    Map<String, GamepadState> inputs, {
    Map<String, int> numbers = const {},
  }) {
    final events = <({PuzzleSide side, PuzzleEvent event})>[];
    for (final s in sides) {
      final own = {
        for (final MapEntry(:key, :value) in inputs.entries)
          if (teams.containsKey(key) && (!format.split || teams[key] == s.side)) key: value,
      };
      for (final e in s.game.update(dt, own, numbers: numbers)) {
        events.add((side: s.side, event: e));
      }
    }
    // The cat is stepped on the round's own clock, after the sides' ticks: it
    // stands still whenever the round does, and once the round is over
    // [_decide] sends it away.
    if (_result == null) events.addAll(_cat.update(dt));
    // A snap by the side holding the present bats it on; the present's clock runs on the round's own.
    for (final e in events) {
      if (e.event.kind == PuzzleEventKind.snap) _present.onSnap(e.side);
    }
    if (_result == null) _present.update(dt, enabled: PresentRules.enabled(_settings), oneBoard: !format.split);
    _golden.stepBoards(
      dt,
      enabled: _result == null && PresentRules.enabled(_settings) && format.split,
      boards: [for (final s in sides) s.game],
    );
    if (_result == null) _decide();
    return events;
  }

  void _decide() {
    final games = [for (final s in sides) s.game];
    if (games.every((g) => g.phase == PuzzlePhase.playing)) return;
    PuzzleSide? winner;
    if (format.split) {
      final finished = [
        for (final s in sides)
          if (s.game.phase == PuzzlePhase.finished) s.side,
      ];
      if (finished.isNotEmpty) {
        // The first to finish wins; both in the same frame is a draw.
        if (finished.length == 1) winner = finished.single;
        for (final g in games) {
          g.stop();
        }
      } else {
        // Time's up (both clocks run together): more pieces placed wins.
        for (final g in games) {
          g.stop();
        }
        final left = gameOf(PuzzleSide.left).placed;
        final right = gameOf(PuzzleSide.right).placed;
        if (left != right) winner = left > right ? PuzzleSide.left : PuzzleSide.right;
      }
    }
    _result = MatchResult(
      format: format,
      sides: {for (final s in sides) s.side: s.game.result!},
      winner: winner,
      round: _roundResult(winner),
    );
    // The round is over: the cat goes, and comes no more (PRD v2 G3).
    _cat.endRound();
    _present.end();
  }

  /// The round as the night reads it (M14 a1, N1): each player's side's points
  /// credited to them, their counters for the awards, and their line: a race's
  /// win, loss or draw with the pieces they placed, or `done` with the time on
  /// one board. A board played alone has no winners; a co-op board (format team) has all its players winning when
  /// it is solved, and none at time-up.
  RoundResult _roundResult(PuzzleSide? winner) {
    final coOpWon = format == MatchFormat.team && sides.every((s) => s.game.result?.finished == true);
    RoundLine lineFor(MatchSide s) {
      final result = s.game.result!;
      if (!format.split) return RoundLine(outcome: RoundOutcome.done, timeS: result.timeS ?? s.game.elapsedS);
      final outcome = winner == null
          ? RoundOutcome.draw
          : winner == s.side
          ? RoundOutcome.win
          : RoundOutcome.loss;
      return RoundLine(outcome: outcome, count: result.placed, countOf: RoundCount.pieces);
    }

    final players = [
      for (final s in sides)
        for (final MapEntry(:key, :value) in teams.entries)
          if (value == s.side) (id: key, side: s),
    ];
    // A player who left mid-round keeps their line and their points, and has
    // no counters left to count (the game has forgotten them).
    Map<String, int> statsOf(PuzzleGame game, String id) {
      final player = game.player(id);
      return {
        'snaps': player?.snaps ?? 0,
        'wrongDrops': player?.wrongDrops ?? 0,
        'carries': player?.carries ?? 0,
        'catsShooed': player?.catsShooed ?? 0,
        'tryAgains': player?.tryAgains ?? 0,
        // The shape the side built last, for the night's winner structure; absent while the side placed nothing.
        'shape': ?game.lastBuiltShape,
      };
    }

    return RoundResult(
      game: 'puzzle',
      winners: {
        for (final p in players)
          if (format == MatchFormat.team ? coOpWon : winner != null && p.side.side == winner) p.id,
      },
      draw: format.split && winner == null,
      isTeam: format != MatchFormat.solo,
      points: {for (final p in players) p.id: p.side.game.points},
      stats: {for (final p in players) p.id: statsOf(p.side.game, p.id)},
      lines: {for (final p in players) p.id: lineFor(p.side)},
    );
  }

  /// Everything the view needs (S8). The seed travels whenever the sides came
  /// from a layout, so a viewer can rebuild it: a race, and a one-board phones
  /// match, whose side is the layout's left world.
  MatchSnapshot snapshot() => MatchSnapshot(
    boards: [for (final s in sides) s.game.snapshot()],
    seed: format.split || target == LayoutTarget.phones ? seed : null,
    cat: _cat.view,
    present: present,
    golden: golden,
  );
}
