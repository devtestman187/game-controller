import 'package:controller/src/host/host_start_sheet.dart';
import 'package:controller/src/layout_corner.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:puzzle_game/puzzle_game.dart';

import 'support/host_app.dart';
import 'support/pump_app.dart';

/// The floating corner as it is drawn (topbar1): the three dots, and Pause
/// where it shows (a host phone shows Pause only while its own round runs).
/// Measured from the rendered buttons, not from [cornerRect]'s default.
Rect cornerOf(WidgetTester tester) {
  var corner = tester.getRect(find.byKey(const Key('floatingDots')));
  final pause = find.byKey(const Key('floatingPause'));
  if (pause.evaluate().isNotEmpty) corner = corner.expandToInclude(tester.getRect(pause));
  return corner;
}

/// [screen]'s title bar, the one [party.HostScreen] draws.
Finder titleBarOf(Type screen) =>
    find.descendant(of: find.byType(screen), matching: find.byKey(const Key('hostTitleBar')));

/// Whether the focus ring shows round the picker card under [key] this frame
/// (M13 3b), read off the card's own [party.HostCardFocus].
bool lit(WidgetTester tester, String key) => tester
    .widget<party.HostCardFocus>(find.descendant(of: find.byKey(Key(key)), matching: find.byType(party.HostCardFocus)))
    .isLit;

/// Expects [finder]'s rect to be [expected] to within a rounding of the
/// frame's transform: a host screen's device rect is its frame rect times the
/// frame's scale, and the last bit can split (M16 phonehost2 wph).
void expectRect(WidgetTester tester, Finder finder, Rect expected) {
  final rect = tester.getRect(finder);
  expect(rect.left, closeTo(expected.left, 1e-6));
  expect(rect.top, closeTo(expected.top, 1e-6));
  expect(rect.right, closeTo(expected.right, 1e-6));
  expect(rect.bottom, closeTo(expected.bottom, 1e-6));
}

/// Checks that [screen]'s title bar starts at the frame's top (there is no
/// phone bar any more) and that no label of it, nor its back arrow, meets the
/// floating corner (m12 bug 1107f rule C): its title ran into the corner's
/// buttons, and its back arrow hid under them.
void expectRoomClearOfTheCorner(WidgetTester tester, Type screen) {
  expect(tester.getRect(titleBarOf(screen)).top, closeTo(0, 1e-6), reason: 'the title bar starts at the frame\'s top');
  final corner = cornerOf(tester);
  final labels = find.descendant(of: titleBarOf(screen), matching: find.byType(Text));
  for (var i = 0; i < labels.evaluate().length; i++) {
    final label = tester.getRect(labels.at(i));
    expect(
      corner.overlaps(label),
      isFalse,
      reason: 'a title bar label "${tester.widget<Text>(labels.at(i)).data}" at $label meets the corner $corner',
    );
  }
  final back = find.descendant(of: titleBarOf(screen), matching: find.byKey(const Key('hostTitleBarBack')));
  if (back.evaluate().isNotEmpty) {
    expect(corner.overlaps(tester.getRect(back)), isFalse, reason: 'the back arrow meets the corner');
  }
}

