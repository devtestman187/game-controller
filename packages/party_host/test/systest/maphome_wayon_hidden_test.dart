import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart' show NightPicker;
import 'package:party_host/src/night/night_vote.dart';

import 'maphome_tv_support.dart';
import 'systest_support.dart';

// The way on (Start game N, or the host's two game buttons) stays hidden while a stop or a vote runs with the map home as
// the top route (map_home_way_on.dart, mapHomeWaysOn). The night-picks case of the stop is also in maphome_flow_test (MH7).

/// Whether any way on is on screen.
bool _anyWayOn() =>
    key('mapHomeStartGame').evaluate().isNotEmpty ||
    key('nightShapeRace').evaluate().isNotEmpty ||
    key('nightBumper').evaluate().isNotEmpty;

void main() {
  systestWidgets('MH16: with the host picking, the game buttons wait for the stop to end', (tester) async {
    final rig = await openTv(tester, 3, overrides: gameScreenOverrides());
    final flow = rig.container.read(nightFlowControllerProvider)!;
    await rig.play(rig.solo({for (final (i, id) in rig.seats.indexed) id: 9 - i}));
    await tester.pump(const Duration(milliseconds: 300));
    expect(key('nightMapHome'), findsOneWidget);
    expect(rig.container.read(cityStopProvider), isNotNull, reason: 'the stop runs');
    expect(_anyWayOn(), isFalse, reason: 'no game button while the stop runs: a pick would skip it');

    await rig.finishStop(1, picks: everyoneSaves(rig));
    await tester.pump(const Duration(milliseconds: 300));
    expect(flow.flow.stage, NightStage.howTo);
    expect(key('nightBumper'), findsOneWidget, reason: 'the buttons come with the how-to card');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  systestWidgets('MH16: with the vote as picker, no Start game N shows while the vote runs', (tester) async {
    final rig = await openTv(tester, 3, picker: NightPicker.vote, overrides: gameScreenOverrides());
    final votes = rig.container.read(nightVoteProvider.notifier)..cancel();
    final flow = rig.container.read(nightFlowControllerProvider)!;
    flow.startNow();
    rig.container
        .read(partyNightProvider.notifier)
        .recordRound(rig.solo({for (final (i, id) in rig.seats.indexed) id: 9 - i}));
    flow
      ..roundEnded()
      ..next();
    expect(flow.flow.stage, NightStage.scoreboard);
    await tester.pump();
    expect(key('nightMapHome'), findsOneWidget);
    expect(_anyWayOn(), isFalse, reason: 'none before the vote');

    final run = votes.run(2);
    await rig.t.until(() => rig.t.phones.every((p) => p.offers.isNotEmpty && p.offers.last.round == 2));
    await tester.pump();
    expect(key('mapHomeVoteStrip'), findsOneWidget, reason: 'the vote is open');
    expect(_anyWayOn(), isFalse, reason: 'no way on while the vote runs');

    await rig.t.elapse(const Duration(seconds: 12));
    await run;
    await tester.pump();
    expect(_anyWayOn(), isFalse, reason: 'and none once it settled: the stop is still to run');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
