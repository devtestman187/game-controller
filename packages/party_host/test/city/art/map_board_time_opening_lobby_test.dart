import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/city_snapshot.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/opening_plan.dart';
import 'package:party_host/src/ui/opening_screen.dart';

import '../../support/host_harness.dart';
import '../../support/night_harness.dart';

/// The opening and the lobby show the coming game's time: game index gamesPlayed (0 at night start). At night start the
/// lobby has no CityNight yet, so it uses the first-game rule the night will use.

const _ids = ['p1', 'p2'];

/// Mounts the opening for the night in [cityNightProvider] (once it exists), under the Look [choice] and Map [mapTime],
/// steps [nexts] cards on and returns the daylight flag of the one map it draws.
Future<bool> _openingDaylight(
  WidgetTester tester, {
  required LookChoice choice,
  required MapTime mapTime,
  required int nexts,
}) async {
  await pumpHost(
    tester,
    screen: Consumer(
      builder: (context, ref, _) {
        final night = ref.watch(cityNightProvider);
        if (night == null) return const SizedBox();
        return OpeningScreen(
          plan: OpeningPlan.from(night: night, kids: false, long: true),
          snapshot: citySnapshot(night),
          nameOf: (id) => id,
        );
      },
    ),
  );
  final container = appContainer(tester);
  container.read(lookSettingsProvider.notifier).setChoice(choice);
  container.read(lookSettingsProvider.notifier).setMapTime(mapTime);
  container.read(cityNightProvider.notifier).start(const NightSettings(length: NightLength.five, cityRush: true), _ids);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  for (var i = 0; i < nexts; i++) {
    await tester.tap(find.byKey(const Key('openingNext')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }
  return tester.widget<CityMapView>(find.byType(CityMapView)).daylight;
}

Future<bool> _lobbyDaylight(WidgetTester tester, {required LookChoice choice, required MapTime mapTime}) async {
  await pumpHost(tester, screen: const NightLobbyScreen());
  final container = appContainer(tester);
  container.read(lookSettingsProvider.notifier).setChoice(choice);
  container.read(lookSettingsProvider.notifier).setMapTime(mapTime);
  await tester.pump(const Duration(milliseconds: 300));
  return tester.widget<CityMapView>(find.byKey(const Key('lobbyMap'))).daylight;
}

void main() {
  // Beat 1 of the opening is index 0 (opening_beats.dart); the Bolts beat is the fourth card (3 Next presses).
  for (final (name, nexts) in [('beats (opening_beats.dart)', 0), ('Bolts map (opening_bolts_map.dart)', 3)]) {
    group('opening $name shows game 0', () {
      testWidgets('Day gives a day board', (tester) async {
        expect(await _openingDaylight(tester, choice: LookChoice.night, mapTime: MapTime.day, nexts: nexts), isTrue);
      });

      testWidgets('Night gives a night board', (tester) async {
        expect(await _openingDaylight(tester, choice: LookChoice.sunny, mapTime: MapTime.night, nexts: nexts), isFalse);
      });

      testWidgets('Mix under Look Sunny gives a day board', (tester) async {
        expect(await _openingDaylight(tester, choice: LookChoice.sunny, mapTime: MapTime.mix, nexts: nexts), isTrue);
      });

      testWidgets('Mix under Look Night gives a night board', (tester) async {
        expect(await _openingDaylight(tester, choice: LookChoice.night, mapTime: MapTime.mix, nexts: nexts), isFalse);
      });
    });
  }

  group('lobby map shows game 0 with no night yet', () {
    testWidgets('Day gives a day board', (tester) async {
      expect(await _lobbyDaylight(tester, choice: LookChoice.night, mapTime: MapTime.day), isTrue);
    });

    testWidgets('Night gives a night board', (tester) async {
      expect(await _lobbyDaylight(tester, choice: LookChoice.sunny, mapTime: MapTime.night), isFalse);
    });

    testWidgets('Mix under Look Sunny gives a day board', (tester) async {
      expect(await _lobbyDaylight(tester, choice: LookChoice.sunny, mapTime: MapTime.mix), isTrue);
    });

    testWidgets('Mix under Look Night gives a night board', (tester) async {
      expect(await _lobbyDaylight(tester, choice: LookChoice.night, mapTime: MapTime.mix), isFalse);
    });
  });
}
