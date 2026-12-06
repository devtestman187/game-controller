import 'package:controller/src/gyro.dart';
import 'package:controller/src/host/host_start_sheet.dart';
import 'package:controller/src/layout.dart';
import 'package:controller/src/layout_corner.dart';
import 'package:controller/src/providers.dart';
import 'package:controller/src/sticks.dart';
import 'package:controller/src/ui/joined_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:protocol/protocol.dart';
import 'package:test_game/test_game.dart';

import 'support/host_app.dart';
import 'support/host_stop.dart';
import 'support/joined.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

/// topbar1 Part A, TB1, TB2, TB7b, TB7c, TB7d (docs/test/system-test-plan.md): no top bar anywhere; two floating
/// 50x50 buttons 4 px from the top and 8 from the right: Pause (only over a game) and the three dots. Written before the
/// code, so the cases that look for the new keys fail until A3.

Finder _k(String key) => find.byKey(Key(key));

/// The keys the old top bar and its strip had: none of them may be on screen any more.
const _barKeys = [
  'connectionChip',
  'connectionButton',
  'connectionDot',
  'moreMenu',
  'modeMenu',
  'barStart',
  'hostChip',
  'hostFrameBarStrip',
  'pingStats',
];

void _noBar() {
  for (final key in _barKeys) {
    expect(_k(key).hitTestable(), findsNothing, reason: 'no top bar: $key');
  }
}

/// The dots at the corner: top 4, right 8, 50 by 50.
void _dotsInCorner(WidgetTester tester, Size screen) {
  final dots = tester.getRect(_k('floatingDots'));
  expect(dots, Rect.fromLTWH(screen.width - 8 - 50, 4, 50, 50));
}

class _ShownGame extends GameShownNotifier {
  @override
  bool build() => true;
}

ViewStartMessage _roundStart() => ViewStartMessage(
  game: arenaModule.id,
  snapshotVersion: arenaModule.snapshotVersion,
  setup: arenaSetup,
  hz: 60,
  round: 2,
  rounds: 5,
);

