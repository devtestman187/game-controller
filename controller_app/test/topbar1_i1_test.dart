// ignore_for_file: implementation_imports
import 'dart:io';

import 'package:controller/src/gyro.dart';
import 'package:controller/src/ui/controller_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart' show RoundResult;
import 'package:party_host/party_host.dart' as party;
import 'package:party_host/src/night/night_flow_provider.dart';

import 'support/host_app.dart';
import 'support/host_stop.dart';
import 'support/joined.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

/// topbar1 I1 (docs/test/system-test-plan.md): a play test of the whole phone app, host phone plus one joined phone, with
/// the real host in it. At every step no top bar is drawn and the three dots open the menu: the picker, the night's
/// start card (the code shows), a Shape Race round in the D-pad and then in Sticks, a City stop, and the night's results
/// (the final scoreboard with the crown). The joined
/// phone's own screen is walked through a round in each mode as well. The party_host package cannot draw the phone app's
/// corner buttons, so the system test lives here with the rigs that start the real host.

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

/// One step of the walk: no top bar, the dots [dots] drawn, and a tap on them opens the menu and a second tap closes it.
Future<void> _step(WidgetTester tester, String where, {String dots = 'floatingDots'}) async {
  for (final key in _barKeys) {
    expect(_k(key).hitTestable(), findsNothing, reason: '$where: no top bar: $key');
  }
  expect(_k(dots), findsOneWidget, reason: '$where: the dots');
  await tester.tap(_k(dots));
  await settle(tester);
  expect(_k('partyMenu'), findsOneWidget, reason: '$where: the menu opens');
  await _closeMenu(tester, dots);
  expect(_k('partyMenu'), findsNothing, reason: '$where: the menu closes');
  expect(tester.takeException(), isNull, reason: where);
}

/// Closes the open menu: the corner's dots again, or a tap beside the menu where the map's rail dots are under its scrim.
Future<void> _closeMenu(WidgetTester tester, String dots) async {
  if (dots == 'railDots') {
    await tester.tapAt(const Offset(4, 4));
  } else {
    await tester.tap(_k(dots));
  }
  await settle(tester);
}

PadMode _mode(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(ControllerScreen).first)).read(gyroProvider).mode;

/// Picks [mode] in the open menu's mode row.
Future<void> _pickMode(WidgetTester tester, String mode, {String dots = 'floatingDots'}) async {
  await tester.tap(_k(dots));
  await settle(tester);
  await tester.tap(_k('partyMenuMode-$mode'));
  await settle(tester);
  await tester.tap(_k(dots));
  await settle(tester);
}

