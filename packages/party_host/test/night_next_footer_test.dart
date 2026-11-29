import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/night_flow.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_pick_provider.dart';
import 'package:party_host/src/night/night_settings.dart';

import 'support/all_looks.dart';
import 'support/host_harness.dart';
import 'support/night_harness.dart';

/// A scoreboard that waits as long as the pacing allows, so only the "Start now" tap starts round 2.
const _slowScoreboard = NightPacing(
  setup: Duration(milliseconds: 1),
  howTo: NightPacing.minHowTo,
  results: Duration(milliseconds: 1),
  scoreboard: Duration(seconds: 9),
);

Future<void> _openScoreboard(
  WidgetTester tester,
  HostLook look,
  NightSettings settings, {
  Size size = const Size(960, 540),
}) async {
  await pumpHostLook(
    tester,
    look,
    screen: const StubHome(),
    size: size,
    overrides: [
      nightPacingProvider.overrideWithValue(_slowScoreboard),
      nightRandomProvider.overrideWithValue(Random(1)),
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
}

const _bumperOnly = {'bumperRound'};
const _frames = [Size(960, 540), Size(800, 360)];

void main() {
  test('the Next line leaves the reason out when there is none', () {
    expect(NightText.nextGame('Shape Race', 'an easy start'), 'Next: Shape Race, an easy start');
    expect(NightText.nextGame('Shape Race', null), 'Next: Shape Race');
  });

  for (final size in _frames) {
    testWidgets('director picks: the two game buttons give way to Next: and Start now, $size', (tester) async {
      await forEachLook(tester, (look) async {
        await _openScoreboard(tester, look, const NightSettings(pool: _bumperOnly), size: size);
        expect(find.byKey(const Key('nightShapeRace')), findsNothing);
        expect(find.byKey(const Key('nightBumper')), findsNothing);
        final text = tester.widget<Text>(find.byKey(const Key('nightNextText'))).data!;
        expect(text, startsWith('Next: Bumper Round, '), reason: 'the director always gives its reason');
        expect(tester.widget<HostButton>(find.byKey(const Key('nightStartNow'))).label, 'Start now');
        expect(tester.takeException(), isNull);

        await tapVisible(tester, find.byKey(const Key('nightStartNow')));
        await tester.pumpAndSettle();
        expect(find.byType(GameScreen), findsOneWidget, reason: 'the picked game opens');
        final flow = appContainer(tester).read(nightFlowControllerProvider)!;
        expect(flow.flow.round, 2);
        expect(flow.flow.stage, NightStage.round);
      });
    });
  }

  testWidgets('shuffle shows the game with no reason', (tester) async {
    await forEachLook(tester, (look) async {
      await _openScoreboard(tester, look, const NightSettings(picker: NightPicker.shuffle, pool: _bumperOnly));
      expect(tester.widget<Text>(find.byKey(const Key('nightNextText'))).data, 'Next: Bumper Round');
      expect(find.byKey(const Key('nightShapeRace')), findsNothing);
    });
  });

  testWidgets('vote: the two buttons are gone and Start now opens the game the vote settles on', (tester) async {
    await forEachLook(tester, (look) async {
      await _openScoreboard(tester, look, const NightSettings(picker: NightPicker.vote, pool: _bumperOnly));
      expect(find.byKey(const Key('nightShapeRace')), findsNothing);
      expect(find.byKey(const Key('nightBumper')), findsNothing);
      expect(find.byKey(const Key('nightNextText')), findsNothing, reason: 'no vote result yet, so no game to name');
      expect(find.byKey(const Key('nightStartNow')), findsOneWidget);

      await tapVisible(tester, find.byKey(const Key('nightStartNow')));
      await tester.pumpAndSettle();
      expect(find.byType(GameScreen), findsOneWidget);
      expect(appContainer(tester).read(nightPickProvider)?.round, 2);
    });
  });

  testWidgets('host picks: the two game buttons stay and there is no Start now', (tester) async {
    await forEachLook(tester, (look) async {
      await _openScoreboard(tester, look, const NightSettings(picker: NightPicker.host));
      expect(find.byKey(const Key('nightShapeRace')), findsOneWidget);
      expect(find.byKey(const Key('nightBumper')), findsOneWidget);
      expect(find.byKey(const Key('nightStartNow')), findsNothing);
      expect(find.byKey(const Key('nightNextText')), findsNothing);
    });
  });
}