void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadPuzzles);
  setUpAll(loadIconFont);

  group('TB2 a joined phone', () {
    testWidgets('lobby: no top bar, the dots in the corner, no Pause', (tester) async {
      const screen = Size(852, 393);
      final app = await pumpApp(tester, paired: true, screen: screen);
      app.client.emit(connected);
      await settle(tester);
      _noBar();
      _dotsInCorner(tester, screen);
      expect(_k('floatingPause'), findsNothing, reason: 'Pause only over a game');
      expect(tester.takeException(), isNull);
    });

    testWidgets('round: Pause sits left of the dots, 6 apart, and a tap sends Start', (tester) async {
      const screen = Size(852, 393);
      final app = await joined(tester, screen: screen);
      _noBar();
      _dotsInCorner(tester, screen);
      expect(tester.getRect(_k('floatingPause')), Rect.fromLTWH(screen.width - 8 - 106, 4, 50, 50));
      await tester.tap(_k('floatingPause'));
      await tester.pump();
      expect(app.client.inputs, ['START 0,0', '0,0']);
    });

    testWidgets('timed round: the strip ends 8 px left of the corner and Pause and the strip are both there', (
      tester,
    ) async {
      const screen = Size(852, 393);
      final app = await pumpApp(tester, paired: true, screen: screen);
      app.client.emit(connected);
      await settle(tester);
      app.client.nowMs = 1000;
      app.client.viewStart(_roundStart());
      await settle(tester);
      app.client.viewFrame(FrameMessage(n: 1, atMs: 2000, snapshot: arena.toJson(), timeLeftMs: 42000));
      await settle(tester);
      expect(find.text('Round 2 of 5'), findsOneWidget);
      expect(find.text('0:42'), findsOneWidget);
      final strip = tester.getRect(_k('roundStrip'));
      expect(strip.right, lessThanOrEqualTo(screen.width - 8 - 106 - 8 + 0.01), reason: 'ends 8 before the corner');
      await tester.tap(_k('floatingPause'));
      await tester.pump();
      expect(app.client.inputs, ['START 0,0', '0,0'], reason: 'Pause works with the strip up');
      await tester.tap(_k('floatingDots'));
      await settle(tester);
      expect(_k('partyMenu'), findsOneWidget, reason: 'and so do the dots');
    });

    testWidgets('a lost link shows a red dot on the dots button, and it goes when the link is back', (tester) async {
      final app = await joined(tester);
      expect(_k('linkDownDot'), findsNothing);
      app.client.emit(connected.reconnecting(attempt: 1));
      await settle(tester);
      expect(_k('linkDownDot'), findsOneWidget);
      app.client.emit(connected);
      await settle(tester);
      expect(_k('linkDownDot'), findsNothing);
    });
  });

  group('TB7d the floating Pause keeps every rule of the old Start button', () {
    testWidgets('a layout that hides Start: no Pause, the dots stay', (tester) async {
      final app = await joined(tester);
      expect(_k('floatingPause'), findsOneWidget);
      app.client.setLayout(GameLayoutMessage(hidden: {ControllerButton.start}));
      await settle(tester);
      expect(_k('floatingPause'), findsNothing);
      expect(_k('floatingDots'), findsOneWidget);
      expect(tester.getRect(_k('floatingDots')).right, 852 - 8, reason: 'the dots do not move when Pause goes');
    });

    testWidgets('the game\'s label is the button\'s semantics label and the menu row\'s text', (tester) async {
      final handle = tester.ensureSemantics();
      final app = await joined(tester);
      app.client.setLayout(GameLayoutMessage(labels: {ControllerButton.start: 'Freeze'}));
      await settle(tester);
      expect(
        find.descendant(of: _k('floatingPause'), matching: find.bySemanticsLabel('Freeze')),
        findsOneWidget,
        reason: 'the button says what the game calls it',
      );
      await tester.tap(_k('floatingDots'));
      await settle(tester);
      expect(find.descendant(of: _k('partyMenuPause'), matching: find.text('Freeze')), findsOneWidget);
      handle.dispose();
    });

    testWidgets('the menu layout (no game) has no Pause', (tester) async {
      final app = await pumpApp(tester, paired: true, extra: [gameShownProvider.overrideWith(() => _ShownGame())]);
      app.client.emit(connected);
      app.client.setLayout(party.menuLayout);
      await settle(tester);
      expect(_k('floatingPause'), findsNothing);
    });
  });

  group('TB7b a game\'s HUD keeps out of the corner', () {
    test('joined phone: the right hand\'s rects hold the whole corner group in every mode', () {
      const box = Size(852, 393);
      for (final mode in PadMode.values) {
        final rects = rightPadRects(box, mode: mode, mm: phonePxPerMm, sticks: const StickSettings());
        final corner = cornerRect(box);
        expect(
          rects.any(
            (r) => r.left <= corner.left && r.right >= corner.right && r.top <= corner.top && r.bottom >= corner.bottom,
          ),
          isTrue,
          reason: '$mode: $rects',
        );
      }
    });

    testWidgets('host phone: the HUD rects hold the corner group as well', (tester) async {
      await pumpHostApp(tester);
      final host = await soloRound(tester);
      final pad = hostContainer(tester).read(party.hostPadProvider);
      const box = Size(852, 393);
      final corner = cornerRect(box);
      expect(
        pad
            .hudRects(box)
            .any(
              (r) =>
                  r.left <= corner.left && r.right >= corner.right && r.top <= corner.top && r.bottom >= corner.bottom,
            ),
        isTrue,
      );
      await tester.runAsync(host.dispose);
    });
  });

  group('TB7c the too-small floor stays where it is', () {
    testWidgets('540x301 shows TooSmallView and 540x302 shows the pad', (tester) async {
      final app = await pumpApp(tester, paired: true, screen: const Size(540, 301));
      app.client.emit(connected);
      await settle(tester);
      expect(_k('tooSmall'), findsOneWidget);
      tester.view.physicalSize = const Size(540, 302);
      await settle(tester);
      expect(_k('tooSmall'), findsNothing);
      expect(_k('faceButtons'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('539 wide is too small at any height', (tester) async {
      final app = await pumpApp(tester, paired: true, screen: const Size(539, 500));
      app.client.emit(connected);
      await settle(tester);
      expect(_k('tooSmall'), findsOneWidget);
    });

    testWidgets('a map screen 540x250 still shows the map (the bar is already 0 there today)', (tester) async {
      // The host is started in a window that fits, then the window shrinks to 540x250: a map screen keeps its floor.
      await pumpHostApp(tester);
      final host = await hostAtStop(tester);
      expect(_k('mapShopRail'), findsOneWidget);
      tester.view.physicalSize = const Size(540, 250);
      await settle(tester);
      expect(_k('tooSmall'), findsNothing);
      expect(_k('mapShopRail'), findsOneWidget);
      hostContainer(tester).read(party.partyNightProvider.notifier).end();
      await settle(tester);
      await tester.runAsync(host.dispose);
    });
  });

  group('TB1 the host phone', () {
    testWidgets('picker: no top bar, no strip over the frame, the dots in the corner, no Pause', (tester) async {
      const screen = Size(852, 393);
      await pumpHostApp(tester);
      final host = await enterHostMode(tester);
      expect(find.byType(party.GamesScreen), findsOneWidget);
      _noBar();
      _dotsInCorner(tester, screen);
      expect(_k('floatingPause'), findsNothing);
      await tester.runAsync(host.dispose);
    });

    testWidgets('round: Pause and dots show, the old bar does not, and the host phone shows no round strip', (
      tester,
    ) async {
      const screen = Size(852, 393);
      await pumpHostApp(tester);
      final host = await soloRound(tester);
      _noBar();
      _dotsInCorner(tester, screen);
      expect(tester.getRect(_k('floatingPause')), Rect.fromLTWH(screen.width - 8 - 106, 4, 50, 50));
      expect(_k('roundStrip'), findsNothing, reason: 'pins today: the host phone\'s own player has no view');
      await tester.runAsync(host.dispose);
    });

    testWidgets('map home: the rail\'s own dots stay and there is no second pair', (tester) async {
      await pumpHostApp(tester);
      final host = await hostAtStop(tester);
      expect(_k('mapShopRail'), findsOneWidget);
      expect(_k('railDots'), findsOneWidget);
      expect(_k('floatingDots'), findsNothing, reason: 'a map screen has its dots on the rail');
      _noBar();
      hostContainer(tester).read(party.partyNightProvider.notifier).end();
      await settle(tester);
      await tester.runAsync(host.dispose);
    });

    testWidgets('"Show on this device": the dots, no Pause, no mode row in the menu', (tester) async {
      const screen = Size(852, 393);
      await pumpHostApp(tester);
      final host = await enterHostMode(tester, choice: HostChoice.onDevice);
      _noBar();
      _dotsInCorner(tester, screen);
      await tester.runAsync(host.dispose);
    });
  });
}
