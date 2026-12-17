import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_assets/asset_manifest.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stop_controller.dart';
import 'package:party_host/src/night/city_audio_provider.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/map_home_sounds.dart';
import 'package:party_host/src/providers.dart';
import 'package:party_host/src/testing/adapter_fakes.dart';

import 'support/fake_city_audio_backend.dart';

/// A stop notifier the test moves by hand.
class _HeldStop extends CityStopNotifier {
  @override
  CityStopState? build() => null;

  void put(CityStopState? next) => state = next;
}

StopController _controller() => StopController(
  night: CityNight.start(playerIds: const ['p1', 'p2']),
  seatIds: const ['p1', 'p2'],
  rounds: StopRounds(roundFor: (_, _, _) => throw StateError('no round in this test'), nowMs: () => 0),
);

void main() {
  late FakeSoundPlayer sounds;
  late ProviderContainer container;
  late StopController controller;

  setUp(() {
    sounds = FakeSoundPlayer();
    container = ProviderContainer(
      overrides: [
        soundPlayerProvider.overrideWithValue(sounds),
        cityAudioBackendProvider.overrideWithValue(FakeCityAudioBackend()),
        cityStopProvider.overrideWith(_HeldStop.new),
      ],
    );
    addTearDown(container.dispose);
    controller = _controller();
  });

  void put(CityStopState? s) => (container.read(cityStopProvider.notifier) as _HeldStop).put(s);

  test('the reveal sounds play once each with no widget mounted', () {
    container.listen(mapHomeSoundsProvider, (_, _) {});
    final reveal = [
      const StopReveal(playerId: 'p1', builds: 0, saved: false, byDefault: false, openedGate: true),
      const StopReveal(playerId: 'p2', builds: 1, saved: false, byDefault: false, roadCrew: true),
    ];

    put(CityStopState(controller: controller, revision: 0));
    expect(sounds.played, isEmpty, reason: 'an open stop plays no reveal sound');

    put(CityStopState(controller: controller, revision: 1, reveal: reveal));
    expect(sounds.played, [SoundKey.cityGate.eventName, SoundKey.cityRoadworks.eventName]);

    // A later change of the same reveal (a pause, a revision) does not play it again.
    put(CityStopState(controller: controller, revision: 2, reveal: reveal));
    expect(sounds.played, hasLength(2));
  });

  test('a second watcher of the sounds (the 2D panel beside the listener) does not double them', () {
    container.listen(mapHomeSoundsProvider, (_, _) {});
    container.listen(mapHomeSoundsProvider, (_, _) {});
    final reveal = [const StopReveal(playerId: 'p1', builds: 0, saved: true, byDefault: false)];

    put(CityStopState(controller: controller, revision: 1, reveal: reveal));

    expect(sounds.played, [SoundKey.cityBolt.eventName]);
  });

  test('a stop already showing a reveal when the sounds start is heard once', () {
    final reveal = [const StopReveal(playerId: 'p1', builds: 0, saved: false, byDefault: false, openedGate: true)];
    put(CityStopState(controller: controller, revision: 1, reveal: reveal));

    container.listen(mapHomeSoundsProvider, (_, _) {});

    expect(sounds.played, [SoundKey.cityGate.eventName]);
  });

  test('a new reveal after the stop closed is heard again', () {
    container.listen(mapHomeSoundsProvider, (_, _) {});
    final first = [const StopReveal(playerId: 'p1', builds: 0, saved: false, byDefault: false, openedGate: true)];
    final second = [const StopReveal(playerId: 'p1', builds: 0, saved: false, byDefault: false, openedGate: true)];

    put(CityStopState(controller: controller, revision: 1, reveal: first));
    put(null);
    put(CityStopState(controller: controller, revision: 1, reveal: second));

    expect(sounds.played, [SoundKey.cityGate.eventName, SoundKey.cityGate.eventName]);
  });
}
