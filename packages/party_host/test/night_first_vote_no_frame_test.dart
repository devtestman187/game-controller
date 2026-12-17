import 'dart:async';
import 'dart:math';

import 'package:connection/connection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/night_pick_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/night_vote.dart';

import 'support/fake_prefs.dart';
import 'support/host_harness.dart';
import 'support/night_harness.dart';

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

void main() {
  test('opening the first vote on the night notifier needs no widget and no frame, and replaces an old vote', () {
    final asked = <int>[];
    final container = ProviderContainer(
      overrides: [
        prefsProvider.overrideWithValue(FakePrefs()),
        gamePlayersProvider.overrideWith(TestRoster.new),
        arenaMapLibraryProvider.overrideWith((ref) => testMaps()),
        nightRandomProvider.overrideWithValue(Random(1)),
        voteStarterProvider.overrideWithValue((setup, duration) {
          asked.add(setup.round);
          return _FakeHandle();
        }),
      ],
    );
    addTearDown(container.dispose);
    container.read(nightSettingsProvider.notifier).update(const NightSettings(picker: NightPicker.vote));
    final votes = container.read(nightVoteProvider.notifier);
    unawaited(votes.run(2)); // a vote left from an earlier night

    votes.openFirst();

    expect(asked, [2, 1], reason: 'the old vote is dropped and round 1 opens');
    expect(container.read(nightVoteProvider)?.round, 1);
    expect(container.read(nightVoteProvider)?.isOpen, isTrue);
  });
}
