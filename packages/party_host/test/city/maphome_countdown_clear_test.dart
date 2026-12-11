import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/ui/stop_countdown_overlay.dart';

import '../support/countdown_rig.dart';

/// The "Building in" overlay on the map home stage (map-home B10): while the hold counts down, the number and its label stand
/// clear of the seat's shop rail and of every player's line, at 4 to 8 players on the three TV sizes. (The overlay takes no
/// taps and the numbers are checked by stop_countdown_overlay_test; this is only where it stands.)

/// The room the overlay's block takes on screen.
Rect _block(WidgetTester tester) => tester.getRect(find.byKey(const Key('stopCountdownBlock')));

/// The least room, in px, between the block and a player's line.
const _clearPx = 4.0;

/// A TV size and the least digit ink it keeps, in px: 60 % of the ink the block had before the TV cap (207 px at 1280x800,
/// 225 at 1600x900, 269 at 1920x1080).
const _sizes = [(Size(1280, 800), 124.0), (Size(1600, 900), 135.0), (Size(1920, 1080), 161.0)];

void main() {
  for (final (device, minInk) in _sizes) {
    for (final players in [4, 5, 6, 7, 8]) {
      testWidgets('the "Building in" block is clear of the rail and of the lines, $players players on the TV at '
          '${device.width.toInt()}x${device.height.toInt()}', (tester) async {
        final rig = await mountCountdown(tester, device: device, players: players, host: HostSeat.tv);
        await rig.lockEveryone(tester);
        expect(find.byKey(const Key('stopCountdownBlock')), findsOneWidget, reason: 'the hold is counting down');
        final block = _block(tester);

        final rail = tester.getRect(find.byKey(const Key('mapShopRail')));
        expect(block.overlaps(rail), isFalse, reason: 'block $block, rail $rail');
        for (var i = 1; i <= players; i++) {
          final line = tester.getRect(find.byKey(Key('mapHomeLine-p$i')));
          // A block grown by the room it must keep still stands off the line.
          expect(block.inflate(_clearPx).overlaps(line), isFalse, reason: 'block $block, line p$i $line');
        }

        // The label stays over the TV floor (2.5 % of the height) and the digit keeps most of its ink.
        final labelInk = tester.getRect(find.byKey(const Key('stopCountdownLabel'))).height;
        final labelPx = labelInk / (stopCountdownLabelInkBottom - stopCountdownLabelInkTop);
        expect(labelPx, greaterThanOrEqualTo(device.height * 0.025), reason: 'the label, $labelPx px');
        final digitInk = tester.getRect(find.byKey(const Key('stopCountdownNumber'))).height;
        expect(digitInk, greaterThanOrEqualTo(minInk), reason: 'the digit ink, $digitInk px');
        expect(tester.takeException(), isNull);
        await rig.unmount(tester);
      });
    }
  }
}