void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadPuzzles);
  setUpAll(loadIconFont);
  // The joined phone connects over a socket on this machine, as a real phone does.
  setUp(() => HttpOverrides.global = null);

  testWidgets('I1: host phone and a joined phone, the picker, the start card and a round in each mode', (tester) async {
    await pumpHostApp(tester);
    final host = await enterHostMode(tester, gameList: false);
    final phone = await joinPhone(tester, host, 'phone-2');
    expect(host.service.gameHost.players.map((p) => p.id), contains('phone-2'), reason: 'the second phone is in');
    await _step(tester, 'the lobby');

    // Other games opens the picker; the night's start card is its Party night card: the code shows, and the menu is there.
    await tester.tap(_k('lobbyOtherGames'));
    await settle(tester);
    await _step(tester, 'the picker');
    await tester.tap(_k('pickPartyNight'));
    await untilShown(tester, _k('nightStartCode'), 'The start card\'s code pill');
    await settle(tester);
    expect(
      find.descendant(of: _k('nightStartCode'), matching: find.text(host.service.state.host.pairingCode)),
      findsOneWidget,
      reason: 'the start card shows the code',
    );
    await _step(tester, 'the start card');
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(party.GamesScreen), findsOneWidget, reason: 'back from the start card to the picker');

    // A Shape Race round: the join screen, then the round in D-pad and in Sticks.
    await tester.ensureVisible(_k('pickShapeRace'));
    await settle(tester);
    await tester.tap(_k('pickShapeRace'));
    await untilShown(tester, find.byType(party.ShapeRaceScreen), 'The Shape Race screen');
    await _step(tester, 'the levels');
    await untilShown(tester, _k('random-easy'), 'The puzzle list');
    await tester.tap(_k('random-easy'));
    await untilShown(tester, find.byType(party.JoinScreen), 'The join screen');
    await untilShown(tester, ownPlayerOn('left'), 'The own player on the left');
    await settle(tester);
    await _step(tester, 'the join screen');
    await tester.tap(_k('joinStart'));
    await untilShown(tester, find.byType(party.PuzzleScreen), 'The puzzle screen');
    await untilPlaying(tester);
    await settle(tester);

    expect(_mode(tester), PadMode.dpad);
    expect(_k('dpad'), findsOneWidget, reason: 'the D-pad round');
    expect(_k('floatingPause'), findsOneWidget);
    await _step(tester, 'the round, D-pad');
    await _pickMode(tester, 'sticks');
    expect(_mode(tester), PadMode.sticks);
    expect(_k('leftStick'), findsOneWidget, reason: 'the Sticks round');
    await _step(tester, 'the round, Sticks');

    // The back goes up from the round to the game's levels, as host_mode_test does, so the host stops clean. The night's
    // results screen is reached in the test below: the test clock does not run the puzzle's time out.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(party.ShapeRaceScreen), findsOneWidget);
    await _step(tester, 'the levels again');

    await tester.runAsync(phone.dispose);
    await tester.runAsync(host.dispose);
  });

  testWidgets('I1: the host phone at a City stop, and the joined phone in that night', (tester) async {
    await pumpHostApp(tester);
    final host = await hostAtStop(tester);
    final phone = await joinPhone(tester, host, 'phone-2');
    await settle(tester);
    expect(find.byType(party.NightScoreboardScreen), findsOneWidget, reason: 'the stop is on the night screen');
    await _step(tester, 'the City stop', dots: 'railDots');
    hostContainer(tester).read(party.partyNightProvider.notifier).end();
    await settle(tester);
    await tester.runAsync(phone.dispose);
    await tester.runAsync(host.dispose);
  });

  testWidgets('I1: the host phone and a joined phone at the night\'s results', (tester) async {
    // A Quick night (City Rush saved off), whose final scoreboard wears the crown.
    await pumpHostApp(tester, saved: savedCityRushOff());
    final host = await enterHostMode(tester);
    final phone = await joinPhone(tester, host, 'phone-2');
    await settle(tester);
    final container = hostContainer(tester);
    final players = container.read(party.gamePlayersProvider).map((p) => p.id).toList();
    container
        .read(party.partyNightProvider.notifier)
        .start(
          length: party.NightLength.three,
          awards: const [party.NightAward.bestHelper, party.NightAward.comeback, party.NightAward.sharpshooter],
        );
    final flow = container.read(nightFlowControllerProvider)!;
    for (var round = 1; round <= 3; round++) {
      flow.startNow();
      container
          .read(party.partyNightProvider.notifier)
          .recordRound(RoundResult(game: 'puzzle', winners: {players.first}, points: {players.first: 1}));
      flow.roundEnded();
      flow.next();
    }
    // The host's first route shows the night's scoreboard, which is the final one now: the crown shows.
    await settle(tester);
    expect(find.byType(party.NightScoreboardScreen), findsOneWidget, reason: 'the night\'s results screen');
    expect(_k('nightCrown-${players.first}'), findsOneWidget, reason: 'the winner wears the crown');
    await _step(tester, 'the night\'s results');
    container.read(party.partyNightProvider.notifier).end();
    await settle(tester);
    await tester.runAsync(phone.dispose);
    await tester.runAsync(host.dispose);
  });

  testWidgets('I1: the joined phone\'s own screen, a round in the D-pad and in Sticks, with the menu at each step', (
    tester,
  ) async {
    final app = await joined(tester);
    await _step(tester, 'the joined round, D-pad');
    expect(_k('dpad'), findsOneWidget);
    await _pickMode(tester, 'sticks');
    expect(_mode(tester), PadMode.sticks);
    expect(_k('leftStick'), findsOneWidget);
    await _step(tester, 'the joined round, Sticks');
    expect(app.client.inputs.where((i) => i.startsWith('START')), isEmpty, reason: 'no Start went out');
    expect(tester.takeException(), isNull);
  });
}
