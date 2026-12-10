import 'package:connection/connection.dart';
import 'package:controller/src/host/host_screen.dart';
import 'package:controller/src/host/host_start_sheet.dart';
import 'package:controller/src/providers.dart';
import 'package:controller/src/ui/connect_screen.dart';
import 'package:controller/src/ui/controls_layer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:protocol/protocol.dart';
import 'package:puzzle_game/puzzle_game.dart';

import 'support/host_app.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

/// Opens the party menu with the corner's dots.
Future<void> openMenu(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('floatingDots')));
  await settle(tester);
  expect(find.byKey(const Key('partyMenu')), findsOneWidget);
}

/// Closes the party menu with the corner's dots again.
Future<void> closeMenu(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('floatingDots')));
  await settle(tester);
  expect(find.byKey(const Key('partyMenu')), findsNothing);
}

/// The menu's code row shows the host's pairing [code].
void expectCodeRow(String code) {
  expect(find.byKey(const Key('partyMenuCode')), findsOneWidget);
  expect(
    find.descendant(of: find.byKey(const Key('partyMenuCode')), matching: find.textContaining(code)),
    findsOneWidget,
  );
}

/// Expects [finder]'s rect to be [expected] to within a rounding of the
/// frame's transform (M16 phonehost2 wph: a host screen's device rect is its
/// frame rect times the frame's scale, and the last bit can split).
void expectRect(WidgetTester tester, Finder finder, Rect expected) {
  final rect = tester.getRect(finder);
  expect(rect.left, closeTo(expected.left, 1e-6));
  expect(rect.top, closeTo(expected.top, 1e-6));
  expect(rect.right, closeTo(expected.right, 1e-6));
  expect(rect.bottom, closeTo(expected.bottom, 1e-6));
}

