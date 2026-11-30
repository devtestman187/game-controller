import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/testing.dart';

import 'support/all_looks.dart';
import 'support/night_harness.dart';
import 'support/toy_fonts.dart';

/// A timer that never fires: the test steps the night by hand with next() and startNow().
final class _NoTimer implements Timer {
  @override
  void cancel() {}

  @override
  bool get isActive => false;

  @override
  int get tick => 0;
}

Timer _noSchedule(Duration after, void Function() fire) => _NoTimer();

/// A City Rush night has five games; the beat is on the last one.
const _cityRounds = 5;

/// The three phones of the night, and one round's points.
const _ids = ['p1', 'p2', 'p3'];
const _points = {'p1': 9, 'p2': 5, 'p3': 2};

final _cityRush = const NightSettings(length: NightLength.five, cityRush: true);

const _beatKey = Key('lastRoundBeat');

void main() {
  setUpAll(loadLookFonts);

  for (final look in HostLook.values) {
    group('Escape under the last round beat, $look', () {
      /// The scoreboard of a City Rush night with [_cityRounds] - 1 games recorded, the controller waiting by hand.
      Future<ProviderContainer> pumpNight(WidgetTester tester) async {
        final fake = await pumpHostLook(
          tester,
          look,
          screen: const NightScoreboardScreen(),
          overrides: [nightScheduleProvider.overrideWithValue(_noSchedule)],
        );
        fake.removeController('p1');
        fake.removeController('p2');
        var state = fake.state;
        for (var i = 0; i < _ids.length; i++) {
          state = withController(state, phoneInfo(_ids[i], i + 1));
        }
        fake.state = state;
        fake.emit();
        await tester.pumpAndSettle();
        final container = appContainer(tester);
        container.read(nightSettingsProvider.notifier).update(_cityRush);
        final night = container.read(partyNightProvider.notifier)..start(length: _cityRush.length, awards: threeAwards);
        for (var i = 0; i < _cityRounds - 1; i++) {
          night.recordRound(roundResult(points: _points, winners: {'p1'}));
        }
        await tester.pumpAndSettle();
        return container;
      }

      testWidgets('with the beat up, Escape neither opens the end-night dialog nor leaves the beat', (tester) async {
        final container = await pumpNight(tester);
        container.read(nightFlowControllerProvider)!
          ..stopHook = null
          ..next();
        await tester.pumpAndSettle();
        expect(find.byKey(_beatKey), findsOneWidget, reason: 'the last round beat is up');

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.byType(NightLeaveDialog), findsNothing, reason: 'no "End the party night?" under the beat');
        expect(find.byType(NightScoreboardScreen), findsOneWidget, reason: 'the scoreboard is still shown');
        expect(find.byKey(_beatKey), findsOneWidget, reason: 'Escape does not dismiss the beat');
      });

      testWidgets('once the beat clears, Escape opens the end-night dialog as before', (tester) async {
        final container = await pumpNight(tester);
        final flow = container.read(nightFlowControllerProvider)!
          ..stopHook = null
          ..next();
        await tester.pumpAndSettle();
        flow.startNow();
        await tester.pumpAndSettle();
        expect(find.byKey(_beatKey), findsNothing, reason: 'the beat cleared when the round started');

        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.byType(NightLeaveDialog), findsOneWidget, reason: 'Escape asks to end the night again');
      });
    });
  }
}
