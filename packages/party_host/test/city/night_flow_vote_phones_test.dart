import 'package:flutter/widgets.dart' show Key, SizedBox, Text;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/gate_round.dart' show gateRivals;
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/night_vote.dart';

import '../support/toy_fonts.dart';
import '../systest/maphome_tv_support.dart';
import '../systest/systest_support.dart' show systestWidgets;

/// A real City Rush night, with no test calling the vote by hand: the night's flow opens the vote of the next game as
/// the scoreboard begins, the phones are offered it while the map home shows (before the stop starts), and the vote
/// settles by its own 5 s timer while the stop runs. Words and numbers are written out from the spec.

void main() {
  setUpAll(loadLookFonts);
  setUpAll(loadMaterialIcons);

  systestWidgets('the flow opens the next vote for the phones as the scoreboard begins, with no manual run', (
    tester,
  ) async {
    final rig = await openTv(tester, 4, picker: NightPicker.vote, overrides: gameScreenOverrides());
    rig.container
        .read(nightSettingsProvider.notifier)
        .update(
          const NightSettings(
            picker: NightPicker.vote,
            length: NightLength.five,
            cityRush: true,
            pool: {'bumperRound'},
          ),
        );
    rig.container.read(nightVoteProvider.notifier).cancel();
    expect(rig.container.read(nightVoteProvider), isNull, reason: 'no vote before the first scoreboard');

    for (var game = 1; game <= 3; game++) {
      await playGame(rig, game);
      await rig.finishStop(game, picks: everyoneSaves(rig));
    }

    // Game 4: at its scoreboard (the map home shows, the stop has not started) the vote for game 5 is open on the phones.
    var checked = false;
    await rig.play(
      rig.solo({for (final (i, id) in rig.seats.indexed) id: rig.seats.length - i}),
      atMapHome: () async {
        if (rig.container.read(nightFlowControllerProvider)!.flow.stage != NightStage.scoreboard) return;
        checked = true;
        final vote = rig.container.read(nightVoteProvider);
        expect(vote, isNotNull, reason: 'the scoreboard of game 4 opened a vote');
        expect(vote!.round, 5, reason: 'the vote picks game 5');
        expect(vote.isOpen, isTrue);
        expect(vote.secondsLeft, 5);
        await rig.t.until(() => rig.t.phones.every((p) => p.offers.any((o) => o.round == 5)));
        expect(rig.container.read(nightVoteProvider)!.isOpen, isTrue, reason: 'offered while the vote was open');
        await tester.pump();
        expect(find.byKey(const Key('mapHomeHeader')), findsOneWidget);
        expect(tester.widget<Text>(find.byKey(const Key('mapHomeHeaderLine'))).data, 'Last game!');
      },
    );
    expect(checked, isTrue, reason: 'the scoreboard of game 4 was reached');
    final stop = rig.container.read(cityStopProvider)!.controller;
    if (stop.isGatePick) await rig.gatePick(rig.seats.first, gateRivals(rig.night, rig.seats.first).first);

    // The stop runs on; the vote runs out by its own timer and its result stays for game 5.
    await rig.finishStop(4, picks: everyoneSaves(rig));
    final settled = rig.container.read(nightVoteProvider)!;
    expect(settled.round, 5);
    expect(settled.isOpen, isFalse);
    expect(settled.result, isNotNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
