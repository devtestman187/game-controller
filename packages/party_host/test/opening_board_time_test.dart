import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/city_snapshot.dart';
import 'package:party_host/src/ui/opening_beats.dart' show OpeningMapBeat;
import 'package:party_host/src/ui/opening_screen.dart';

import 'support/all_looks.dart';
import 'support/opening_pump.dart';

/// Look settings with the Map time set by hand.
final class _MapTimeLook extends LookSettingsNotifier {
  _MapTimeLook(this._time);

  final MapTime _time;

  @override
  LookSettings build() => LookSettings(mapTime: _time);
}

void main() {
  // L2 slice 4a (T2): the opening reads the board time from its scope, not from the settings. The scope is placed
  // directly above the opening, so it wins over the Map setting; the reverse pair shows it is the scope, not a fixed value.
  const cases = [
    (setting: MapTime.day, scope: ToyTime.night, daylight: false),
    (setting: MapTime.night, scope: ToyTime.day, daylight: true),
  ];
  for (final c in cases) {
    testWidgets(
      'the opening map is ${c.daylight ? 'day' : 'night'} when the board time above it is ${c.scope.name} and the Map setting is ${c.setting.name}',
      (tester) async {
        final pump = OpeningPump(3);
        await pumpHostLook(
          tester,
          HostLook.tv,
          framed: true,
          overrides: [
            hostAwayProvider.overrideWithValue(pump.away),
            lookSettingsProvider.overrideWith(() => _MapTimeLook(c.setting)),
          ],
          screen: ToyBoardTime(
            time: c.scope,
            child: OpeningScreen(plan: pump.plan, snapshot: citySnapshot(pump.night), nameOf: (id) => id),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.widget<OpeningMapBeat>(find.byType(OpeningMapBeat)).daylight, c.daylight);
      },
    );
  }
}
