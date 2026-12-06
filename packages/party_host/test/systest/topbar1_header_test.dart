import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:puzzle_game/puzzle_game.dart' show Level, PuzzleChoice;

import '../support/host_harness.dart';

/// topbar1 Part A, TB1 on the host's side (docs/test/system-test-plan.md): the phone app draws no top bar over the frame
/// any more, so the frame's header runs under the two floating buttons unless it leaves their corner. The phone app sets
/// `hostCornerInsetProvider` (device px from the right edge: 8 + the dots 50 + 8 clear) and a header's chip ends before
/// it. The TV and the Windows app set nothing and keep their header as it is. Written before the provider exists.
const _phone = Size(852, 393);
const _cornerPx = 66.0;

void main() {
  testWidgets('TB1: with a corner inset the join screen\'s code chip ends before the corner', (tester) async {
    await pumpHost(
      tester,
      screen: const JoinScreen(choice: PuzzleChoice(level: Level.hard)),
      size: _phone,
      framed: true,
      overrides: [hostCornerInsetProvider.overrideWithValue(_cornerPx)],
    );
    final chip = tester.getRect(find.byKey(const Key('joinCode')));
    expect(chip.right, lessThanOrEqualTo(_phone.width - _cornerPx + 0.01), reason: 'clear of the dots: $chip');
    expect(chip.height, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('TB1: with no inset (the TV and the Windows app) the header is as it was', (tester) async {
    await pumpHost(
      tester,
      screen: const JoinScreen(choice: PuzzleChoice(level: Level.hard)),
      size: _phone,
      framed: true,
    );
    final chip = tester.getRect(find.byKey(const Key('joinCode')));
    expect(chip.right, greaterThan(_phone.width - _cornerPx), reason: 'it still ends at the gutter: $chip');
    expect(ProviderScope.containerOf(tester.element(find.byType(JoinScreen))).read(hostCornerInsetProvider), 0);
  });

  testWidgets('TB1: the picker\'s header keeps its title and gets no overflow with the inset', (tester) async {
    await pumpHost(
      tester,
      screen: const GamesScreen(),
      size: _phone,
      framed: true,
      overrides: [hostCornerInsetProvider.overrideWithValue(_cornerPx)],
    );
    expect(find.descendant(of: find.byKey(const Key('hostFrameHeader')), matching: find.text('Play')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
