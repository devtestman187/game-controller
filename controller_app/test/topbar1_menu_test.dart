import 'package:controller/src/gyro.dart';
import 'package:controller/src/host/host_start_sheet.dart';
import 'package:controller/src/ui/controller_screen.dart' show ControllerScreen;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:protocol/protocol.dart' show GameLayoutMessage;

import 'support/host_app.dart';
import 'support/joined.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

/// topbar1 Part A, TB3 to TB6 (docs/test/system-test-plan.md): the three dots open one shared menu (PartyMenu) on every
/// screen, with the items the plan's table gives that screen, and every item does what the old bar's did. The menu is the
/// card `partyMenu`; its rows are `partyMenu<Name>`. Written before the code.

Finder _k(String key) => find.byKey(Key(key));

/// Every row the menu can have, by key.
const _allRows = [
  'partyMenuCode',
  'partyMenuTv',
  'partyMenuMode',
  'partyMenuPause',
  'partyMenuNewCode',
  'partyMenuSettings',
  'partyMenuDiagnostics',
  'partyMenuEndNight',
  'partyMenuStopHosting',
  'partyMenuLeave',
];

/// The pad's mode now, from the app's own container.
PadMode _mode(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(ControllerScreen).first)).read(gyroProvider).mode;

Future<void> _open(WidgetTester tester) async {
  await tester.tap(_k('floatingDots'));
  await settle(tester);
  expect(_k('partyMenu'), findsOneWidget);
}

/// The menu shows exactly [rows] of [_allRows], and every one is a thumb-sized target.
void _rows(WidgetTester tester, Set<String> rows, String where) {
  for (final row in _allRows) {
    expect(_k(row), rows.contains(row) ? findsOneWidget : findsNothing, reason: '$where: $row');
  }
  for (final row in rows) {
    expect(tester.getRect(_k(row)).height, greaterThanOrEqualTo(48), reason: '$where: $row is at least 48 high');
  }
  expect(tester.takeException(), isNull, reason: where);
}

