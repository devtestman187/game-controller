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

/// A vote round whose live counts the test sets by hand.
final class _LiveHandle implements LiveVoteHandle {
  final _done = Completer<Map<String, ChoiceOutcome>>();
  final _picks = StreamController<void>.broadcast();
  @override
  Map<String, int> counts = {};

  void setCounts(Map<String, int> next) {
    counts = next;
    _picks.add(null);
  }

  @override
  Stream<void> get picks => _picks.stream;

  @override
  Future<Map<String, ChoiceOutcome>> get done => _done.future;

  @override
  Map<String, ChoiceOutcome> closeNow() {
    if (!_done.isCompleted) _done.complete(const {});
    return const {};
  }

  @override
  void dispose() {
    unawaited(_picks.close());
  }
}

void main() {
  test('an open vote carries the live count of each offered game, and the tick keeps it', () async {
    final handle = _LiveHandle();
    final container = ProviderContainer(
      overrides: [
        prefsProvider.overrideWithValue(FakePrefs()),
        gamePlayersProvider.overrideWith(TestRoster.new),
        arenaMapLibraryProvider.overrideWith((ref) => testMaps()),
        nightRandomProvider.overrideWithValue(Random(1)),
        voteStarterProvider.overrideWithValue((setup, duration) => handle),
      ],
    );
    addTearDown(container.dispose);
    container.read(nightSettingsProvider.notifier).update(const NightSettings(picker: NightPicker.vote));
    unawaited(container.read(nightVoteProvider.notifier).run(1));

    final open = container.read(nightVoteProvider)!;
    expect(open.counts, isEmpty);
    final first = open.offered.first.id;

    handle.setCounts({first: 2});
    await Future<void>.delayed(Duration.zero);
    expect(container.read(nightVoteProvider)!.counts, {first: 2});

    handle.setCounts({first: 2, open.offered.last.id: 1});
    await Future<void>.delayed(Duration.zero);
    expect(container.read(nightVoteProvider)!.counts[open.offered.last.id], 1);
    expect(container.read(nightVoteProvider)!.isOpen, isTrue);
  });
}
