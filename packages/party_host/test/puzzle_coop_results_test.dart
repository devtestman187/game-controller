import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:puzzle_game/puzzle_game.dart';

import 'support/host_harness.dart';

/// Home → a co-op board (format team: P1 and P2 on the left, one board), pushed
/// the way the results tests push a solo round, then pumped to the first frame.
Future<PuzzleMatch> openCoOpRound(WidgetTester tester) async {
  final match = PuzzleMatch(
    housePuzzle(),
    teams: const {'p1': PuzzleSide.left, 'p2': PuzzleSide.left},
    random: Random(1),
  );
  await pumpHost(tester, screen: const StubHome());
  tester
      .state<NavigatorState>(find.byType(Navigator))
      .push(
        MaterialPageRoute<void>(
          builder: (_) => PuzzleScreen(
            choice: const PuzzleChoice(level: Level.easy),
            teams: const {'p1': PuzzleSide.left, 'p2': PuzzleSide.left},
            match: match,
          ),
        ),
      );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  return match;
}

/// Lets the co-op board's clock run out, a second of the test's own clock at a
/// time, so the round ends on time-up and not on a finished picture.
Future<void> runOutOfTime(WidgetTester tester, PuzzleMatch match) async {
  while (match.gameOf(PuzzleSide.left).timeLeftS > 0) {
    await tester.pump(const Duration(seconds: 1));
  }
}

void main() {
  testWidgets('a co-op board with every piece in place says Board solved! on the results, not a draw', (tester) async {
    final match = await openCoOpRound(tester);
    lockEveryPiece(tester);
    await endRound(tester);

    expect(match.result!.format, MatchFormat.team);
    expect(find.text(HostText.boardSolved), findsOneWidget);
    expect(find.text('Draw!'), findsNothing);
    expect(find.text('Done!'), findsNothing);
  });

  testWidgets('a co-op board that runs out of time says Time\'s up! on the results, with no crown', (tester) async {
    final match = await openCoOpRound(tester);
    await runOutOfTime(tester, match);
    await endRound(tester);

    expect(match.result!.format, MatchFormat.team);
    expect(find.text(HostText.timeUp), findsOneWidget);
    expect(find.text(HostText.boardSolved), findsNothing);
    expect(find.text('Draw!'), findsNothing);
    expect(find.byType(NightCrown), findsNothing);
    expect(find.byWidgetPredicate((w) => '${w.key}'.contains('arenaCrown')), findsNothing);
  });

  testWidgets('a solo round with every piece in place still says Done! on the results', (tester) async {
    final match = PuzzleMatch(housePuzzle(), teams: const {'p1': PuzzleSide.left}, random: Random(1));
    await pumpHost(tester, screen: const StubHome());
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(
          MaterialPageRoute<void>(
            builder: (_) => PuzzleScreen(
              choice: const PuzzleChoice(level: Level.easy),
              teams: const {'p1': PuzzleSide.left},
              match: match,
            ),
          ),
        );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    lockEveryPiece(tester);
    await endRound(tester);

    expect(find.text('Done!'), findsOneWidget);
    expect(find.text(HostText.boardSolved), findsNothing);
  });
}
