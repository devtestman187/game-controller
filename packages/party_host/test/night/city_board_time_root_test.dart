import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart' show RoundResult;
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:rally_game/rally_game.dart' show RallyArt, RallyArtScope, RallySpriteSet;

import '../support/fake_prefs.dart';

/// Look settings the test sets by hand.
final class _FixedLook extends LookSettingsNotifier {
  _FixedLook(this._settings);

  final LookSettings _settings;

  @override
  LookSettings build() => _settings;
}

/// A container with empty prefs, the device clock set to [clock], and optionally fixed Look settings.
ProviderContainer _container({required DateTime Function() clock, LookSettings? look}) {
  final container = ProviderContainer(
    overrides: [
      prefsProvider.overrideWithValue(FakePrefs()),
      lookClockProvider.overrideWithValue(clock),
      if (look != null) lookSettingsProvider.overrideWith(() => _FixedLook(look)),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

/// Pumps the root over a probe child and returns the time the probe reads from [ToyBoardTime].
Future<ToyTime> _boardTime(WidgetTester tester, ProviderContainer container) async {
  late ToyTime time;
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: CityBoardTimeRoot(
        child: Builder(
          builder: (context) {
            time = ToyBoardTime.of(context);
            return const SizedBox();
          },
        ),
      ),
    ),
  );
  return time;
}

/// City Rush settings: a five-game night.
const _cityRush = NightSettings(length: NightLength.five, cityRush: true);

/// A solo round in which each of [points] is the points of its player.
RoundResult _pointsRound(Map<String, int> points) => RoundResult(game: 'puzzle', points: points);

void main() {
  testWidgets('the root also hands the boards below it the Rally art: none while the switch is off, art once on', (
    tester,
  ) async {
    final art = RallyArt(
      scenery: RallySpriteSet(day: const {}, night: const {}, tilePx: 384),
    );
    final withArt = ProviderContainer(
      overrides: [
        prefsProvider.overrideWithValue(FakePrefs()),
        lookClockProvider.overrideWithValue(() => DateTime(2026, 12, 13, 12)),
        rallyArtLoaderProvider.overrideWithValue(() async => art),
      ],
    );
    addTearDown(withArt.dispose);
    RallyArt? seen = art;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: withArt,
        child: CityBoardTimeRoot(
          child: Builder(
            builder: (context) {
              seen = RallyArtScope.maybeOf(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    expect(seen, isNull, reason: 'the switch is off by default');
    withArt.read(lookSettingsProvider.notifier).setNewLook(true);
    await tester.runAsync(() => withArt.read(rallyArtProvider.future));
    await tester.pump();
    expect(seen, same(art));
  });

  testWidgets('the default Look draws day at noon and night at 2 am', (tester) async {
    final noon = _container(clock: () => DateTime(2026, 12, 13, 12));
    expect(await _boardTime(tester, noon), ToyTime.day);

    final night = _container(clock: () => DateTime(2026, 12, 13, 2));
    expect(await _boardTime(tester, night), ToyTime.night);
  });

  testWidgets('a root left up across the 7 pm switch flips to night within a minute, and not before the clock moves', (
    tester,
  ) async {
    var now = DateTime(2026, 12, 13, 18, 58);
    final container = _container(clock: () => now);
    late ToyTime time;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: CityBoardTimeRoot(
          child: Builder(
            builder: (context) {
              time = ToyBoardTime.of(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    expect(time, ToyTime.day);

    // Time passes without the clock crossing 19:00: still day.
    await tester.pump(const Duration(seconds: 61));
    expect(time, ToyTime.day);

    now = DateTime(2026, 12, 13, 19, 1);
    await tester.pump(const Duration(seconds: 61));
    expect(time, ToyTime.night);

    // Taking the root away leaves no timer behind.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 2));
  });

  testWidgets('a Map setting of day or night wins over the clock', (tester) async {
    final dayMap = _container(
      clock: () => DateTime(2026, 12, 13, 2),
      look: const LookSettings(mapTime: MapTime.day),
    );
    expect(await _boardTime(tester, dayMap), ToyTime.day);

    final nightMap = _container(
      clock: () => DateTime(2026, 12, 13, 12),
      look: const LookSettings(mapTime: MapTime.night),
    );
    expect(await _boardTime(tester, nightMap), ToyTime.night);
  });

  testWidgets('with a City Rush night running, Mix alternates game by game', (tester) async {
    final container = _container(clock: () => DateTime(2026, 12, 13, 12));
    container.read(cityNightProvider.notifier).start(_cityRush, const ['p1', 'p2', 'p3']);

    // Game 0 follows the first-game rule (noon is day), then each round flips the board.
    expect(await _boardTime(tester, container), ToyTime.day);

    container.read(cityNightProvider.notifier).recordRound(_pointsRound(const {'p1': 3}));
    expect(container.read(cityNightProvider)!.gamesPlayed, 1);
    expect(await _boardTime(tester, container), ToyTime.night);

    container.read(cityNightProvider.notifier).recordRound(_pointsRound(const {'p2': 3}));
    expect(container.read(cityNightProvider)!.gamesPlayed, 2);
    expect(await _boardTime(tester, container), ToyTime.day);
  });
}
