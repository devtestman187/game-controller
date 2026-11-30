import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/stop_controller.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_final.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';

import '../support/fake_prefs.dart';
import '../support/night_harness.dart';

/// The seats of the night: two phones.
const _seats = ['p1', 'p2'];

/// The games a City Rush night lasts, so its last game is the fifth.
const _lastGame = 5;

/// A game before the night's last one, whose stop is not the night's last stop.
const _earlierGame = 4;

/// Each game's points for the seats: P1 wins every game.
const _points = {'p1': 3, 'p2': 1};

final _cityRush = const NightSettings(length: NightLength.five, cityRush: true);

/// The night's settings, fixed for a test rather than read from the host's prefs.
final class _FixedSettings extends NightSettingsNotifier {
  _FixedSettings(this._settings);

  final NightSettings _settings;

  @override
  NightSettings build() => _settings;
}

/// Stop rounds that must never build a round: a stop that gets as far as building one fails the test, because
/// the stop has to return before the round is built. The throwing stub is the real proof that the stop returned
/// early; the `isNotNull` expectations only check the override.
final _unusedRounds = StopRounds(nowMs: () => 0, roundFor: (_, _, _) => throw StateError('the stop built a round'));

/// A City Rush night with [played] games played. Without [withRounds] there are no stop rounds, so a stop after a
/// game returns at the rounds check; with them the stop gets past that check and returns at the seats check.
ProviderContainer _nightWithGames(int played, {bool withRounds = false}) {
  final container = ProviderContainer(
    overrides: [
      prefsProvider.overrideWithValue(FakePrefs()),
      gamePlayersProvider.overrideWith(TestRoster.new),
      nightSettingsProvider.overrideWith(() => _FixedSettings(_cityRush)),
      cityStopRoundsProvider.overrideWithValue(withRounds ? _unusedRounds : null),
    ],
  );
  addTearDown(container.dispose);
  (container.read(gamePlayersProvider.notifier) as TestRoster).put([
    for (var i = 0; i < _seats.length; i++) nightPlayer(_seats[i], i + 1),
  ]);
  final party = container.read(partyNightProvider.notifier);
  party.start(length: NightLength.five, awards: threeAwards);
  for (var i = 0; i < played; i++) {
    party.recordRound(roundResult(points: _points, winners: {'p1'}));
  }
  return container;
}

/// Lets the night's unawaited saves to the fake prefs finish before a test ends.
Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  test('the last game\'s stop, which cannot run, still commits so the final scores can show', () async {
    final container = _nightWithGames(_lastGame);
    final controller = container.read(nightFlowControllerProvider)!;
    expect(container.read(nightFinalProvider), isFalse);

    await container.read(cityStopProvider.notifier).run(_lastGame, controller);
    await _settle();

    expect(container.read(cityNightProvider)!.stopCommitted(_lastGame), isTrue);
    expect(container.read(nightFinalProvider), isTrue);
  });

  test(
    'the last game\'s stop with every seat away, which cannot run, still commits so the final scores can show',
    () async {
      final container = _nightWithGames(_lastGame, withRounds: true);
      expect(container.read(cityStopRoundsProvider), isNotNull);
      final night = container.read(cityNightProvider)!;
      for (final id in _seats) {
        night.setAbsent(id, true);
      }
      final controller = container.read(nightFlowControllerProvider)!;

      await container.read(cityStopProvider.notifier).run(_lastGame, controller);
      await _settle();

      expect(night.stopCommitted(_lastGame), isTrue);
      expect(container.read(nightFinalProvider), isTrue);
    },
  );

  test('a stop after a game before the last one commits nothing', () async {
    final container = _nightWithGames(_earlierGame);
    final controller = container.read(nightFlowControllerProvider)!;

    await container.read(cityStopProvider.notifier).run(_earlierGame, controller);
    await _settle();

    expect(container.read(cityNightProvider)!.stopCommitted(_earlierGame), isFalse);
    expect(container.read(nightFinalProvider), isFalse);
  });
}
