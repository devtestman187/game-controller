import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/night_flow.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_pick_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/ui/map_home_way_on.dart';

import '../support/host_harness.dart';
import '../support/lobby_harness.dart';
import 'city_rig.dart';
import 'maphome_tv_support.dart';
import 'opening_support.dart';
import 'systest_support.dart';

/// S-transitions (docs/test/system-test-plan.md, startseq cases): the stripe wipe between main screens and the title
/// card.
final _stripes = find.byKey(const Key('toyWipeStripes'));

/// Taps the lobby's Other games button and pumps the frame that mounts the route (the wipe's clock starts at 0 there).
Future<void> _openOtherGames(WidgetTester tester) async {
  await pumpLobby(tester, saved: cityRushNight);
  expect(find.byKey(lobbyKey), findsOneWidget);
  await tapVisible(tester, find.byKey(lobbyOtherGamesKey));
  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('S-transitions: a wipe between main screens takes 0.5 s', (tester) async {
    await _openOtherGames(tester);
    expect(_stripes, findsNothing, reason: 'the wipe has not grown yet');

    await tester.pump(const Duration(milliseconds: 120));
    expect(_stripes, findsOneWidget, reason: '0.12 s: the stripes cover the old screen');
    expect(find.byType(GamesScreen), findsNothing, reason: '0.12 s: the Games screen is not shown yet');

    await tester.pump(const Duration(milliseconds: 250));
    expect(_stripes, findsOneWidget, reason: '0.37 s: the stripes are shrinking away');
    expect(find.byType(GamesScreen), findsOneWidget, reason: '0.37 s: the Games screen shows through');

    await tester.pump(const Duration(milliseconds: 520));
    expect(_stripes, findsNothing, reason: 'after 0.5 s the wipe is over');
    expect(find.byType(GamesScreen), findsOneWidget);
  });

  testWidgets('S-transitions: under reduced motion the wipe is a cut', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _openOtherGames(tester);

    await tester.pump();
    expect(find.byType(GamesScreen), findsOneWidget, reason: 'the Games screen shows after one frame');
    expect(_stripes, findsNothing, reason: 'no stripes under reduced motion');
  });

  systestWidgets('S-transitions: the title card shows at today\'s timing with no Ready gate', (tester) async {
    final rig = await openTv(tester, 3, picker: NightPicker.shuffle, overrides: gameScreenOverrides());
    rig.container
        .read(nightSettingsProvider.notifier)
        .update(
          const NightSettings(
            picker: NightPicker.shuffle,
            length: NightLength.five,
            cityRush: true,
            pool: {'bumperRound'},
          ),
        );
    final flow = rig.container.read(nightFlowControllerProvider)!;

    flow.startNow();
    rig.container
        .read(partyNightProvider.notifier)
        .recordRound(rig.solo({for (final (i, id) in rig.seats.indexed) id: 9 - i}));
    flow.roundEnded();
    flow.next();
    flow.next();
    await rig.t.until(() => flow.isStopActive);
    await rig.finishStop(1, picks: everyoneSaves(rig));
    await tester.pump();

    expect(flow.flow.stage, NightStage.howTo);
    expect(find.byKey(const Key('howToTitleCard')), findsOneWidget);
    expect(tester.widget<MapHomeWaitBar>(find.byType(MapHomeWaitBar)).wait, flow.pacing.howTo);
    expect(find.byKey(const Key('mapHomeStartGame')), findsOneWidget);
    expect(find.textContaining(RegExp('ready', caseSensitive: false)), findsNothing, reason: 'no Ready gate');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
