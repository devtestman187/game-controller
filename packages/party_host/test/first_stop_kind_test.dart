import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/night/variant.dart';
import 'package:party_host/src/ui/variant_round.dart';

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
}
