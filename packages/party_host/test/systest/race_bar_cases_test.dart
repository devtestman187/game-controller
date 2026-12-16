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

import '../support/all_looks.dart';
import '../support/host_harness.dart';
import '../support/night_harness.dart';
import '../support/toy_fonts.dart';
import 'systest_support.dart';

/// Race bar S5c, the system cases W8 and W9 (docs/test/system-test-plan.md).
const _bar = ValueKey('phone-race-bar');

/// A scoreboard that waits as long as the pacing allows, so only a tap starts round 2.
const _slowScoreboard = NightPacing(
  setup: Duration(milliseconds: 1),
  howTo: NightPacing.minHowTo,
  results: Duration(milliseconds: 1),
  scoreboard: Duration(seconds: 9),
);

const _rallyPool = {'windUpRally'};

/// The messages the phone HUD shows now: its toast stack's entries.
int _messages(WidgetTester tester) => find
    .byWidgetPredicate((w) {
      final key = w.key;
      return key is ValueKey<String> && key.value.startsWith('toast-');
    }, skipOffstage: false)
    .evaluate()
    .length;

void main() {
  setUpAll(loadLookFonts);

  systestWidgets('W8 a Rally race on a phone shows the bar and at most one message, and nothing on the results', (
    tester,
  ) async {
    await pumpHost(
      tester,
      screen: const RallyGameScreen(laps: 3, timerScale: 0.02),
      size: const Size(844, 390),
      overrides: [
        ownPlayerIdProvider.overrideWithValue('p1'),
        wholeMatchProvider.overrideWithValue(false),
        hostPadProvider.overrideWithValue((
          pxPerMm: 6.0,
          rects: (Size box) => [
            Rect.fromLTWH(24, 56, 150, box.height - 80),
            Rect.fromLTWH(box.width - 174, 56, 150, box.height - 80),
          ],
          hudRects: (Size box) => [Rect.fromLTWH(box.width - 200, 0, 200, 40)],
        )),
      ],
    );
    await tester.tap(find.byKey(const Key('rallyStart')));
    var mostMessages = 0;
    var barFrames = 0;
    for (var i = 0; i < 260 && find.byKey(const Key('rallyResults')).evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      mostMessages = max(mostMessages, _messages(tester));
      if (find.byKey(_bar).evaluate().isNotEmpty) barFrames++;
    }
    expect(find.byKey(const Key('rallyResults')), findsOneWidget, reason: 'the race ended on its results card');
    expect(barFrames, greaterThan(10), reason: 'the bar was up while the race ran');
    expect(mostMessages, lessThanOrEqualTo(1), reason: 'never more than one message under the bar');
    expect(find.byKey(_bar, skipOffstage: false), findsNothing, reason: 'nothing of the HUD on the results');
    expect(_messages(tester), 0, reason: 'no message on the results');
    expect(find.byKey(const ValueKey('phone-minimap'), skipOffstage: false), findsNothing);
  });

  systestWidgets(
    'W9 Laps changed from the TV Settings screen between games reach the next Rally race; a pad cannot open it',
    (tester) async {
      final fake = await pumpHostLook(
        tester,
        HostLook.tv,
        screen: const StubHome(),
        overrides: [
          nightPacingProvider.overrideWithValue(_slowScoreboard),
          nightRandomProvider.overrideWithValue(Random(1)),
          rallyOfferedProvider.overrideWithValue(true),
        ],
      );
      final container = appContainer(tester);
      container
          .read(nightSettingsProvider.notifier)
          .update(const NightSettings(picker: NightPicker.shuffle, pool: _rallyPool));
      container.read(partyNightProvider.notifier)
        ..start(length: NightLength.three, awards: threeAwards)
        ..recordRound(roundResult(points: {'p1': 5}, winners: {'p1'}));
      Navigator.of(tester.element(find.byType(StubHome)))
          .push(MaterialPageRoute<void>(builder: (_) => const NightScoreboardScreen()));
      await tester.pumpAndSettle();
      await neutral(tester, fake, ['p1']);
      expect(container.read(nightSettingsProvider).rallyLaps, 5, reason: 'the default');

      // A player's pad: A on the Settings button does nothing.
      Focus.of(tester.element(focusText('nightSettings'))).requestFocus();
      await tester.pump();
      await press(tester, fake, 'p1', GamepadButton.a);
      await navigated(tester);
      expect(find.text('Game settings'), findsNothing, reason: 'a player pad cannot open the settings');

      // The remote can: OK on the button, then OK on 3 laps, then Back.
      Focus.of(tester.element(focusText('nightSettings'))).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await navigated(tester);
      expect(find.text('Game settings'), findsOneWidget, reason: 'the remote opens it');
      Focus.of(tester.element(focusText('setupRallyLaps-3'))).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await navigated(tester);
      expect(container.read(nightSettingsProvider).rallyLaps, 3, reason: 'saved through the night settings');
      Focus.of(tester.element(focusText('nightGameSettingsBack'))).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await navigated(tester);

      await tapVisible(tester, find.byKey(const Key('nightStartNow')));
      await tester.pumpAndSettle();
      final race = tester.widget<RallyGameScreen>(find.byType(RallyGameScreen));
      expect(race.laps, 3, reason: 'the next Rally race runs the 3 laps');
    },
  );
}
