import 'package:controller/src/providers.dart' show identityProvider;
import 'package:controller/src/split_halves.dart';
import 'package:controller/src/ui/controls_layer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol/protocol.dart';
import 'package:rally_game/rally_game.dart';

import 'support/pump_app.dart';

/// Race bar S3a, the joined phone: the results card turns the halves split off ([splitHalvesProvider]), so the pads move
/// and the game's free area changes under the last frame. The phone HUD must not be drawn squeezed then: it is hidden
/// while the card is up, and back at its racing size when the race is on.
const _bar = ValueKey('phone-race-bar');

final _layout = GameLayoutMessage(
  modes: ['halves', 'dpad'],
  defaultMode: 'halves',
  hidden: {ControllerButton.a, ControllerButton.b, ControllerButton.x, ControllerButton.y},
);

/// A race frame with the phone's own car, [me] its controller id.
FrameMessage _frame(int n, String me) {
  final slots = [RallySlot(me, SlotKind.phone), const RallySlot('p2', SlotKind.phone)];
  final view = RallySim(track: RallyTrack.loopA, slots: slots).view;
  return FrameMessage(n: n, atMs: 1000, snapshot: RallyFrame.of(view).toJson());
}

void main() {
  for (final size in const [Size(844, 390), Size(640, 360)]) {
    final label = '${size.width.toInt()}x${size.height.toInt()}';
    testWidgets('a joined phone draws the race bar while racing and none at the results card, $label', (tester) async {
      final app = await pumpApp(tester, paired: true, screen: size, saved: const {'statsConsent': true});
      app.client.emit(connected);
      app.client.setLayout(_layout);
      await settle(tester);
      app.client.nowMs = 1000;
      app.client.viewStart(
        ViewStartMessage(
          game: rallyModule.id,
          snapshotVersion: rallyModule.snapshotVersion,
          setup: const {},
          hz: 60,
          round: 1,
          rounds: 3,
        ),
      );
      await settle(tester);
      final container = ProviderScope.containerOf(tester.element(find.byType(ControlsLayer)));
      app.client.viewFrame(_frame(0, container.read(identityProvider).controllerId));
      await settle(tester);
      expect(container.read(splitHalvesProvider), isTrue, reason: 'racing: the pads are split');
      expect(find.byKey(_bar), findsOneWidget, reason: 'racing: the bar is up');
      final racing = tester.getRect(find.byKey(_bar));

      app.client.viewEnd(
        const ViewEndMessage(
          reason: ViewEndReason.finished,
          result: ViewResult(outcome: ViewOutcome.win, points: 5, round: 1, of: 3, place: 1),
        ),
      );
      await settle(tester);
      expect(find.byKey(const Key('resultCard')), findsOneWidget);
      expect(container.read(splitHalvesProvider), isFalse, reason: 'the results card turns the split off');
      final squeezed = find.byKey(_bar, skipOffstage: false);
      expect(
        squeezed,
        findsNothing,
        reason:
            'the bar is drawn at the results card: ${squeezed.evaluate().isEmpty ? '-' : tester.getRect(squeezed)} '
            'against ${racing.size} while racing',
      );
      expect(find.byKey(const ValueKey('phone-minimap'), skipOffstage: false), findsNothing);
    });
  }
}
