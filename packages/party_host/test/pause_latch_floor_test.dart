import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/testing.dart';

import 'support/host_harness.dart';

/// The press latch's floor, as [Pausable] raises it: where a menu closing, the
/// "Get ready" beat ending and a phone coming back each end a pause. A tap made
/// before the floor is no press in the round's first frame (GameHost.setLatchFloor).
void main() {
  const initialFloor = -(1 << 40);

  /// Opens the pause menu with P1's Start, once the round is past its Start grace.
  Future<void> openMenu(WidgetTester tester, FakeHostService fake) async {
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await press(tester, fake, 'p1', GamepadButton.start);
    await navigated(tester);
    expect(find.byKey(const Key('pauseMenu')), findsOneWidget);
  }

  testWidgets(
    'a tap made after the menu closed, while a phone is still away, is a press when it comes back (beat off)',
    (tester) async {
      final fake = await openRace(tester);
      final host = fake.gameHost;
      host.clockMs = 100000;
      await openMenu(tester, fake);

      host.clockMs = 200000;
      await holdSlot(tester, fake, 'p2');
      expect(find.byKey(const Key('pauseMenu')), findsOneWidget, reason: 'the menu is still open');

      // P1 closes the menu with Start; the away phone still holds the round.
      host.clockMs = 300000;
      await press(tester, fake, 'p1', GamepadButton.start);
      await navigated(tester);
      expect(find.byKey(const Key('pauseMenu')), findsNothing);
      expect(find.byKey(const Key('awayCard')), findsOneWidget, reason: 'the round still waits for the phone');

      // A tap is made now, at 400000; the phone comes back at 500000.
      host.clockMs = 400000;
      host.clockMs = 500000;
      host.setAway('p2', isAway: false);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('awayCard')), findsNothing);
      expect(
        host.latchFloorMs,
        greaterThan(400000),
        reason: 'the tap at 400000 is before the resume: no press in the first frame',
      );
    },
  );

  testWidgets('a menu closed while the night is paused leaves the floor for the real resume', (tester) async {
    final controller = NightFlowController(rounds: 3)..begin();
    controller.startNow();
    controller.startNow();
    addTearDown(controller.dispose);
    final fake = await openRace(tester, overrides: [nightFlowControllerProvider.overrideWithValue(controller)]);
    final host = fake.gameHost;
    host.clockMs = 100000;
    await openMenu(tester, fake);

    expect(controller.pause(), isTrue);
    host.clockMs = 200000;
    await press(tester, fake, 'p1', GamepadButton.start);
    await navigated(tester);
    expect(find.byKey(const Key('pauseMenu')), findsNothing);
    expect(controller.isPaused, isTrue, reason: 'the night still holds the round');
    expect(host.latchFloorMs, lessThan(100000), reason: 'the night resume, not the menu close, sets the floor');
  });

  testWidgets('the night resume after a menu closed during the pause raises the floor to the resume time', (
    tester,
  ) async {
    final controller = NightFlowController(rounds: 3)..begin();
    controller.startNow();
    controller.startNow();
    addTearDown(controller.dispose);
    final fake = await openRace(tester, overrides: [nightFlowControllerProvider.overrideWithValue(controller)]);
    final host = fake.gameHost;
    host.clockMs = 100000;
    await openMenu(tester, fake);

    expect(controller.pause(), isTrue);
    host.clockMs = 200000;
    await press(tester, fake, 'p1', GamepadButton.start);
    await navigated(tester);
    expect(find.byKey(const Key('pauseMenu')), findsNothing);
    expect(controller.isPaused, isTrue, reason: 'the night still holds the round');

    host.clockMs = 300000;
    controller.resume();
    expect(controller.isPaused, isFalse);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(host.latchFloorMs, greaterThanOrEqualTo(300000), reason: 'the night resume is the real resume');
  });

  testWidgets('the menu closing with nothing else holding the round raises the floor at once', (tester) async {
    final fake = await openRace(tester);
    final host = fake.gameHost;
    host.clockMs = 100000;
    await openMenu(tester, fake);
    expect(host.latchFloorMs, lessThan(100000), reason: 'nothing raised it while the menu was open');

    host.clockMs = 200000;
    Navigator.of(tester.element(find.byKey(const Key('pauseMenu')))).pop();
    // Only the menu's own close has run: no frame has built, so the game has not resumed yet.
    await tester.idle();
    expect(host.latchFloorMs, 200000, reason: 'a tap made from the close on is the round\'s');
  });

  testWidgets('the beat ending raises the floor at that moment, and not before', (tester) async {
    final fake = await pumpHost(
      tester,
      screen: Pausable(enabled: true, builder: (context, paused) => Text('paused: $paused')),
      overrides: [readyCountdownProvider.overrideWithValue(const Duration(milliseconds: 1500))],
      stillSky: false,
    );
    fake.gameHost.clockMs = 5000;
    expect(find.text('paused: true'), findsOneWidget, reason: 'the beat is still holding the round');
    expect(
      fake.gameHost.latchFloorMs,
      initialFloor,
      reason: 'a tap during the beat is no press: the floor waits for its end',
    );

    for (var i = 0; i < 150 && find.text('paused: true').evaluate().isNotEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.text('paused: false'), findsOneWidget);
    expect(fake.gameHost.latchFloorMs, 5000, reason: 'the floor is the beat\'s end on the host clock');
  });
}
