import 'package:connection/connection.dart';
import 'package:controller/src/layout.dart';
import 'package:controller/src/layout_corner.dart';
import 'package:controller/src/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:protocol/protocol.dart';
import 'package:test_game/test_game.dart';

import 'support/host_app.dart';
import 'support/joined.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

/// topbar1 Part B, TB8 (New code), TB9, TB10 and TB11 (docs/test/system-test-plan.md): the link banner. A joined phone
/// that loses its link shows an amber banner with the attempt count and "Retry now" in the round strip's slot, Pause
/// greyed and a red dot on the dots; "Retry now" calls the client's `retryNow()` and never `connect()`, which would reset
/// the count. A host phone whose link drops shows "TV link lost" with no button and keeps Pause. Written before the code.

Finder _k(String key) => find.byKey(Key(key));

const _lostText = 'Connection lost. Trying again (3)';

/// The clearance the banner keeps from a face button's touch area, and from the corner.
const _cornerGap = 8.0;

/// The client state of a host phone's own player, which a test can hold at a state of its own: the real link is a
/// loopback that does not drop on its own.
class _HeldLink extends ClientStateNotifier {
  static _HeldLink? last;
  ClientSnapshot? _held;

  @override
  ClientSnapshot build() {
    last = this;
    final client = ref.watch(clientProvider);
    final sub = client.changes.listen((s) {
      if (_held == null) state = s;
    });
    ref.onDispose(sub.cancel);
    return client.snapshot;
  }

  /// Holds the state at [s], or lets the real client's go on when null.
  void hold(ClientSnapshot? s) {
    _held = s;
    state = s ?? ref.read(clientProvider).snapshot;
  }
}

ViewStartMessage _roundStart() => ViewStartMessage(
  game: arenaModule.id,
  snapshotVersion: arenaModule.snapshotVersion,
  setup: arenaSetup,
  hz: 60,
  round: 2,
  rounds: 5,
);

/// A joined phone in a timed round (Round 2 of 5, 0:42 left), the strip showing.
Future<TestApp> _timedRound(WidgetTester tester, {Size screen = const Size(852, 393), bool tablet = false}) async {
  final app = await pumpApp(tester, paired: true, screen: screen, tablet: tablet);
  app.client.emit(connected);
  await settle(tester);
  app.client.nowMs = 1000;
  app.client.viewStart(_roundStart());
  await settle(tester);
  app.client.viewFrame(FrameMessage(n: 1, atMs: 2000, snapshot: arena.toJson(), timeLeftMs: 42000));
  await settle(tester);
  expect(_k('roundStrip'), findsOneWidget, reason: 'the strip shows while the link is up');
  return app;
}

/// The four circles A, B, X and Y take touches in, as D-pad and gyro mode lay them out.
List<ControlShape> _faceTouch(Rect square) => [
  for (final entry in FaceGeometry.classic.centers.entries)
    ControlShape.circle(
      Rect.fromCircle(
        center: square.topLeft + entry.value * square.width,
        radius: FaceGeometry.classic.touch * square.width,
      ),
    ),
];

/// The smallest gap between [banner] and the face buttons' touch areas on [box].
double _faceGap(Rect banner, Size box, double mm) {
  final layout = padLayoutClear(box, mm: mm);
  final shape = ControlShape.rect(banner);
  return _faceTouch(layout.faceButtons).map(shape.distanceTo).reduce((a, b) => a < b ? a : b);
}

