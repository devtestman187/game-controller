import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/stop_controller.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';

import '../support/fake_prefs.dart';
import '../support/night_harness.dart';

final class _FixedSettings extends NightSettingsNotifier {
  @override
  NightSettings build() => const NightSettings(length: NightLength.five, cityRush: true);
}

void main() {
  test('a stop whose start throws leaves no stop set, so the next stop of the night runs', () async {
    var built = 0;
    final rounds = StopRounds(
      nowMs: () => 0,
      roundFor: (_, _, _) {
        built++;
        throw StateError('the round cannot be built');
      },
    );
    final container = ProviderContainer(
      overrides: [
        prefsProvider.overrideWithValue(FakePrefs()),
        gamePlayersProvider.overrideWith(TestRoster.new),
        nightSettingsProvider.overrideWith(_FixedSettings.new),
        cityStopRoundsProvider.overrideWithValue(rounds),
      ],
    );
    addTearDown(container.dispose);
    (container.read(gamePlayersProvider.notifier) as TestRoster).put([nightPlayer('p1', 1), nightPlayer('p2', 2)]);
    container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
    final flow = container.read(nightFlowControllerProvider)!;

    await expectLater(container.read(cityStopProvider.notifier).run(1, flow), throwsStateError);
    expect(container.read(cityStopProvider), isNull, reason: 'the failed stop is cleared');
    await expectLater(container.read(cityStopProvider.notifier).run(1, flow), throwsStateError);

    expect(built, 2, reason: 'the second run reached the round builder instead of returning early');
  });
}