void main() {
  // The puzzle files are read once, before any test runs: no test here waits
  // on their real reads while it runs (s9g).
  setUpAll(loadPuzzles);
  // The menu's rows are measured in the host's own fonts: in the test's box
  // font its text runs wider than on any phone (test_font.dart).
  setUpAll(loadHostFonts);

  testWidgets('a phone hosting plays its own game: the pad, the menus, and a solo Shape Race', (tester) async {
    // A landscape phone: the host's screens get the whole 393-high screen (no
    // bar), and the join screen's sides scroll to fit it.
    await pumpHostApp(tester);
    // No TV answered, so the app is on the Connect screen.
    expect(find.byType(ConnectScreen), findsOneWidget);

    // Host a game: the sheet offers both ways, and this phone plays.
    expect(find.byKey(const Key('hostGame')), findsOneWidget);
    await tester.tap(find.byKey(const Key('hostGame')));
    await settle(tester);
    expect(find.byKey(const Key('hostStartSheet')), findsOneWidget);
    expect(find.byKey(const Key('hostOnPhone')), findsOneWidget);
    expect(find.byKey(const Key('hostOnDevice')), findsOneWidget);
    await tester.tap(find.byKey(const Key('hostOnPhone')));
    await settle(tester);
    // The first host asks about sharing stats before its route opens (B-023).
    await answerConsent(tester);
    final host = hostOf(tester);
    await hostReady(tester, host);
    await settle(tester);
    await openGameList(tester);

    // The picker fills the host's frame, which starts at the top of the screen
    // (M16 phonehost2 wph, no bar strip), with no pad over it: outside a round
    // the host's screens are touch screens (m12-host-touch rule 1).
    expect(find.byType(party.GamesScreen), findsOneWidget);
    expectRect(tester, find.byType(party.GamesScreen), const Rect.fromLTRB(0, 0, 852, 393));
    expect(find.byKey(const Key('pickShapeRace')), findsOneWidget);
    expect(find.byType(ControlsLayer), findsNothing);
    expect(find.byKey(const Key('faceButtons')), findsNothing);
    expect(hostPhase(tester), party.RoundPhase.none);
    // Over the menus the corner is the dots alone (rule 1): Pause waits for
    // the round, and the host's code and the mode are in the menu.
    expect(find.byKey(const Key('floatingDots')), findsOneWidget);
    expect(find.byKey(const Key('floatingPause')), findsNothing);
    expect(find.byKey(const Key('linkDownDot')), findsNothing);
    await openMenu(tester);
    expectCodeRow(host.service.state.host.pairingCode);
    expect(find.byKey(const Key('partyMenuMode')), findsOneWidget);
    expect(find.byKey(const Key('partyMenuStopHosting')), findsOneWidget);
    await closeMenu(tester);

    // The own player paired on the link alone, and it is player 1.
    final controllers = host.service.state.host.controllers;
    expect(controllers, hasLength(1));
    expect(controllers.single.isLocal, isTrue);
    expect(host.service.gameHost.players.single.number, 1);
    expect(find.byKey(const Key('playerBadge')), findsOneWidget);
    // The look's badge, wearing player 1's character (M13 step 8, rule 7).
    expect(tester.widget<party.ToyBadge>(find.byType(party.ToyBadge)).number, 1);

    // 5. A tap presses Shape Race's card, then its levels. The screens come up
    // after the host's menus read the tap and the puzzle library loads, which
    // a busy PC delays past a fixed number of pumps (s9c).
    await tester.tap(find.byKey(const Key('pickShapeRace')));
    await untilShown(tester, find.byType(party.ShapeRaceScreen), 'The Shape Race screen');
    expect(find.byType(party.ShapeRaceScreen), findsOneWidget);
    await untilShown(tester, find.byKey(const Key('random-easy')), 'The puzzle list');
    expect(find.byKey(const Key('random-easy')), findsOneWidget);
    expect(hostPhase(tester), party.RoundPhase.none);

    // 6. A level opens the join screen: outside a round there is no pad here
    // either (rule 1), and the own player is in by itself with a tap to pick
    // its side (rule 5), so Start on the screen begins the round. The puzzle
    // runs inside the body box, and the pad gets its buttons.
    await tester.tap(find.byKey(const Key('random-easy')));
    await untilShown(tester, find.byType(party.JoinScreen), 'The join screen');
    await settle(tester);
    expect(find.byType(party.JoinScreen), findsOneWidget);
    expectRect(tester, find.byType(party.JoinScreen), const Rect.fromLTRB(0, 0, 852, 393));
    expect(find.byType(ControlsLayer), findsNothing);
    expect(find.byKey(const Key('faceButtons')), findsNothing);
    expect(find.byKey(const Key('floatingPause')), findsNothing, reason: 'the join screen is outside the round too');
    expect(find.byKey(const Key('floatingDots')), findsOneWidget);
    expect(hostPhase(tester), party.RoundPhase.none);
    // Inside the frame nothing takes the join screen's room, so it lays out as
    // the TV's does and keeps the keyboard hint beside the side hint (fstart:
    // the corner's inset is `hostCornerInsetProvider`, a double).
    expect(find.textContaining('Tap a side to play; press A on a phone to join.'), findsOneWidget);
    await untilShown(tester, ownPlayerOn('left'), 'The own player on the left');
    await tester.tap(find.byKey(const Key('joinStart')));
    await untilShown(tester, find.byType(party.PuzzleScreen), 'The puzzle screen');
    final puzzle = tester.widget<party.PuzzleScreen>(find.byType(party.PuzzleScreen));
    expect(puzzle.teams.keys, [ownClientOf(host).identity.controllerId]);
    expect(puzzle.teams.values.map((s) => s.name), ['left']);
    await settle(tester);
    expectRect(tester, find.byType(party.PuzzleScreen), const Rect.fromLTRB(0, 0, 852, 393));

    // The round starts with the "Get ready" beat (rule 3): the pad is already
    // up under the card, so thumbs find it before the clock runs.
    expect(hostPhase(tester), party.RoundPhase.ready);
    expect(find.byKey(const Key('getReady')), findsOneWidget);
    expect(find.byKey(const Key('faceButtons')), findsOneWidget);
    await untilPlaying(tester);

    // The round: the pad is up and the corner gains Pause beside the dots
    // (rule 2); the mode, the host's code and Stop hosting stay in the menu, so
    // players can still join and the host can stop from here (s7d2 Q1). Both
    // buttons are as easy to hit as the old bar's Settings button (C14).
    expect(hostPhase(tester), party.RoundPhase.playing);
    expect(find.byKey(const Key('getReady')), findsNothing);
    expect(find.byKey(const Key('faceButtons')), findsOneWidget);
    expect(find.byKey(const Key('floatingPause')), findsOneWidget);
    expect(find.byKey(const Key('floatingDots')), findsOneWidget);
    expect(find.byKey(const Key('linkDownDot')), findsNothing);
    final pauseRect = tester.getRect(find.byKey(const Key('floatingPause')));
    final dotsRect = tester.getRect(find.byKey(const Key('floatingDots')));
    expect(pauseRect.right, lessThan(dotsRect.left), reason: 'Pause sits before the dots');
    expect(pauseRect.width, greaterThanOrEqualTo(48));
    expect(pauseRect.height, greaterThanOrEqualTo(48));
    expect(dotsRect.width, greaterThanOrEqualTo(48));
    expect(dotsRect.height, greaterThanOrEqualTo(48));
    await openMenu(tester);
    expectCodeRow(host.service.state.host.pairingCode);
    expect(find.byKey(const Key('partyMenuMode')), findsOneWidget);
    expect(find.byKey(const Key('partyMenuStopHosting')), findsOneWidget);
    await closeMenu(tester);
    await until(
      tester,
      () => faceLabels(tester).contains('A Pick up'),
      () => 'The puzzle did not reach the pad: ${faceLabels(tester)}',
    );

    // The back goes up from the round to the game's levels, which the join
    // screen replaced: the round ends here, so no status its session sends
    // last is left half-sent when the tree goes.
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(party.PuzzleScreen), findsNothing);
    expect(find.byType(party.ShapeRaceScreen), findsOneWidget);
    expect(hostPhase(tester), party.RoundPhase.none);

    // The host's timers (heartbeats, the address refresh) would outlive the
    // test, so it is stopped here, in the real clock.
    await tester.runAsync(host.dispose);
  });

  testWidgets('"Show on this device" shows the game alone: no pad, no modes, no Settings', (tester) async {
    await pumpHostApp(tester);
    final host = await enterHostMode(tester, choice: HostChoice.onDevice);

    // The game, and none of the controls that would play it here (C34).
    expect(find.byType(party.GamesScreen), findsOneWidget);
    expect(find.byType(ControlsLayer), findsNothing);
    expect(find.byKey(const Key('faceButtons')), findsNothing);
    expect(find.byKey(const Key('dpad')), findsNothing);
    expect(find.byKey(const Key('floatingPause')), findsNothing);
    // It takes the whole frame (M16 phonehost2 wph, no bar strip): unlike
    // "Play on this phone", nothing sits beside the game (C34).
    expectRect(tester, find.byType(party.GamesScreen), const Rect.fromLTRB(0, 0, 852, 393));

    // The corner over the picker is the dots on this route too
    // (m12-host-touch rule 1, both host routes): the menu holds the host's
    // code and Diagnostics. With no pad there is nothing to configure, so no
    // mode (C34), and no player badge: this phone is the screen, not a player
    // (m12 bug 1108a rule B). The one menu now always holds Settings.
    expect(find.byKey(const Key('playerBadge')), findsNothing);
    expect(find.text('P1'), findsNothing);
    expect(find.byKey(const Key('floatingDots')), findsOneWidget);
    expect(find.byKey(const Key('linkDownDot')), findsNothing);
    await openMenu(tester);
    expect(find.byKey(const Key('partyMenuDiagnostics')), findsOneWidget);
    expect(find.byKey(const Key('partyMenuMode')), findsNothing);
    expect(find.byKey(const Key('partyMenuSettings')), findsOneWidget);
    expectCodeRow(host.service.state.host.pairingCode);
    await closeMenu(tester);

    await tester.runAsync(host.dispose);
  });

  testWidgets('the host route gets the dots over its menus (m12-host-touch rule 1)', (tester) async {
    await pumpHostApp(tester);
    final host = await enterHostMode(tester);

    // "Play on this phone": the own player's badge, and the dots; the host's
    // code, the mode, Settings and Diagnostics are in the menu.
    expect(find.byKey(const Key('playerBadge')), findsOneWidget);
    expect(find.byKey(const Key('floatingDots')), findsOneWidget);
    // Pause comes with the round.
    expect(find.byKey(const Key('floatingPause')), findsNothing);
    expect(find.byKey(const Key('linkDownDot')), findsNothing);
    await openMenu(tester);
    expectCodeRow(host.service.state.host.pairingCode);
    expect(find.byKey(const Key('partyMenuMode')), findsOneWidget);
    expect(find.byKey(const Key('partyMenuSettings')), findsOneWidget);
    expect(find.byKey(const Key('partyMenuDiagnostics')), findsOneWidget);
    await closeMenu(tester);

    await tester.runAsync(host.dispose);
  });

  testWidgets('in a round the corner gains Pause before the dots, both easy to hit, and the menu stays', (
    tester,
  ) async {
    await pumpHostApp(tester);
    final host = await soloRound(tester);
    expect(hostPhase(tester), party.RoundPhase.playing);
    expect(find.byKey(const Key('faceButtons')), findsOneWidget);
    expect(find.byKey(const Key('floatingPause')), findsOneWidget);
    expect(find.byKey(const Key('floatingDots')), findsOneWidget);
    expect(find.byKey(const Key('linkDownDot')), findsNothing);
    final pauseRect = tester.getRect(find.byKey(const Key('floatingPause')));
    final dotsRect = tester.getRect(find.byKey(const Key('floatingDots')));
    expect(pauseRect.right, lessThan(dotsRect.left), reason: 'Pause sits before the dots');
    expect(pauseRect.width, greaterThanOrEqualTo(48));
    expect(pauseRect.height, greaterThanOrEqualTo(48));
    expect(dotsRect.width, greaterThanOrEqualTo(48));
    expect(dotsRect.height, greaterThanOrEqualTo(48));
    await openMenu(tester);
    expectCodeRow(host.service.state.host.pairingCode);
    expect(find.byKey(const Key('partyMenuMode')), findsOneWidget);
    expect(find.byKey(const Key('partyMenuStopHosting')), findsOneWidget);
    await closeMenu(tester);
    await tester.runAsync(host.dispose);
  });

  group('shareView from the start sheet (m12-joined-view §0.1)', () {
    testWidgets('"Play on this phone" lets the phones that join see the game', (tester) async {
      await pumpHostApp(tester);
      final host = await enterHostMode(tester);
      expect(host.service.shareView, isTrue, reason: 'the phones that join show the game too');
      await tester.runAsync(host.dispose);
    });

    testWidgets('"Show on this device" keeps the game on this screen', (tester) async {
      await pumpHostApp(tester);
      final host = await enterHostMode(tester, choice: HostChoice.onDevice);
      expect(host.service.shareView, isFalse, reason: 'this phone is the screen everyone watches');
      await tester.runAsync(host.dispose);
    });
  });

  group('End night lives in the party menu in both host modes', () {
    testWidgets('"Play on this phone" leaves End night to the menu, off the result bar', (tester) async {
      await pumpHostApp(tester);
      final host = await enterHostMode(tester);
      expect(hostContainer(tester).read(party.endNightInMenuProvider), isTrue);
      await tester.runAsync(host.dispose);
    });

    testWidgets('"Show on this device" leaves End night to the menu too, though it shares no view', (tester) async {
      await pumpHostApp(tester);
      final host = await enterHostMode(tester, choice: HostChoice.onDevice);
      expect(host.service.shareView, isFalse);
      expect(hostContainer(tester).read(party.endNightInMenuProvider), isTrue);
      await tester.runAsync(host.dispose);
    });
  });

  testWidgets('Stop hosting in the menu stops the host, and a second "Host a game" works', (tester) async {
    final app = await pumpHostApp(tester);
    final host = await enterHostMode(tester);
    final restarts = app.discovery.restarts;

    // The dots over the picker open the same menu as over a round, so the host
    // can still stop from its own screens (s7d2 Q1).
    await openMenu(tester);
    expect(find.byKey(const Key('partyMenuNewCode')), findsOneWidget);
    expect(find.byKey(const Key('partyMenuStopHosting')), findsOneWidget);
    await tester.tap(find.byKey(const Key('partyMenuStopHosting')));
    await until(tester, () => !host.live, () => 'The host did not stop');
    await settle(tester);

    // Back on the Connect screen: the own player let go, the search again.
    expect(find.byType(HostScreen), findsNothing);
    expect(find.byType(ConnectScreen), findsOneWidget);
    expect(ownClientOf(host).snapshot.status, ClientStatus.idle);
    expect(app.discovery.restarts, restarts + 1);

    // Hosting again starts a new host, on the same providers, and asks
    // nothing: the first host's answer stands (B-023).
    final second = await enterHostMode(tester, mayBeAbsent: true);
    expect(second, isNot(same(host)));
    expect(find.byType(party.GamesScreen), findsOneWidget);
    expect(second.service.gameHost.players.single.number, 1);
    await tester.runAsync(second.dispose);
  });

  testWidgets('a stopped host lets a second "Host a game" start on the same providers', (tester) async {
    final app = await pumpHostApp(tester);
    final host = await enterHostMode(tester, gameList: false);
    final restarts = app.discovery.restarts;

    // The back press, on the host's first route, is the host route's other way out than the chip's "Stop
    // hosting", and it stops the server the same way (m12 §3).
    await tester.binding.handlePopRoute();
    await until(tester, () => !host.live, () => 'The host did not stop');
    await settle(tester);

    // Back on the Connect screen: the own player let go, the search again.
    expect(find.byType(HostScreen), findsNothing);
    expect(find.byType(ConnectScreen), findsOneWidget);
    expect(ownClientOf(host).snapshot.status, ClientStatus.idle);
    expect(app.discovery.restarts, restarts + 1);

    // Hosting again starts a new host, on the same providers, and asks
    // nothing: the first host's answer stands (B-023).
    final second = await enterHostMode(tester, mayBeAbsent: true);
    expect(second, isNot(same(host)));
    expect(find.byType(party.GamesScreen), findsOneWidget);
    expect(second.service.gameHost.players.single.number, 1);
    await tester.runAsync(second.dispose);
  });

  testWidgets('a rating prompt for the own player shows no dialog while this phone hosts', (tester) async {
    await pumpHostApp(tester);
    final host = await enterHostMode(tester);
    // Read first, so the prompt reaches a live provider: it has to hear the
    // own player before the host asks it.
    expect(hostContainer(tester).read(ratingPromptProvider), isNull);

    final asked = host.service.gameHost.askRating(ownClientOf(host).identity.controllerId, id: 'r1', game: 'arena');
    expect(asked, isTrue, reason: 'the own player is connected');
    await until(
      tester,
      () => hostContainer(tester).read(ratingPromptProvider) != null,
      () => 'The own player got no prompt',
    );
    await settle(tester);

    // Nothing is shown over this phone's own game: the prompt goes unanswered.
    expect(find.text('How did the controls feel?'), findsNothing);
    await tester.runAsync(host.dispose);
  });

  // m12 bug 1107e: the picker is the games' root, so the back from a game
  // goes up to it first, and the host only stops there.
  testWidgets('the system back on the results goes to the picker and the host stays on', (tester) async {
    await pumpHostApp(tester);
    final host = await enterHostMode(tester);
    await tester.tap(find.byKey(const Key('pickShapeRace')));
    await untilShown(tester, find.byType(party.ShapeRaceScreen), 'The Shape Race screen');
    await untilShown(tester, find.byKey(const Key('random-easy')), 'The puzzle list');
    await tester.tap(find.byKey(const Key('random-easy')));
    await untilShown(tester, find.byType(party.JoinScreen), 'The join screen');
    // The own player joined by itself (m12-host-touch rule 5): Start on the
    // screen begins the round, with no pad there.
    await untilShown(tester, ownPlayerOn('left'), 'The own player on the left');
    await settle(tester); // the route is still sliding in
    await tester.tap(find.byKey(const Key('joinStart')));
    await untilShown(tester, find.byType(party.PuzzleScreen), 'The puzzle screen');
    // The round starts with the "Get ready" beat (rule 3): it has to end before
    // a step can end the round.
    await untilPlaying(tester);

    // The own player's board goes in at once: the round ends on the results,
    // which are outside the round: the pad goes away and the bar goes full
    // (m12-host-touch rules 1, 2).
    final match = tester.state<PuzzlePlayViewState>(find.byType(PuzzlePlayView)).match;
    final board = match.gameOf(PuzzleSide.left);
    for (var i = 0; i < board.pieces.length; i++) {
      board.pieces[i]
        ..state = PieceState.locked
        ..pos = board.targetAt(i);
    }
    await untilShown(tester, find.text('Done!'), 'The results');
    await until(tester, () => hostPhase(tester) == party.RoundPhase.none, () => 'The phase did not stop');
    await settle(tester);
    expect(find.byKey(const Key('faceButtons')), findsNothing);
    expect(find.byKey(const Key('floatingPause')), findsNothing);
    expect(find.byKey(const Key('floatingDots')), findsOneWidget);

    await tester.binding.handlePopRoute();
    await settle(tester);
    // Up to the host's first route, the lobby since startseq 4a, whose "Other games" is the picker.
    expect(find.byKey(const Key('nightLobby')), findsOneWidget);
    expect(find.byType(party.PuzzleScreen), findsNothing);
    expect(find.byType(HostScreen), findsOneWidget);
    expect(host.live, isTrue, reason: 'the back went up to the first route, not out of the host');
    await tester.runAsync(host.dispose);
  });

  // m12-host-touch rule 4: Start on the pad opens the pause menu, which is a
  // touch screen with the pad hidden, and Resume brings the pad back.
  testWidgets('Start on the pad pauses the round: the menu is touch, Resume brings the pad back', (tester) async {
    await pumpHostApp(tester);
    final host = await soloRound(tester);
    expect(hostPhase(tester), party.RoundPhase.playing);

    await pressStart(tester);
    await untilShown(tester, find.byKey(const Key('pauseMenu')), 'The pause menu');
    await until(tester, () => hostPhase(tester) == party.RoundPhase.none, () => 'The phase did not stop');
    await settle(tester);
    // Paused: nothing is playing, so the pad is gone and the bar is full
    // again (rules 1, 2, 4).
    expect(find.byKey(const Key('faceButtons')), findsNothing);
    expect(find.byKey(const Key('floatingPause')), findsNothing);
    expect(find.byKey(const Key('floatingDots')), findsOneWidget);

    // Resume is a touch button, and the pad comes back with the round.
    await tester.tap(find.byKey(const Key('pauseResume')));
    await until(tester, () => hostPhase(tester) == party.RoundPhase.playing, () => 'The phase did not go on');
    await settle(tester);
    expect(find.byKey(const Key('pauseMenu')), findsNothing);
    expect(find.byKey(const Key('faceButtons')), findsOneWidget);
    expect(find.byKey(const Key('floatingPause')), findsOneWidget);

    await tester.runAsync(host.dispose);
  });

  // m12-host-touch rule 3: the phone app asks its host for a 3 s "Get ready"
  // beat, so thumbs find the pad before the clock runs.
  testWidgets('a round starts with a 3 s Get ready beat: the pad is up and the clock is held', (tester) async {
    await pumpHostApp(tester);
    final host = await enterHostMode(tester);
    await tester.tap(find.byKey(const Key('pickShapeRace')));
    await untilShown(tester, find.byType(party.ShapeRaceScreen), 'The Shape Race screen');
    await untilShown(tester, find.byKey(const Key('random-easy')), 'The puzzle list');
    await tester.tap(find.byKey(const Key('random-easy')));
    await untilShown(tester, find.byType(party.JoinScreen), 'The join screen');
    await untilShown(tester, ownPlayerOn('left'), 'The own player on the left');
    await settle(tester); // the route is still sliding in
    await tester.tap(find.byKey(const Key('joinStart')));
    await untilShown(tester, find.byType(party.PuzzleScreen), 'The puzzle screen');
    await settle(tester);

    // The beat: the card counts, and the pad is up under it (rule 2).
    String count() => tester.widget<Text>(find.byKey(const Key('getReadyCount'))).data!;
    int timeLeft() => tester.state<PuzzlePlayViewState>(find.byType(PuzzlePlayView)).snapshot.boards.first.timeLeftMs;
    final held = timeLeft();
    expect(hostPhase(tester), party.RoundPhase.ready);
    expect(count(), '3');
    expect(find.byKey(const Key('faceButtons')), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(count(), '2');
    expect(timeLeft(), held, reason: 'the beat holds the round: no step runs');
    await tester.pump(const Duration(seconds: 1));
    expect(count(), '1');
    await tester.pump(const Duration(seconds: 1));

    // Three seconds on, the round plays.
    await settle(tester);
    expect(hostPhase(tester), party.RoundPhase.playing);
    expect(find.byKey(const Key('getReady')), findsNothing);
    expect(timeLeft(), lessThan(held), reason: 'the round goes on when the beat ends');
    await tester.runAsync(host.dispose);
  });

  // The plan's "one neutral input on hide" (§2): a pad that goes away under a
  // held finger leaves nothing pressed, and the app lets go of every button
  // with one neutral input.
  testWidgets('a pad hidden under a held finger lets go of it with one neutral input', (tester) async {
    final app = await pumpHostApp(tester);
    final host = await soloRound(tester);
    // Past Start's grace, so the press below counts as a new one (m12 §2.10).
    await tester.pump(const Duration(milliseconds: 640));

    // From here the pad's input goes to a fake client, so the input a hidden
    // pad sends can be counted: the own player's client is a real one.
    hostContainer(tester).read(ownClientProvider.notifier).set(app.client);
    final sent = app.client.inputs.length;
    final finger = await tester.startGesture(atFace(tester, ControllerButton.a));
    await tester.pump();
    expect(app.client.inputs.sublist(sent), ['A 0,0']);

    // Start pauses the round: the pad goes away with the finger still on it.
    // It comes from the own player's client, since the pad's own sends go to
    // the fake from here.
    ownClientOf(host).sendInput({ControllerButton.start});
    await untilShown(tester, find.byKey(const Key('pauseMenu')), 'The pause menu');
    ownClientOf(host).sendInput({});
    await until(tester, () => hostPhase(tester) == party.RoundPhase.none, () => 'The phase did not stop');
    await until(tester, () => app.client.inputs.length > sent + 1, () => 'The pad let go of nothing');
    // A frame more: the pad is told to go away by the same change, and goes on
    // the next build.
    await settle(tester);
    expect(app.client.inputs.sublist(sent), ['A 0,0', '0,0']);
    expect(hostContainer(tester).read(padProvider).isNeutral, isTrue);
    expect(find.byKey(const Key('faceButtons')), findsNothing);

    // Back in the round the pad is built again, and the finger's release
    // arrives after it went away: it presses nothing.
    await tester.tap(find.byKey(const Key('pauseResume')));
    await until(tester, () => hostPhase(tester) == party.RoundPhase.playing, () => 'The phase did not go on');
    await settle(tester);
    await finger.up();
    await settle(tester);
    expect(app.client.inputs.sublist(sent), ['A 0,0', '0,0']);

    await tester.runAsync(host.dispose);
  });

  testWidgets('the system back press stops hosting rather than leaving the server behind it', (tester) async {
    await pumpHostApp(tester);
    final host = await enterHostMode(tester, gameList: false);

    await tester.binding.handlePopRoute();
    await until(tester, () => !host.live, () => 'The back press did not stop the host');
    await settle(tester);
    expect(find.byType(HostScreen), findsNothing);
    expect(find.byType(ConnectScreen), findsOneWidget);
  });
}