void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadPuzzles);
  setUpAll(loadIconFont);

  group('TB9 a joined phone loses the link in a timed round', () {
    testWidgets('the banner shows the count and Retry now in the strip\'s slot, Pause is greyed, the dot is red', (
      tester,
    ) async {
      const screen = Size(852, 393);
      final app = await _timedRound(tester);
      expect(_k('linkBanner'), findsNothing, reason: 'no banner while the link is up');
      app.client.emit(connected.reconnecting(attempt: 3));
      await settle(tester);

      expect(_k('linkBanner'), findsOneWidget);
      expect(find.text(_lostText), findsOneWidget);
      expect(find.descendant(of: _k('linkBanner'), matching: find.text('Retry now')), findsOneWidget);
      expect(_k('linkRetryNow'), findsOneWidget);
      expect(_k('roundStrip'), findsNothing, reason: 'the banner takes the strip\'s slot');
      expect(_k('linkDownDot'), findsOneWidget);

      final banner = tester.getRect(_k('linkBanner'));
      expect(banner.left, 12, reason: 'the strip\'s left edge');
      expect(banner.top, 4, reason: 'the corner\'s top');
      expect(banner.height, 48);
      expect(
        banner.right,
        lessThanOrEqualTo(cornerRect(screen).left - _cornerGap + 0.01),
        reason: '8 before the corner',
      );
      expect(_faceGap(banner, screen, phonePxPerMm), greaterThan(0), reason: 'clear of the face buttons\' touch areas');
      expect(tester.getRect(_k('linkRetryNow')).height, greaterThanOrEqualTo(48));

      // Pause is there, greyed, and a tap on it sends nothing.
      expect(_k('floatingPause'), findsOneWidget);
      final grey = tester.widget<Opacity>(find.ancestor(of: _k('floatingPause'), matching: find.byType(Opacity)).first);
      expect(grey.opacity, lessThan(0.6), reason: 'greyed');
      final sent = app.client.inputs.length;
      await tester.tap(_k('floatingPause'), warnIfMissed: false);
      await tester.pump();
      expect(app.client.inputs.length, sent, reason: 'a greyed Pause presses nothing');
      expect(tester.takeException(), isNull);
    });

    testWidgets('Retry now calls retryNow() and not connect(), and the count does not restart', (tester) async {
      final app = await _timedRound(tester);
      app.client.emit(connected.reconnecting(attempt: 3));
      await settle(tester);
      final before = List.of(app.client.calls);
      await tester.tap(_k('linkRetryNow'));
      await settle(tester);
      expect(app.client.calls.skip(before.length), [
        'retryNow',
      ], reason: 'connect() would tear the link down and reset N');
      expect(find.text(_lostText), findsOneWidget, reason: 'still attempt 3');
      app.client.emit(connected.reconnecting(attempt: 4));
      await settle(tester);
      expect(find.text('Connection lost. Trying again (4)'), findsOneWidget, reason: 'the count follows the client');
    });

    testWidgets('on reconnect the banner goes and the round strip and Pause come back', (tester) async {
      final app = await _timedRound(tester);
      app.client.emit(connected.reconnecting(attempt: 3));
      await settle(tester);
      expect(_k('roundStrip'), findsNothing);
      app.client.emit(connected);
      await settle(tester);
      expect(_k('linkBanner'), findsNothing);
      expect(_k('linkDownDot'), findsNothing);
      // The round's numbers are dropped with the link and the host sends them again once the phone is back.
      app.client.nowMs = 3000;
      app.client.viewStart(_roundStart());
      await settle(tester);
      app.client.viewFrame(FrameMessage(n: 2, atMs: 4000, snapshot: arena.toJson(), timeLeftMs: 40000));
      await settle(tester);
      expect(_k('roundStrip'), findsOneWidget, reason: 'the strip is back');
      expect(find.text('Round 2 of 5'), findsOneWidget);
      await tester.tap(_k('floatingPause'));
      await tester.pump();
      expect(app.client.inputs.last, '0,0');
      expect(app.client.inputs, contains('START 0,0'), reason: 'Pause works again');
    });

    testWidgets('the menu stays reachable behind the banner', (tester) async {
      final app = await _timedRound(tester);
      app.client.emit(connected.reconnecting(attempt: 1));
      await settle(tester);
      await tester.tap(_k('floatingDots'));
      await settle(tester);
      expect(_k('partyMenu'), findsOneWidget);
    });
  });

  group('TB10 the host phone\'s link to its TV drops', () {
    testWidgets('"Thumb Party TV link lost" with no button, Pause still works, and it clears when the link is back', (
      tester,
    ) async {
      await pumpHostApp(tester, extra: [clientStateProvider.overrideWith(_HeldLink.new)]);
      final host = await soloRound(tester);
      expect(_k('linkBanner'), findsNothing);
      final link = _HeldLink.last!;
      link.hold(connected.reconnecting(attempt: 2));
      await settle(tester);

      expect(_k('linkBanner'), findsOneWidget);
      expect(find.textContaining('Thumb Party TV link lost'), findsOneWidget);
      expect(_k('linkRetryNow'), findsNothing, reason: 'a host phone\'s banner has no button');
      expect(find.text('Retry now'), findsNothing);
      expect(_k('linkDownDot'), findsOneWidget);
      final pause = tester.widget<Opacity>(
        find.ancestor(of: _k('floatingPause'), matching: find.byType(Opacity)).first,
      );
      final dots = tester.widget<Opacity>(find.ancestor(of: _k('floatingDots'), matching: find.byType(Opacity)).first);
      expect(pause.opacity, dots.opacity, reason: 'the host still runs the game: Pause is not greyed');

      await pressStart(tester);
      await untilShown(tester, _k('pauseMenu'), 'The pause menu');

      link.hold(null);
      await settle(tester);
      expect(_k('linkBanner'), findsNothing);
      expect(_k('linkDownDot'), findsNothing);

      // Resume, as the pause tests do, so the round is up when the test ends.
      await tester.tap(_k('pauseResume'));
      await until(tester, () => hostPhase(tester) == party.RoundPhase.playing, () => 'The phase did not go on');
      await settle(tester);
      await tester.runAsync(host.dispose);
    });
  });

  group('TB11 a tablet round', () {
    testWidgets('same corner, same menu, and the banner ends before the corner', (tester) async {
      const screen = Size(1180, 820);
      final app = await _timedRound(tester, screen: screen, tablet: true);
      expect(tester.getRect(_k('floatingDots')), Rect.fromLTWH(screen.width - 8 - 50, 4, 50, 50));
      expect(tester.getRect(_k('floatingPause')), Rect.fromLTWH(screen.width - 8 - 106, 4, 50, 50));
      app.client.emit(connected.reconnecting(attempt: 3));
      await settle(tester);
      expect(_k('linkBanner'), findsOneWidget);
      final banner = tester.getRect(_k('linkBanner'));
      expect(banner.top, 4);
      expect(banner.right, lessThanOrEqualTo(cornerRect(screen).left - _cornerGap + 0.01));
      expect(_faceGap(banner, screen, iPadPxPerMm), greaterThan(0));
      expect(
        tester.getRect(_k('floatingDots')),
        Rect.fromLTWH(screen.width - 8 - 50, 4, 50, 50),
        reason: 'it did not move',
      );
      await tester.tap(_k('floatingDots'));
      await settle(tester);
      expect(_k('partyMenu'), findsOneWidget);
      expect(_k('partyMenuTv'), findsOneWidget, reason: 'the same menu: the connection row');
      expect(_k('partyMenuMode'), findsOneWidget, reason: 'and the controller mode');
    });
  });

  group('TB8 New code from the menu', () {
    testWidgets('the start card\'s code pill shows the new code', (tester) async {
      await pumpHostApp(tester);
      final host = await enterHostMode(tester);
      await tester.tap(_k('pickPartyNight'));
      await settle(tester);
      final pill = _k('nightStartCode');
      expect(pill, findsOneWidget);
      final first = host.service.state.host.pairingCode;
      expect(find.descendant(of: pill, matching: find.text(first)), findsOneWidget);

      await tester.tap(_k('floatingDots'));
      await settle(tester);
      await tester.tap(_k('partyMenuNewCode'));
      await until(tester, () => host.service.state.host.pairingCode != first, () => 'The host made no new code');
      await settle(tester);
      final next = host.service.state.host.pairingCode;
      expect(next, isNot(first));
      expect(find.descendant(of: pill, matching: find.text(next)), findsOneWidget);
      expect(find.descendant(of: pill, matching: find.text(first)), findsNothing);
      await tester.runAsync(host.dispose);
    });
  });
}
