import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/night_flow.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_pick_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/night_vote.dart';
import 'package:protocol/protocol.dart';

import 'city_rig.dart';

/// The card the first two phones vote for in every test; the third phone votes for card 0 or never votes.
const _winningCard = 1;

/// How long the phones' votes get to reach the host on the fake clock, in s (under the 5 s vote); the wait fails after.
const _arriveS = 2;

/// A test on a host with three remote phones and the vote as picker, at the start card of a City Rush night. The
/// host is closed however the test ends.
void _voteTest(String description, Future<void> Function(CityRig rig, WidgetTester tester) body) {
  testWidgets(description, (tester) async {
    final rig = await CityRig.open(tester, remotePhones: 3, localPlayer: false, picker: NightPicker.vote);
    try {
      await body(rig, tester);
    } finally {
      await rig.t.close();
    }
  });
}

/// Opens the vote of [round] and waits until every phone was offered it. The run is awaited at the end of the test so
/// nothing outlives the container.
Future<({Future<void> run})> _runVote(CityRig rig, int round) async {
  final run = rig.container.read(nightVoteProvider.notifier).run(round);
  await rig.t.until(() => rig.t.phones.every((p) => p.offers.isNotEmpty && p.offers.last.round == round));
  return (run: run);
}

/// Phones 1 and 2 vote for [_winningCard]; phone 3 votes for card 0 when [thirdVotes], else never. Returns once the
/// host received every vote (the vote round is subscribed to the same stream before this listener, so it has stored
/// them by then); a vote that never arrives fails the wait after its limit.
Future<void> _vote(CityRig rig, {required bool thirdVotes}) async {
  final voters = [rig.t.phones[0], rig.t.phones[1], if (thirdVotes) rig.t.phones[2]];
  final received = <String>{};
  final sub = rig.t.server.messages.listen((m) {
    if (m.message is ChoicePickMessage) received.add(m.controllerId);
  });
  try {
    rig.t.phones[0].vote(_winningCard);
    rig.t.phones[1].vote(_winningCard);
    if (thirdVotes) rig.t.phones[2].vote(0);
    await rig.t.until(() => voters.every((p) => received.contains(p.id)), limit: const Duration(seconds: _arriveS));
  } finally {
    // Not awaited: awaiting the cancel of a socket stream never completes in the test's fake zone.
    unawaited(sub.cancel());
  }
}

void _expectCounted(CityRig rig, int round) {
  final offered = rig.container.read(nightVoteProvider)!.offered;
  final result = rig.container.read(nightVoteProvider.notifier).takeResult(round)!;
  expect(result.votes, 2, reason: 'the two phones that voted for the card are counted, over the wire');
  expect(result.byChance, isFalse, reason: 'two votes against one or none is no tie');
  expect(result.variant.id, offered[_winningCard].id);
  expect(rig.container.read(nightPickProvider.notifier).pickFor(round)!.variant.id, offered[_winningCard].id);
}

void main() {
  _voteTest('Start now at the start card closes the vote with the phones votes counted', (rig, tester) async {
    final flow = rig.container.read(nightFlowControllerProvider)!..begin();
    expect(flow.flow.stage, NightStage.setup);
    final run = (await _runVote(rig, 1)).run;
    await _vote(rig, thirdVotes: true);

    flow.startNow();

    expect(flow.flow.stage, NightStage.round, reason: 'the start card goes through round 1 how-to card at once');
    expect(flow.flow.round, 1);
    expect(flow.events.whereType<NightHowTo>().map((e) => e.round), [1]);
    _expectCounted(rig, 1);
    await run;
    expect(tester.takeException(), isNull);
  });

  _voteTest('Start now at the how-to card starts the round and a phone that never voted does not block it', (
    rig,
    tester,
  ) async {
    final flow = rig.container.read(nightFlowControllerProvider)!..begin();
    // The vote runs on the start card; Next closes it and shows the how-to card, which fixes the round's game.
    final run = (await _runVote(rig, 1)).run;
    await _vote(rig, thirdVotes: false);
    flow.next();
    expect(flow.flow.stage, NightStage.howTo);

    flow.startNow();

    expect(flow.flow.stage, NightStage.round);
    expect(flow.flow.round, 1);
    _expectCounted(rig, 1);
    await run;
    expect(tester.takeException(), isNull);
  });

  _voteTest('Start now at a City scoreboard starts the next round with the phones votes counted', (rig, tester) async {
    final flow = rig.container.read(nightFlowControllerProvider)!..startNow();
    rig.container.read(partyNightProvider.notifier).recordRound(rig.solo(_points(rig)));
    flow
      ..roundEnded()
      ..next();
    expect(flow.flow.stage, NightStage.scoreboard);
    final run = (await _runVote(rig, 2)).run;
    await _vote(rig, thirdVotes: true);

    flow.startNow();

    expect(flow.flow.stage, NightStage.round, reason: 'the scoreboard goes through round 2 how-to card at once');
    expect(flow.flow.round, 2);
    _expectCounted(rig, 2);
    await run;
    expect(tester.takeException(), isNull);
  });

  testWidgets('Next at a City scoreboard starts the stop and Start now does nothing while it runs', (tester) async {
    final rig = await CityRig.open(tester, remotePhones: 3, localPlayer: false, picker: NightPicker.vote);
    try {
      final flow = rig.container.read(nightFlowControllerProvider)!..startNow();
      rig.container.read(partyNightProvider.notifier).recordRound(rig.solo(_points(rig)));
      flow
        ..roundEnded()
        ..next()
        ..next();
      await rig.t.until(() => flow.isStopActive);

      flow.startNow();

      expect(flow.flow.stage, NightStage.scoreboard, reason: 'a running stop is not skipped by Start now');
      expect(flow.isStopActive, isTrue);
      expect(tester.takeException(), isNull);
    } finally {
      await rig.t.close();
    }
  });
}

/// A solo round's points: the phones in order, 3 down to 1.
Map<String, int> _points(CityRig rig) => {
  for (final id in rig.phoneIds) id: rig.phoneIds.length - rig.phoneIds.indexOf(id),
};
