import 'dart:async';
import 'dart:math';

import 'package:connection/connection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_pick_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/night_vote.dart';

import 'support/fake_prefs.dart';
import 'support/host_harness.dart';
import 'support/night_harness.dart';

/// The seed of the night's random source in the tests.
const _seed = 1;

/// A vote round that never finishes by itself.
final class _FakeHandle implements VoteHandle {
  final _done = Completer<Map<String, ChoiceOutcome>>();

  @override
  Future<Map<String, ChoiceOutcome>> get done => _done.future;

  @override
  Map<String, ChoiceOutcome> closeNow() {
    if (!_done.isCompleted) _done.complete(const {});
    return const {};
  }

  @override
  void dispose() {}
}

/// The rounds the fake vote starter was asked to open.
final _askedRounds = <int>[];

/// A container with no widget at all: the night's flow, the vote and the pick are the whole app.
ProviderContainer _container(NightPicker picker) {
  _askedRounds.clear();
  final container = ProviderContainer(
    overrides: [
      prefsProvider.overrideWithValue(FakePrefs()),
      gamePlayersProvider.overrideWith(TestRoster.new),
      arenaMapLibraryProvider.overrideWith((ref) => testMaps()),
      nightRandomProvider.overrideWithValue(Random(_seed)),
      voteStarterProvider.overrideWithValue((setup, duration) {
        _askedRounds.add(setup.round);
        return _FakeHandle();
      }),
    ],
  );
  addTearDown(container.dispose);
  container.read(nightSettingsProvider.notifier).update(NightSettings(picker: picker));
  container.read(partyNightProvider.notifier).start(length: NightLength.three, awards: threeAwards);
  return container;
}

/// Plays a round to its scoreboard as the host does: it starts, it ends, the results pause runs out. Then the host
/// records the result, as the screen's Next does.
void _playRound(ProviderContainer container) {
  final controller = container.read(nightFlowControllerProvider)!;
  controller.startNow();
  controller.roundEnded();
  controller.next();
  container.read(partyNightProvider.notifier).recordRound(roundResult(points: {'p1': 5}, winners: {'p1'}));
}

void main() {
  test('the flow reaching round 1 scoreboard opens the vote for round 2 with no widget and no frame', () {
    final container = _container(NightPicker.vote);

    _playRound(container);

    expect(_askedRounds, [2], reason: 'one vote, for the next round');
    final state = container.read(nightVoteProvider);
    expect(state?.round, 2);
    expect(state?.isOpen, isTrue);
    expect(state?.secondsLeft, 5);
  });

  test('the flow reaching the last round scoreboard opens no vote and leaves no old one', () {
    final container = _container(NightPicker.vote);

    _playRound(container);
    _playRound(container);
    expect(_askedRounds, [2, 3], reason: 'round 3 gets its vote at round 2 scoreboard');
    _playRound(container);

    expect(_askedRounds, [2, 3], reason: 'no vote after the last round');
    expect(container.read(nightVoteProvider), isNull, reason: 'a settled vote does not stay');
  });

  test('with the director as picker the flow makes the next pick at the scoreboard and opens no vote', () {
    final container = _container(NightPicker.director);

    _playRound(container);

    expect(_askedRounds, isEmpty);
    expect(container.read(nightVoteProvider), isNull);
    expect(container.read(nightPickProvider)?.round, 2, reason: 'the pick for round 2 is ready on the scoreboard');
  });
}