void main() {
  // The puzzle files are read once, before any test runs (s9g).
  setUpAll(loadPuzzles);

  testWidgets('the picker starts at the top, and the level list and the join screen keep their titles', (tester) async {
    await pumpHostApp(tester);
    final host = await enterHostMode(tester, gameList: false);

    // The first route is a frame screen (S8p), so it has the frame's 64 px header
    // at the frame's top (M16 phonehost2 wph). It has nothing to go back to,
    // so no back arrow (m12 bug 1107f rule D). Since startseq 4a that route is the
    // map lobby; the picker opens above it from "Other games".
    final lobbyBar = titleBarOf(party.NightLobbyScreen);
    expect(tester.getRect(lobbyBar).top, closeTo(0, 1e-6));
    expect(
      find.descendant(of: find.byType(party.NightLobbyScreen), matching: find.byKey(const Key('hostTitleBarBack'))),
      findsNothing,
    );
    await openGameList(tester);
    // The picker above the lobby has a way back, so its arrow shows.
    final pickerBar = titleBarOf(party.GamesScreen);
    expect(pickerBar, findsOneWidget);
    expect(tester.getRect(pickerBar).top, closeTo(0, 1e-6));
    expect(
      find.descendant(of: find.byType(party.GamesScreen), matching: find.byKey(const Key('hostTitleBarBack'))),
      findsOneWidget,
    );

    // The level list, where "Shape Race" was almost cut off by the bar (bug
    // 1107f): its title and its back arrow are down here, in the clear.
    await tester.tap(find.byKey(const Key('pickShapeRace')));
    await untilShown(tester, find.byType(party.ShapeRaceScreen), 'The Shape Race screen');
    await settle(tester);
    expectRoomClearOfTheCorner(tester, party.ShapeRaceScreen);
    final title = find.descendant(of: find.byType(party.ShapeRaceScreen), matching: find.text('Shape Race'));
    expect(cornerOf(tester).overlaps(tester.getRect(title)), isFalse, reason: 'the title is clear of the corner');
    // What the room costs the menus, in the frame's px: the frame's height,
    // less the title bar the old screen keeps in it (m12 bug 1107f rule C's
    // height cost). The frame starts at the top and the gate gives its
    // screens no bar of their own (fstart), so no inset is taken twice. A size
    // inside the frame is frame px; only its rect is drawn at the frame's
    // scale.
    expect(tester.getSize(find.byType(Scrollable).first).height, 540 - kToolbarHeight);

    // The join screen, whose title ran into the bar's labels too.
    await tester.tap(find.byKey(const Key('random-easy')));
    await untilShown(tester, find.byType(party.JoinScreen), 'The join screen');
    await settle(tester);
    expectRoomClearOfTheCorner(tester, party.JoinScreen);

    await tester.runAsync(host.dispose);
  });

  testWidgets('the title bar back arrow is in the clear and pops to the picker, with the host still on', (
    tester,
  ) async {
    await pumpHostApp(tester);
    final host = await enterHostMode(tester);
    await tester.tap(find.byKey(const Key('pickShapeRace')));
    await untilShown(tester, find.byType(party.ShapeRaceScreen), 'The Shape Race screen');
    await settle(tester);

    final back = find.descendant(
      of: find.byType(party.ShapeRaceScreen),
      matching: find.byKey(const Key('hostTitleBarBack')),
    );
    expect(back, findsOneWidget);
    expect(cornerOf(tester).overlaps(tester.getRect(back)), isFalse, reason: 'the arrow is not under the corner');
    await tester.tap(back);
    await settle(tester);
    expect(find.byType(party.ShapeRaceScreen), findsNothing);
    expect(find.byKey(const Key('pickShapeRace')), findsOneWidget);
    expect(host.live, isTrue, reason: 'a back arrow goes up the games, it does not stop the host');

    await tester.runAsync(host.dispose);
  });

  testWidgets('"Show on this device" loses the picker\'s back arrow too', (tester) async {
    await pumpHostApp(tester);
    final host = await enterHostMode(tester, choice: HostChoice.onDevice, gameList: false);
    // The frame starts at the top here too, and the first route (the lobby since startseq 4a) is the route with
    // nothing to go back to (rule D): its header stays, its arrow does not. The picker above it has the arrow.
    final lobbyBar = titleBarOf(party.NightLobbyScreen);
    expect(tester.getRect(lobbyBar).top, closeTo(0, 1e-6));
    expect(
      find.descendant(of: find.byType(party.NightLobbyScreen), matching: find.byKey(const Key('hostTitleBarBack'))),
      findsNothing,
    );
    await openGameList(tester);
    expect(tester.getRect(titleBarOf(party.GamesScreen)).top, closeTo(0, 1e-6));
    expect(
      find.descendant(of: find.byType(party.GamesScreen), matching: find.byKey(const Key('hostTitleBarBack'))),
      findsOneWidget,
    );
    await tester.runAsync(host.dispose);
  });

  testWidgets('the menus still on the old screen leave their 24 round the body inside the frame', (tester) async {
    await pumpHostApp(tester);
    final host = await enterHostMode(tester);
    // The picker is a frame screen now and uses none of the old menu's
    // padding (S8p); the rule stays for the lists still on HostScreen.
    expect(find.descendant(of: find.byType(party.GamesScreen), matching: find.byType(ListView)), findsNothing);

    await tester.tap(find.byKey(const Key('pickShapeRace')));
    await untilShown(tester, find.byType(party.ShapeRaceScreen), 'The Shape Race screen');
    await settle(tester);
    final levels = tester.widget<ListView>(
      find.descendant(of: find.byType(party.ShapeRaceScreen), matching: find.byType(ListView)),
    );
    // Inside the frame no bar is above the list, so the menu trims nothing at
    // its top (hostMenuPadding: 12 only where `hostBarHeightProvider` is not
    // zero). The gate's strip is the bar's room (fstart).
    expect(levels.padding, const EdgeInsets.all(party.hostMenuPaddingPx));

    await tester.runAsync(host.dispose);
  });

  testWidgets('the round fills the frame from the top', (tester) async {
    await pumpHostApp(tester);
    final host = await soloRound(tester);

    // Only the menus have a title bar; the round is the frame's whole picture
    // (M16 phonehost2 wph), which starts at the top, so the board keeps every
    // pixel the host's frame has (m12 §5).
    expect(find.byKey(const Key('hostTitleBar')), findsNothing);
    expectRect(tester, find.byType(party.PuzzleScreen), const Rect.fromLTRB(0, 0, 852, 393));
    expectRect(tester, find.byType(PuzzlePlayView), const Rect.fromLTRB(0, 0, 852, 393));

    await tester.runAsync(host.dispose);
  });

  testWidgets('the hosted menus show no focus ring, and a thumb does not start one', (tester) async {
    await pumpHostApp(tester);
    final host = await enterHostMode(tester);

    // Rule A on this phone: Shape Race's card has the focus, as the remote
    // expects, but no thumb put it there, so no ring shows (bug 1107f).
    expect(lit(tester, 'pickShapeRace'), isFalse);

    // A thumb on the card starts no ring either, and lifting it presses
    // nothing.
    final card = tester.getCenter(find.byKey(const Key('pickShapeRace')));
    final finger = await tester.startGesture(card);
    await tester.pump(kPressTimeout);
    await tester.pump();
    expect(lit(tester, 'pickShapeRace'), isFalse);

    await finger.cancel();
    await tester.pump();
    expect(lit(tester, 'pickShapeRace'), isFalse);
    expect(find.byType(party.ShapeRaceScreen), findsNothing);

    await tester.runAsync(host.dispose);
  });
}
