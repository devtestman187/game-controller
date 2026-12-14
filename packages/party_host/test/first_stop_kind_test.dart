import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/variant.dart';
import 'package:party_host/src/ui/variant_round.dart';
import 'package:puzzle_game/puzzle_game.dart';

import 'support/host_harness.dart';
import 'systest/opening_support.dart';

void main() {
  // The night's director can pick Wind-Up Rally for round 1; its first screen is the waiting card with Start, which is
  // neither a GameScreen nor a PuzzleScreen. The emulator night counts it as the first stop through [firstStopKind].
  testWidgets('Wind-Up Rally\'s waiting card counts as a first stop', (tester) async {
    await pumpHost(tester, screen: openVariantRound(VariantGame.windUpRally));
    expect(firstStopKind(), 'RallyReadyScreen');
  });

  testWidgets('no first stop while only a plain screen shows', (tester) async {
    await pumpHost(tester, screen: openVariantRound(VariantGame.windUpRally));
    await tester.pumpWidget(const SizedBox());
    expect(firstStopKind(), '');
  });

  testWidgets('one GameScreen alone is a GameScreen first stop', (tester) async {
    await pumpHost(tester, screen: const GameScreen());
    expect(firstStopKind(), 'GameScreen');
  });

  testWidgets('one PuzzleScreen alone is a PuzzleScreen first stop', (tester) async {
    // A real puzzle round runs on a timer, so it is pushed after pumpHost: pumpHost's settle would never end with it up.
    await pumpHost(tester, screen: const SizedBox());
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .push(
          MaterialPageRoute<void>(
            builder: (_) => const PuzzleScreen(
              choice: PuzzleChoice(level: Level.easy),
              teams: {'p1': PuzzleSide.left},
            ),
          ),
        );
    await navigated(tester);
    expect(firstStopKind(), 'PuzzleScreen');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('two first-stop kinds at once count as no first stop', (tester) async {
    await pumpHost(
      tester,
      screen: const Stack(
        children: [
          GameScreen(),
          SizedBox(key: Key('rallyStart')),
        ],
      ),
    );
    expect(firstStopKind(), '');
  });
}
