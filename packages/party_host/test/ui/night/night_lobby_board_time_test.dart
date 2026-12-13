import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_audio_provider.dart';
import 'package:party_host/src/ui/night/night_lobby_tokens.dart' show LobbyMap;

import '../../support/fake_city_audio_backend.dart';
import '../../support/host_harness.dart';

/// Look settings with the Map time set by hand.
final class _MapTimeLook extends LookSettingsNotifier {
  _MapTimeLook(this._time);

  final MapTime _time;

  @override
  LookSettings build() => LookSettings(mapTime: _time);
}

void main() {
  // L2 slice 4a (T2): the lobby reads the board time from its scope, not from the settings. The scope is placed directly
  // above the lobby, so it wins over the Map setting; the reverse pair shows it is the scope, not a fixed value.
  const cases = [
    (setting: MapTime.day, scope: ToyTime.night, daylight: false),
    (setting: MapTime.night, scope: ToyTime.day, daylight: true),
  ];
  for (final c in cases) {
    testWidgets(
      'the lobby map is ${c.daylight ? 'day' : 'night'} when the board time above it is ${c.scope.name} and the Map setting is ${c.setting.name}',
      (tester) async {
        await pumpHost(
          tester,
          screen: ToyBoardTime(time: c.scope, child: const NightLobbyScreen()),
          hostPicks: false,
          overrides: [
            cityAudioBackendProvider.overrideWithValue(FakeCityAudioBackend()),
            lookSettingsProvider.overrideWith(() => _MapTimeLook(c.setting)),
          ],
        );
        final map = tester.widget<LobbyMap>(find.byKey(const Key('lobbyMapArea')));
        expect(map.daylight, c.daylight);
      },
    );
  }
}