void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadPuzzles);
  setUpAll(loadIconFont);

  group('TB3 the items on each screen match the table', () {
    testWidgets('host picker', (tester) async {
      await pumpHostApp(tester);
      final host = await enterHostMode(tester);
      await _open(tester);
      _rows(tester, {
        'partyMenuCode',
        'partyMenuTv',
        'partyMenuMode',
        'partyMenuNewCode',
        'partyMenuSettings',
        'partyMenuDiagnostics',
        'partyMenuStopHosting',
      }, 'host picker');
      await tester.runAsync(host.dispose);
    });

    testWidgets('host night: End night is there once a night runs', (tester) async {
      await pumpHostApp(tester);
      final host = await enterHostMode(tester);
      hostContainer(tester)
          .read(party.partyNightProvider.notifier)
          .start(
            length: party.NightLength.five,
            awards: const [party.NightAward.bestHelper, party.NightAward.comeback, party.NightAward.sharpshooter],
          );
      await settle(tester);
      await _open(tester);
      _rows(tester, {
        'partyMenuCode',
        'partyMenuTv',
        'partyMenuMode',
        'partyMenuNewCode',
        'partyMenuSettings',
        'partyMenuDiagnostics',
        'partyMenuEndNight',
        'partyMenuStopHosting',
      }, 'host night');
      hostContainer(tester).read(party.partyNightProvider.notifier).end();
      await settle(tester);
      await tester.runAsync(host.dispose);
    });

    testWidgets('host round: Pause is there, End night is not (no night)', (tester) async {
      await pumpHostApp(tester);
      final host = await soloRound(tester);
      await _open(tester);
      _rows(tester, {
        'partyMenuCode',
        'partyMenuTv',
        'partyMenuMode',
        'partyMenuPause',
        'partyMenuNewCode',
        'partyMenuSettings',
        'partyMenuDiagnostics',
        'partyMenuStopHosting',
      }, 'host round');
      await tester.runAsync(host.dispose);
    });

    testWidgets('"Show on this device": code, TV, Settings, Diagnostics and Stop hosting only', (tester) async {
      await pumpHostApp(tester);
      final host = await enterHostMode(tester, choice: HostChoice.onDevice);
      await _open(tester);
      _rows(tester, {
        'partyMenuCode',
        'partyMenuTv',
        'partyMenuSettings',
        'partyMenuDiagnostics',
        'partyMenuStopHosting',
      }, 'show on this device');
      expect(_k('partyMenuTune'), findsNothing);
      await tester.runAsync(host.dispose);
    });

    testWidgets('joined lobby: the connection row, mode, Settings, Diagnostics and Leave game', (tester) async {
      final app = await pumpApp(tester, paired: true);
      app.client.emit(connected);
      await settle(tester);
      await _open(tester);
      _rows(tester, {
        'partyMenuTv',
        'partyMenuMode',
        'partyMenuSettings',
        'partyMenuDiagnostics',
        'partyMenuLeave',
      }, 'joined lobby');
    });

    testWidgets('joined round: Pause joins the list', (tester) async {
      await joined(tester);
      await _open(tester);
      _rows(tester, {
        'partyMenuTv',
        'partyMenuMode',
        'partyMenuPause',
        'partyMenuSettings',
        'partyMenuDiagnostics',
        'partyMenuLeave',
      }, 'joined round');
    });

    testWidgets('the card is a card under the dots, not a full-height panel, and a tap outside closes it', (
      tester,
    ) async {
      await joined(tester);
      await _open(tester);
      const screen = Size(852, 393);
      final card = tester.getRect(_k('partyMenu'));
      expect(card.top, greaterThanOrEqualTo(tester.getRect(_k('floatingDots')).bottom));
      expect(card.right, lessThanOrEqualTo(screen.width - 8 + 0.01));
      expect(card.bottom, lessThanOrEqualTo(screen.height));
      await tester.tapAt(const Offset(40, 200));
      await settle(tester);
      expect(_k('partyMenu'), findsNothing);
    });
  });

  group('TB4 Pause from the button and from the menu', () {
    testWidgets('joined: both send Start', (tester) async {
      final app = await joined(tester);
      await _open(tester);
      await tester.tap(_k('partyMenuPause'));
      await tester.pump();
      expect(app.client.inputs, ['START 0,0', '0,0']);
      expect(_k('partyMenu'), findsNothing, reason: 'the menu closes behind it');
    });

    testWidgets('host: the floating Pause opens the pause menu, Resume goes on, and the menu\'s Pause does the same', (
      tester,
    ) async {
      await pumpHostApp(tester);
      final host = await soloRound(tester);
      expect(hostPhase(tester), party.RoundPhase.playing);
      await tester.tap(_k('floatingPause'));
      await until(tester, () => hostPhase(tester) == party.RoundPhase.none, () => 'The floating Pause did not pause');
      await untilShown(tester, _k('pauseMenu'), 'The pause menu');
      await tester.tap(_k('pauseResume'));
      await until(tester, () => hostPhase(tester) == party.RoundPhase.playing, () => 'Resume did not go on');
      await settle(tester);
      await _open(tester);
      await tester.tap(_k('partyMenuPause'));
      await until(tester, () => hostPhase(tester) == party.RoundPhase.none, () => 'The menu\'s Pause did not pause');
      await untilShown(tester, _k('pauseMenu'), 'The pause menu');
      await tester.runAsync(host.dispose);
    });
  });

  group('TB5 mode and Tune from the menu', () {
    testWidgets('picking Sticks changes the pad and shows the Tune row, which opens its dialog', (tester) async {
      await joined(tester);
      await _open(tester);
      expect(_k('partyMenuTune'), findsNothing, reason: 'D-pad has nothing to tune');
      await tester.tap(_k('partyMenuMode-sticks'));
      await settle(tester);
      expect(_mode(tester), PadMode.sticks);
      expect(_k('partyMenuTune'), findsOneWidget);
      await tester.tap(_k('partyMenuTune'));
      await settle(tester);
      expect(find.byType(Dialog), findsOneWidget, reason: 'the stick dialog');
    });

    testWidgets('a mode the game does not allow is greyed and does nothing', (tester) async {
      final app = await joined(tester);
      app.client.setLayout(GameLayoutMessage(modes: ['dpad'], defaultMode: 'dpad'));
      await settle(tester);
      await _open(tester);
      await tester.tap(_k('partyMenuMode-sticks'));
      await settle(tester);
      expect(_k('partyMenuTune'), findsNothing);
      expect(_mode(tester), PadMode.dpad, reason: 'still the D-pad');
    });

    testWidgets('on a host phone the same control changes the pad', (tester) async {
      await pumpHostApp(tester);
      final host = await soloRound(tester);
      await _open(tester);
      await tester.tap(_k('partyMenuMode-sticks'));
      await settle(tester);
      expect(_mode(tester), PadMode.sticks);
      await tester.tap(_k('partyMenuMode-dpad'));
      await settle(tester);
      expect(_mode(tester), PadMode.dpad);
      await tester.runAsync(host.dispose);
    });
  });

  group('TB6 Stop hosting, End night, New code and Leave game do what the bar\'s items did', () {
    testWidgets('Stop hosting stops the host and the route goes back', (tester) async {
      await pumpHostApp(tester);
      final host = await enterHostMode(tester);
      await _open(tester);
      await tester.tap(_k('partyMenuStopHosting'));
      await until(tester, () => !host.live, () => 'The host did not stop');
      await settle(tester);
      expect(find.byType(party.GamesScreen), findsNothing);
      await tester.runAsync(host.dispose);
    });

    testWidgets('New code gives the host a new pairing code, and the menu shows it', (tester) async {
      await pumpHostApp(tester);
      final host = await enterHostMode(tester);
      final before = hostContainer(tester).read(party.hostStateProvider).host.pairingCode;
      await _open(tester);
      expect(find.descendant(of: _k('partyMenuCode'), matching: find.textContaining(before)), findsOneWidget);
      await tester.tap(_k('partyMenuNewCode'));
      await settle(tester);
      final after = hostContainer(tester).read(party.hostStateProvider).host.pairingCode;
      expect(after, isNot(before));
      expect(find.descendant(of: _k('partyMenuCode'), matching: find.textContaining(after)), findsOneWidget);
      await tester.runAsync(host.dispose);
    });

    testWidgets('End night asks first, and a No leaves the night running', (tester) async {
      await pumpHostApp(tester);
      final host = await enterHostMode(tester);
      hostContainer(tester)
          .read(party.partyNightProvider.notifier)
          .start(
            length: party.NightLength.five,
            awards: const [party.NightAward.bestHelper, party.NightAward.comeback, party.NightAward.sharpshooter],
          );
      await settle(tester);
      await _open(tester);
      await tester.tap(_k('partyMenuEndNight'));
      await settle(tester);
      expect(find.byType(party.NightLeaveDialog), findsOneWidget);
      expect(hostContainer(tester).read(party.partyNightProvider), isNotNull);
      hostContainer(tester).read(party.partyNightProvider.notifier).end();
      await settle(tester);
      await tester.runAsync(host.dispose);
    });

    testWidgets('Settings and Diagnostics open their screens', (tester) async {
      final app = await pumpApp(tester, paired: true);
      app.client.emit(connected);
      await settle(tester);
      await _open(tester);
      await tester.tap(_k('partyMenuSettings'));
      await settleMenuRoute(tester);
      expect(find.text('Settings'), findsWidgets);
      await closeSettings(tester);
      await _open(tester);
      await tester.tap(_k('partyMenuDiagnostics'));
      await settleMenuRoute(tester);
      expect(find.text('Diagnostics'), findsWidgets);
    });

    testWidgets('the connection row opens Connect', (tester) async {
      final app = await pumpApp(tester, paired: true);
      app.client.emit(connected);
      await settle(tester);
      await _open(tester);
      await tester.tap(_k('partyMenuTv'));
      await settleMenuRoute(tester);
      expect(_k('partyMenu'), findsNothing);
      expect(_k('floatingDots'), findsNothing, reason: 'the Connect screen is on top');
    });

    testWidgets('Leave game disconnects as the waiting card\'s button did and opens Connect', (tester) async {
      final app = await joined(tester);
      await _open(tester);
      await tester.tap(_k('partyMenuLeave'));
      await settleMenuRoute(tester);
      expect(app.client.calls, contains('disconnect'));
      expect(_k('partyMenu'), findsNothing);
    });
  });
}
