import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/providers.dart';
import 'package:party_host/src/ui/rally_game_screen.dart';

import 'support/host_harness.dart';

/// Race bar S3a, the host phone: the results card is stacked over the race's last frame, and the phone HUD under it must
/// not show through or squeeze. It is drawn while the race runs and not once the card is up.
const _bar = ValueKey('phone-race-bar');

void main() {
  testWidgets('a phone host draws the race bar while racing and none under the results card', (tester) async {
    await pumpHost(
      tester,
      screen: const RallyGameScreen(laps: 3, timerScale: 0.02),
      size: const Size(844, 390),
      overrides: [
        ownPlayerIdProvider.overrideWithValue('p1'),
        wholeMatchProvider.overrideWithValue(false),
        hostPadProvider.overrideWithValue((
          pxPerMm: 6.0,
          rects: (Size box) => [
            Rect.fromLTWH(24, 56, 150, box.height - 80),
            Rect.fromLTWH(box.width - 174, 56, 150, box.height - 80),
          ],
          hudRects: (Size box) => [Rect.fromLTWH(box.width - 200, 0, 200, 40)],
        )),
      ],
    );
    await tester.tap(find.byKey(const Key('rallyStart')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byKey(_bar), findsOneWidget, reason: 'racing: the bar is up');
    final racing = tester.getRect(find.byKey(_bar));

    for (var i = 0; i < 200; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byKey(const Key('rallyResults')), findsOneWidget, reason: 'the results card is up');
    final under = find.byKey(_bar, skipOffstage: false);
    expect(
      under,
      findsNothing,
      reason:
          'the bar is still drawn under the results card: ${under.evaluate().isEmpty ? '-' : tester.getRect(under)} '
          'against $racing while racing',
    );
    expect(find.byKey(const ValueKey('phone-minimap'), skipOffstage: false), findsNothing);
  });
}
