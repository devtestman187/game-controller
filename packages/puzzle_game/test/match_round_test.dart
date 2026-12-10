import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart';
import 'package:puzzle_game/puzzle_game.dart';

import 'support/match_helpers.dart';

/// `MatchResult.round` (M14 design section 2 N1, a1): the match hands the
/// party night one `RoundResult` — its winners and draw as `MatchResult`
/// decides them today, each player's side's points credited in full, their
/// counters, and their line for the results card.
void main() {
  test('a 1v1 won by the left side: its winners, points, counters and lines', () {
    final m = begin(twoSquares(), const {'p1': PuzzleSide.left, 'p2': PuzzleSide.right});
    place(m, m.gameOf(PuzzleSide.left), 'p1', 0);
    place(m, m.gameOf(PuzzleSide.left), 'p1', 1);
    final round = m.result!.round;
    expect(round.game, 'puzzle');
    expect(round.winners, {'p1'});
    expect(round.draw, isFalse);
    expect(round.points, {'p1': 2 * PuzzlePoints.snap + PuzzlePoints.finish, 'p2': 0});
    // The last piece p1's side placed was a square: four corners. p2's side placed none, so it has no shape.
    expect(round.stats['p1'], {'snaps': 2, 'wrongDrops': 0, 'carries': 0, 'catsShooed': 0, 'tryAgains': 0, 'shape': 4});
    expect(round.stats['p2'], {'snaps': 0, 'wrongDrops': 0, 'carries': 0, 'catsShooed': 0, 'tryAgains': 0});
    expect(round.lines['p1'], const RoundLine(outcome: RoundOutcome.win, count: 2, countOf: RoundCount.pieces));
    expect(round.lines['p2'], const RoundLine(outcome: RoundOutcome.loss, count: 0, countOf: RoundCount.pieces));
  });

  test('the shape stat is the last piece the side placed: a circle is 0, and a teammate shares it', () {
    final puzzle = Puzzle.parse('''
{"id": "sq-ball", "name": "sq-ball", "level": "easy", "pieces": [
  {"id": "square", "shape": {"rect": [10, 10]}, "color": "#FF0000", "at": [20, 20]},
  {"id": "ball", "shape": {"circle": 5}, "color": "#00FF00", "at": [60, 20]}
]}''');
    final m = begin(puzzle, const {
      'p1': PuzzleSide.left,
      'p2': PuzzleSide.left,
      'p3': PuzzleSide.right,
      'p4': PuzzleSide.right,
    });
    place(m, m.gameOf(PuzzleSide.left), 'p1', 0);
    place(m, m.gameOf(PuzzleSide.left), 'p1', 1);
    final round = m.result!.round;
    expect(round.winners, {'p1', 'p2'});
    expect(round.stats['p1']!['shape'], 0, reason: 'the ball went in last');
    expect(round.stats['p2']!['shape'], 0, reason: 'a teammate who placed nothing still built it together');
    expect(round.stats['p3']!.containsKey('shape'), isFalse);
  });

  test('a 1v1 that ran out of time even is a draw: no winners, and both lines say draw', () {
    final m = begin(twoSquares(), const {
      'p1': PuzzleSide.left,
      'p2': PuzzleSide.right,
    }, settings: const PuzzleSettings(timeLimitS: 1));
    drive(m, const {'p1': none, 'p2': none}, frames: 20);
    final round = m.result!.round;
    expect(round.draw, isTrue);
    expect(round.winners, isEmpty);
    expect(round.lines['p1'], const RoundLine(outcome: RoundOutcome.draw, count: 0, countOf: RoundCount.pieces));
    expect(round.lines['p2'], const RoundLine(outcome: RoundOutcome.draw, count: 0, countOf: RoundCount.pieces));
  });

  test('a 2v2 won by the left side credits both of its players in full', () {
    final m = begin(twoSquares(), const {
      'p1': PuzzleSide.left,
      'p2': PuzzleSide.left,
      'p3': PuzzleSide.right,
      'p4': PuzzleSide.right,
    });
    place(m, m.gameOf(PuzzleSide.left), 'p1', 0);
    place(m, m.gameOf(PuzzleSide.left), 'p1', 1);
    final round = m.result!.round;
    expect(round.winners, {'p1', 'p2'});
    expect(round.points, {
      'p1': 2 * PuzzlePoints.snap + PuzzlePoints.finish,
      'p2': 2 * PuzzlePoints.snap + PuzzlePoints.finish,
      'p3': 0,
      'p4': 0,
    });
    expect(round.lines['p2'], const RoundLine(outcome: RoundOutcome.win, count: 2, countOf: RoundCount.pieces));
    expect(round.lines['p4'], const RoundLine(outcome: RoundOutcome.loss, count: 0, countOf: RoundCount.pieces));
  });

  test('one board finished alone: a done line with the time, and nobody to win against', () {
    final m = begin(onePiece(), const {'p1': PuzzleSide.left});
    place(m, m.gameOf(PuzzleSide.left), 'p1', 0);
    final round = m.result!.round;
    expect(round.winners, isEmpty);
    expect(round.draw, isFalse);
    expect(round.points, {'p1': PuzzlePoints.snap + PuzzlePoints.finish});
    expect(round.lines['p1']!.outcome, RoundOutcome.done);
    expect(round.lines['p1']!.timeS, m.gameOf(PuzzleSide.left).finishTimeS);
    expect(round.lines['p1']!.count, isNull, reason: 'a board alone shows its time, not its pieces');
  });

  test('one board that ran out of time: a done line with the time played', () {
    final m = begin(twoSquares(), const {'p1': PuzzleSide.left}, settings: const PuzzleSettings(timeLimitS: 1));
    drive(m, const {'p1': none}, frames: 20);
    final game = m.gameOf(PuzzleSide.left);
    final round = m.result!.round;
    expect(round.lines['p1']!.outcome, RoundOutcome.done);
    expect(round.lines['p1']!.timeS, game.elapsedS);
    expect(round.points, {'p1': 0});
  });

  test('a 1v1 and a 2v2 are team rounds only as far as they split the screen', () {
    final oneVsOne = begin(twoSquares(), const {'p1': PuzzleSide.left, 'p2': PuzzleSide.right});
    place(oneVsOne, oneVsOne.gameOf(PuzzleSide.left), 'p1', 0);
    place(oneVsOne, oneVsOne.gameOf(PuzzleSide.left), 'p1', 1);
    expect(oneVsOne.result!.round.isTeam, isTrue);

    final twoVsTwo = begin(twoSquares(), const {
      'p1': PuzzleSide.left,
      'p2': PuzzleSide.left,
      'p3': PuzzleSide.right,
      'p4': PuzzleSide.right,
    });
    place(twoVsTwo, twoVsTwo.gameOf(PuzzleSide.left), 'p1', 0);
    place(twoVsTwo, twoVsTwo.gameOf(PuzzleSide.left), 'p1', 1);
    expect(twoVsTwo.result!.round.isTeam, isTrue);
  });

  test('a solo match is not a team round', () {
    final solo = begin(twoSquares(), const {'p1': PuzzleSide.left});
    place(solo, solo.gameOf(PuzzleSide.left), 'p1', 0);
    place(solo, solo.gameOf(PuzzleSide.left), 'p1', 1);
    expect(solo.result!.round.isTeam, isFalse);
  });

  test('a co-op round on one board, solved: a team round whose winners are all the players, no draw', () {
    final coOp = begin(twoSquares(), const {'p1': PuzzleSide.left, 'p2': PuzzleSide.left});
    place(coOp, coOp.gameOf(PuzzleSide.left), 'p1', 0);
    place(coOp, coOp.gameOf(PuzzleSide.left), 'p1', 1);
    final round = coOp.result!.round;
    expect(round.isTeam, isTrue);
    expect(round.winners, {'p1', 'p2'});
    expect(round.draw, isFalse);
  });

  test('a co-op round on one board that ran out of time: a team round with no winners, no draw', () {
    final coOp = begin(twoSquares(), const {
      'p1': PuzzleSide.left,
      'p2': PuzzleSide.left,
    }, settings: const PuzzleSettings(timeLimitS: 1));
    drive(coOp, const {'p1': none, 'p2': none}, frames: 20);
    final round = coOp.result!.round;
    expect(round.isTeam, isTrue);
    expect(round.winners, isEmpty);
    expect(round.draw, isFalse);
  });

  test('a result is a value: the night may keep it after the match moves on', () {
    final m = begin(twoSquares(), const {'p1': PuzzleSide.left});
    place(m, m.gameOf(PuzzleSide.left), 'p1', 0);
    place(m, m.gameOf(PuzzleSide.left), 'p1', 1);
    final round = m.result!.round;
    final kept = round.points;
    expect(() {
      kept['p2'] = 1;
    }, throwsUnsupportedError);
    expect(round.points, {'p1': 2 * PuzzlePoints.snap + PuzzlePoints.finish});
  });
}
