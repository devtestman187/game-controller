import 'dart:math';

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_pick_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/ui/rally_game_screen.dart';
import 'package:party_host/testing.dart';

import 'support/all_looks.dart';
import 'support/host_harness.dart';
import 'support/night_harness.dart';
import 'support/readability_probe.dart';
import 'support/toy_fonts.dart';

/// A scoreboard that waits as long as the pacing allows, so only a tap starts round 2.
const _slowScoreboard = NightPacing(
  setup: Duration(milliseconds: 1),
  howTo: NightPacing.minHowTo,
  results: Duration(milliseconds: 1),
  scoreboard: Duration(seconds: 9),
);

/// A pool that names Wind-Up Rally, which is what shows the rally's rows.
const _rallyPool = {'windUpRally'};

const _settingsId = 'nightSettings';
const _backId = 'nightGameSettingsBack';
const _settingsButton = Key(_settingsId);
const _backButton = Key(_backId);

/// The six pad buttons a player has.
const _padButtons = [
  GamepadButton.dpadDown,
  GamepadButton.dpadUp,
  GamepadButton.dpadLeft,
  GamepadButton.dpadRight,
  GamepadButton.a,
  GamepadButton.b,
];

/// Mounts the home screen at [look], starts a night with [settings], records round 1 and pushes the scoreboard on top.
Future<FakeHostService> _openScoreboard(
  WidgetTester tester,
  HostLook look,
  NightSettings settings, {
  Size size = const Size(960, 540),
  bool framed = false,
}) async {
  final fake = await pumpHostLook(
    tester,
    look,
    screen: const StubHome(),
    size: size,
    framed: framed,
    overrides: [
      nightPacingProvider.overrideWithValue(_slowScoreboard),
      nightRandomProvider.overrideWithValue(Random(1)),
      rallyOfferedProvider.overrideWithValue(true),
    ],
  );
  final container = appContainer(tester);
  container.read(nightSettingsProvider.notifier).update(settings);
  container.read(partyNightProvider.notifier)
    ..start(length: NightLength.three, awards: threeAwards)
    ..recordRound(roundResult(points: {'p1': 5}, winners: {'p1'}));
  Navigator.of(tester.element(find.byType(StubHome)))
      .push(MaterialPageRoute<void>(builder: (_) => const NightScoreboardScreen()));
  await tester.pumpAndSettle();
  await neutral(tester, fake, ['p1']);
  return fake;
}

Future<void> _focus(WidgetTester tester, String id) async {
  Focus.of(tester.element(focusText(id))).requestFocus();
  await tester.pump();
}

/// The remote's OK on whatever holds the focus.
Future<void> _ok(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.select);
  await navigated(tester);
}

/// The settings list's own scrollable.
Finder _list() =>
    find.descendant(of: find.byKey(const Key('nightGameSettingsList')), matching: find.byType(Scrollable));

NightSettings _settings(WidgetTester tester) => appContainer(tester).read(nightSettingsProvider);

Future<void> _openGameSettings(WidgetTester tester) async {
  await _focus(tester, _settingsId);
  await _ok(tester);
}

