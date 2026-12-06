import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/countdown_rig.dart';

/// The "Building in" overlay on the map home stage (map-home B10): while the hold counts down, the number and its label stand
/// clear of the seat's shop rail and of every player's line, at 4 and 8 players on the TV. (The overlay takes no taps and the
/// numbers are checked by stop_countdown_overlay_test; this is only where it stands.)

/// The room the overlay's block takes on screen.
Rect _block(WidgetTester tester) => tester.getRect(find.byKey(const Key('stopCountdownBlock')));

void main() {
  for (final players in [4, 8]) {
    testWidgets('the "Building in" block is clear of the rail and of the lines, $players players on the TV', (
      tester,
    ) async {
      final rig = await mountCountdown(tester, device: const Size(1920, 1080), players: players, host: HostSeat.tv);
      await rig.lockEveryone(tester);
      expect(find.byKey(const Key('stopCountdownBlock')), findsOneWidget, reason: 'the hold is counting down');
      final block = _block(tester);

      final rail = tester.getRect(find.byKey(const Key('mapShopRail')));
      expect(block.overlaps(rail), isFalse, reason: 'block $block, rail $rail');
      for (var i = 1; i <= players; i++) {
        final line = tester.getRect(find.byKey(Key('mapHomeLine-p$i')));
        expect(block.overlaps(line), isFalse, reason: 'block $block, line p$i $line');
      }
      expect(tester.takeException(), isNull);
      await rig.unmount(tester);
    });
  }
}