void main() {
  setUpAll(loadLookFonts);

  testWidgets('the between-games footer has a Settings button, whoever picks the next game', (tester) async {
    for (final picker in [NightPicker.host, NightPicker.shuffle]) {
      await forEachLook(tester, (look) async {
        await _openScoreboard(tester, look, NightSettings(picker: picker, pool: _rallyPool));
        expect(find.byKey(_settingsButton), findsOneWidget, reason: '$picker/${look.name}');
        expect(tester.widget<HostButton>(find.byKey(_settingsButton)).label, 'Settings');
        expect(tester.takeException(), isNull, reason: 'the footer fits with the new button');
      });
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('a pad\'s directions and A never reach the Settings button', (tester) async {
    final fake = await _openScoreboard(
      tester,
      HostLook.tv,
      const NightSettings(picker: NightPicker.host, pool: _rallyPool),
    );
    for (final start in ['nightShapeRace', 'nightBumper']) {
      for (final button in _padButtons.take(4)) {
        Focus.of(tester.element(focusText(start))).requestFocus();
        await tester.pump();
        await press(tester, fake, 'p1', button);
        expect(focused(tester, 'nightSettings'), isFalse, reason: '${button.name} from $start must skip Settings');
      }
    }
    // Even with the focus put on it, the pad's A does not open the screen.
    Focus.of(tester.element(focusText('nightSettings'))).requestFocus();
    await tester.pump();
    await press(tester, fake, 'p1', GamepadButton.a);
    await navigated(tester);
    expect(find.text('Game settings'), findsNothing, reason: 'the pad\'s A cannot open the settings');
    expect(find.byType(NightScoreboardScreen), findsOneWidget);
  });

  testWidgets('the remote opens Game settings, with the rows and a Back button', (tester) async {
    await _openScoreboard(tester, HostLook.tv, const NightSettings(picker: NightPicker.host, pool: _rallyPool));
    await _openGameSettings(tester);
    expect(find.text('Game settings'), findsOneWidget, reason: 'the screen\'s title');
    expect(find.byKey(const Key('setupRallyLaps-3')), findsOneWidget, reason: 'the rally\'s laps row');
    await tester.scrollUntilVisible(find.byKey(const Key('setupEasiest-easy')), 300, scrollable: _list());
    expect(find.byKey(const Key('setupEasiest-easy')), findsOneWidget, reason: 'the easiest row');
    expect(tester.widget<HostButton>(find.byKey(_backButton)).label, 'Back');
    // What does not belong here.
    expect(find.byKey(const Key('setupNightType-cityRush')), findsNothing, reason: 'City Rush shapes the night');
    expect(find.byKey(const Key('setupLength-three')), findsNothing, reason: 'the length shapes the night');
    expect(find.byKey(const Key('setupKids')), findsNothing, reason: 'no Kids preset');
    expect(find.byKey(const Key('setupPicker-vote')), findsNothing, reason: 'who picks shapes the night');
    expect(find.byKey(const Key('setupGame-bumperRound')), findsNothing, reason: 'the games list shapes the night');
    await _focus(tester, _backId);
    await _ok(tester);
    expect(find.text('Game settings'), findsNothing, reason: 'Back leaves the screen');
    expect(find.byType(NightScoreboardScreen), findsOneWidget);
  });

  testWidgets('on the Game settings screen pad A, B and directions do nothing', (tester) async {
    final fake = await _openScoreboard(
      tester,
      HostLook.tv,
      const NightSettings(picker: NightPicker.host, pool: _rallyPool),
    );
    await _openGameSettings(tester);
    await _focus(tester, 'setupRallyLaps-3');
    for (final button in _padButtons) {
      await press(tester, fake, 'p1', button);
      await navigated(tester);
      expect(find.text('Game settings'), findsOneWidget, reason: '${button.name} must not leave the screen');
      expect(focused(tester, 'setupRallyLaps-3'), isTrue, reason: '${button.name} must not move the focus');
      expect(_settings(tester).rallyLaps, 5, reason: '${button.name} must not change a row');
    }
  });

  testWidgets('the remote changes Laps between games and the next round\'s screen gets it', (tester) async {
    await _openScoreboard(tester, HostLook.tv, const NightSettings(picker: NightPicker.shuffle, pool: _rallyPool));
    expect(_settings(tester).rallyLaps, 5, reason: 'the default');
    await _openGameSettings(tester);
    await _focus(tester, 'setupRallyLaps-3');
    await _ok(tester);
    expect(_settings(tester).rallyLaps, 3, reason: 'the row saves through the settings notifier');
    await _focus(tester, _backId);
    await _ok(tester);

    await tapVisible(tester, find.byKey(const Key('nightStartNow')));
    await tester.pumpAndSettle();
    expect(find.byType(RallyGameScreen), findsOneWidget, reason: 'the picked game is the rally');
    expect(tester.widget<RallyGameScreen>(find.byType(RallyGameScreen)).laps, 3, reason: 'the next round reads it');
  });

  testWidgets('on the TV the Game settings screen passes the readability probe', (tester) async {
    const tv = Size(1920, 1080);
    // The screen alone, as the setup screen's probe has it: under a route the scoreboard's texts would be measured too.
    await pumpHostLook(
      tester,
      HostLook.tv,
      screen: const NightGameSettingsScreen(),
      size: tv,
      framed: true,
      overrides: [rallyOfferedProvider.overrideWithValue(true)],
    );
    appContainer(tester)
        .read(nightSettingsProvider.notifier)
        .update(const NightSettings(picker: NightPicker.host, pool: _rallyPool));
    await tester.pumpAndSettle();
    expect(find.text('Game settings'), findsOneWidget);
    // The list scrolls, so a row at its edge is cut by the viewport by design: size, lines and a known font are checked
    // for every text at every scroll position; clipping and overlap for the title and Back, which never scroll.
    final failing = <String>[];
    for (var screen = 0; screen < 3; screen++) {
      final rows = probeReadability(tester, screen: 'gameSettings$screen', size: '1920x1080');
      expect(rows, isNotEmpty);
      for (final r in rows) {
        final small = r.fontUnknown || r.px < r.floor - 0.01 || r.lines > maxLines;
        final chrome = r.text == 'Game settings' || r.text == 'Back';
        if (small || (screen == 0 && chrome && !r.passes)) failing.add('${r.key}: ${r.failure}');
      }
      await tester.drag(_list(), const Offset(0, -600));
      await tester.pumpAndSettle();
    }
    expect(failing, isEmpty, reason: 'every text reaches its floor, at most 2 lines, the title and Back are whole');
  });
}
