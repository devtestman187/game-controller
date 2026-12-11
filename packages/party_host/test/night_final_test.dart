import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_final.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/ui/city_face.dart';
import 'package:party_host/testing.dart';

import 'support/all_looks.dart';
import 'support/fake_prefs.dart';
import 'support/night_harness.dart';
import 'support/toy_fonts.dart';

/// The rounds of the nights in this file: a City Rush night has five games.
const _rounds = 5;

/// The three phones of the night, P1 first.
const _ids = ['p1', 'p2', 'p3'];

/// One round's points: P1 leads, so P1 has the most points and, by place, the most Bolts.
const _points = {'p1': 9, 'p2': 5, 'p3': 2};

/// The tiles short of the Plaza the closest player stands, and each step behind them.
const _tilesBehindPlaza = 1;

/// The hosts the final scores are checked on: the TV, a tablet and a phone host.
const _devices = {'TV 960x540': Size(960, 540), 'tablet 960x600': Size(960, 600), 'phone 640x360': Size(640, 360)};

final _cityRush = const NightSettings(length: NightLength.five, cityRush: true);

final class _FixedSettings extends NightSettingsNotifier {
  _FixedSettings(this._settings);

  final NightSettings _settings;

  @override
  NightSettings build() => _settings;
}

/// A container with a hand-set roster of [_ids] and a night of [settings]; the night is started, not yet played.
ProviderContainer _startedNight(NightSettings settings) {
  final container = ProviderContainer(
    overrides: [
      prefsProvider.overrideWithValue(FakePrefs()),
      gamePlayersProvider.overrideWith(TestRoster.new),
      nightSettingsProvider.overrideWith(() => _FixedSettings(settings)),
    ],
  );
  addTearDown(container.dispose);
  (container.read(gamePlayersProvider.notifier) as TestRoster).put([
    for (var i = 0; i < _ids.length; i++) nightPlayer(_ids[i], i + 1),
  ]);
  container.read(partyNightProvider.notifier).start(length: settings.length, awards: threeAwards);
  return container;
}

/// Plays [rounds] rounds of [_points], P1 winning each.
void _play(ProviderContainer container, int rounds) {
  final night = container.read(partyNightProvider.notifier);
  for (var i = 0; i < rounds; i++) {
    night.recordRound(roundResult(points: _points, winners: {'p1'}));
  }
}

/// Puts each of [behind] on the tile [behind] tiles short of the Plaza.
void _placeTokens(ProviderContainer container, Map<String, int> behind) {
  final city = container.read(cityNightProvider)!;
  final plaza = city.rules.roadLength - 1;
  for (final entry in behind.entries) {
    city.moveToken(entry.key, plaza - entry.value);
  }
}

void main() {
  setUpAll(loadLookFonts);

  group('nightFinalProvider', () {
    test('a Quick night is final the moment its rounds are played', () {
      final container = _startedNight(const NightSettings());
      expect(container.read(nightFinalProvider), isFalse, reason: 'no round is played yet');
      _play(container, NightLength.three.rounds);
      expect(container.read(partyNightProvider)!.isOver, isTrue);
      expect(container.read(nightFinalProvider), isTrue, reason: 'a Quick night has no stop to wait for');
    });

    test('no night is not final', () {
      final container = ProviderContainer(overrides: [prefsProvider.overrideWithValue(FakePrefs())]);
      addTearDown(container.dispose);
      expect(container.read(nightFinalProvider), isFalse);
    });

    test('a City Rush night waits for the last stop: not final at the game 5 result, final once it is committed', () {
      final container = _startedNight(_cityRush);
      _play(container, _rounds - 1);
      container.read(cityNightProvider.notifier).commitStop(_rounds - 1);
      expect(container.read(nightFinalProvider), isFalse, reason: 'four games are played');
      _play(container, 1);
      expect(container.read(partyNightProvider)!.isOver, isTrue, reason: 'isOver stays "all rounds played"');
      expect(container.read(nightFinalProvider), isFalse, reason: 'the stop after game 5 is still to come');
      container.read(cityNightProvider.notifier).commitStop(_rounds);
      expect(container.read(nightFinalProvider), isTrue, reason: 'the last stop is committed');
    });

    test('a City Rush night ended early is final without a stop', () {
      final container = _startedNight(_cityRush);
      _play(container, 1);
      container.read(partyNightProvider.notifier).endNow(roundResult(points: _points, winners: {'p1'}));
      expect(container.read(partyNightProvider)!.isEndedEarly, isTrue);
      expect(container.read(nightFinalProvider), isTrue);
    });
  });

  group('finalChampions', () {
    test('a Quick night crowns the most points, as championsAmong says', () {
      final container = _startedNight(const NightSettings());
      _play(container, NightLength.three.rounds);
      final night = container.read(partyNightProvider)!;
      expect(finalChampions(night, null, container.read(gamePlayersProvider)), {'p1'});
    });

    test('a City Rush night crowns the closest to the Plaza even with fewer points', () {
      final container = _startedNight(_cityRush);
      _play(container, _rounds);
      _placeTokens(container, {'p1': _tilesBehindPlaza + 1, 'p2': 0, 'p3': _tilesBehindPlaza});
      final night = container.read(partyNightProvider)!;
      final city = container.read(cityNightProvider);
      expect(night.championsAmong(container.read(gamePlayersProvider)), {'p1'}, reason: 'P1 has the most points');
      expect(finalChampions(night, city, container.read(gamePlayersProvider)), {'p2'});
    });
  });

  group('finalChampionReason', () {
    /// A finished City Rush night with the tokens put [behind] tiles short of the Plaza.
    ProviderContainer cityNight(Map<String, int> behind, {bool equalBolts = false}) {
      final container = _startedNight(_cityRush);
      _play(container, _rounds);
      final city = container.read(cityNightProvider)!;
      if (equalBolts) {
        for (final id in _ids) {
          city.spend(id, city.bolts(id) - city.bolts('p3'));
        }
      }
      _placeTokens(container, behind);
      return container;
    }

    String? reasonOf(ProviderContainer container) =>
        finalChampionReason(container.read(partyNightProvider)!, container.read(cityNightProvider));

    test('a Quick night has no reason', () {
      final container = _startedNight(const NightSettings());
      _play(container, NightLength.three.rounds);
      expect(reasonOf(container), isNull);
    });

    test('one winner by distance says "Closest to the Plaza"', () {
      final container = cityNight({'p1': _tilesBehindPlaza + 1, 'p2': 0, 'p3': _tilesBehindPlaza});
      expect(reasonOf(container), NightText.crownPlaza);
      expect(NightText.crownPlaza, 'Closest to the Plaza');
    });

    test('a tie on distance broken by Bolts says "Closest to the Plaza, most Bolts"', () {
      final container = cityNight({'p1': _tilesBehindPlaza, 'p2': _tilesBehindPlaza, 'p3': _tilesBehindPlaza});
      expect(reasonOf(container), NightText.crownPlazaBolts);
      expect(NightText.crownPlazaBolts, 'Closest to the Plaza, most Bolts');
    });

    test('level on distance and Bolts says "Closest to the Plaza, shared"', () {
      final container = cityNight({
        'p1': _tilesBehindPlaza,
        'p2': _tilesBehindPlaza,
        'p3': _tilesBehindPlaza,
      }, equalBolts: true);
      expect(reasonOf(container), NightText.crownPlazaShared);
      expect(NightText.crownPlazaShared, 'Closest to the Plaza, shared');
    });
  });

  for (final look in HostLook.values) {
    group('the scoreboard of a City Rush night, $look', () {
      Future<ProviderContainer> pumpNight(
        WidgetTester tester, {
        Size size = const Size(960, 540),
        Map<String, String> names = const {},
      }) async {
        final fake = await pumpHostLook(tester, look, screen: const NightScoreboardScreen(), size: size);
        fake.removeController('p1');
        fake.removeController('p2');
        var state = fake.state;
        for (var i = 0; i < _ids.length; i++) {
          state = withController(state, phoneInfo(_ids[i], i + 1, name: names[_ids[i]]));
        }
        fake.state = state;
        fake.emit();
        await tester.pumpAndSettle();
        final container = appContainer(tester);
        container.read(nightSettingsProvider.notifier).update(_cityRush);
        container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
        _play(container, _rounds);
        await tester.pumpAndSettle();
        return container;
      }

      Set<String> crowned(WidgetTester tester) => {
        for (final id in _ids)
          if (find.byKey(Key('nightCrown-$id')).evaluate().isNotEmpty) id,
      };

      // The map home (map-home B4) says why in one crown line in its header, once the night is final; the host phone's
      // home (B8) says it under its rank chips. The TV look has a line per player, the phone's a chip.
      Finder crownLine() => find.byKey(const Key('mapHomeCrownLine'));
      final isPhone = look == HostLook.menu;
      Key lineKey(String id) => Key(isPhone ? 'hostHomeChip-$id' : 'mapHomeLine-$id');

      testWidgets('with the last stop pending it shows no crown and no confetti', (tester) async {
        await pumpNight(tester);
        expect(crowned(tester), isEmpty);
        expect(crownLine(), findsNothing);
        expect(find.byKey(const Key('nightConfetti')), findsNothing);
      });

      testWidgets('after the stop the crown goes to the closest to the Plaza, not to the most points', (tester) async {
        final container = await pumpNight(tester);
        _placeTokens(container, {'p1': _tilesBehindPlaza + 1, 'p2': 0, 'p3': _tilesBehindPlaza});
        container.read(cityNightProvider.notifier).commitStop(_rounds);
        await tester.pumpAndSettle();
        expect(crowned(tester), {'p2'}, reason: 'P2 stands on the Plaza; P1 has the most points');
        expect(find.byKey(const Key('nightConfetti')), findsOneWidget);
      });

      testWidgets('level on the Plaza, the most Bolts wins the crown', (tester) async {
        final container = await pumpNight(tester);
        _placeTokens(container, {'p1': _tilesBehindPlaza, 'p2': _tilesBehindPlaza, 'p3': _tilesBehindPlaza});
        container.read(cityNightProvider.notifier).commitStop(_rounds);
        await tester.pumpAndSettle();
        final city = container.read(cityNightProvider)!;
        expect(city.bolts('p1'), greaterThan(city.bolts('p2')), reason: 'P1 placed first in every game');
        expect(crowned(tester), {'p1'});
      });

      testWidgets('level on the Plaza and on Bolts, the crown is shared', (tester) async {
        final container = await pumpNight(tester);
        final city = container.read(cityNightProvider)!;
        for (final id in _ids) {
          city.spend(id, city.bolts(id) - city.bolts('p3'));
        }
        _placeTokens(container, {'p1': _tilesBehindPlaza, 'p2': _tilesBehindPlaza, 'p3': _tilesBehindPlaza});
        container.read(cityNightProvider.notifier).commitStop(_rounds);
        await tester.pumpAndSettle();
        expect(crowned(tester), {'p1', 'p2', 'p3'});
        // One crown line for the night says why, for all three (was one reason under each name on the points card).
        expect(tester.widget<Text>(crownLine()).data, NightText.crownPlazaShared);
      });

      for (final MapEntry(key: device, value: size) in _devices.entries) {
        testWidgets('on $device the Bolts winner shows the reason and no line changes height', (tester) async {
          final container = await pumpNight(tester, size: size);
          _placeTokens(container, {'p1': _tilesBehindPlaza, 'p2': _tilesBehindPlaza, 'p3': _tilesBehindPlaza});
          container.read(cityNightProvider.notifier).commitStop(_rounds);
          await tester.pumpAndSettle();
          expect(tester.widget<Text>(crownLine()).data, NightText.crownPlazaBolts);
          final heights = {for (final id in _ids) tester.getSize(find.byKey(lineKey(id))).height};
          expect(heights.length, 1, reason: 'the crowned line is as tall as the others: $heights');
          expect(tester.takeException(), isNull, reason: 'no overflow at $device');
        });
      }

      testWidgets('a distance win shows "Closest to the Plaza" once, in the header, and crowns the winner alone', (
        tester,
      ) async {
        final container = await pumpNight(tester);
        _placeTokens(container, {'p1': _tilesBehindPlaza + 1, 'p2': 0, 'p3': _tilesBehindPlaza});
        container.read(cityNightProvider.notifier).commitStop(_rounds);
        await tester.pumpAndSettle();
        expect(crownLine(), findsOneWidget);
        expect(tester.widget<Text>(crownLine()).data, 'Closest to the Plaza');
        expect(crowned(tester), {'p2'}, reason: 'a line that is not first has no crown');
        if (isPhone) {
          // The phone's chips panel holds the reason, under the chips.
          final panel = tester.getRect(find.byKey(const Key('hostHomeChips')));
          expect(panel.contains(tester.getCenter(crownLine())), isTrue, reason: 'the reason is in the chips panel');
          expect(
            tester.getRect(find.byKey(lineKey('p1'))).bottom,
            lessThanOrEqualTo(tester.getRect(crownLine()).top),
            reason: 'under the chips',
          );
          return;
        }
        final header = tester.getRect(find.byKey(const Key('mapHomeHeader')));
        expect(header.contains(tester.getCenter(crownLine())), isTrue, reason: 'the reason is in the header pill');
        expect(
          header.bottom,
          lessThanOrEqualTo(tester.getRect(find.byKey(lineKey('p1'))).top),
          reason: 'above the lines',
        );
      });

      testWidgets('long name truncation at 640x360 on the phone host: name ellipsized, reason whole, no overflow', (
        tester,
      ) async {
        final container = await pumpNight(
          tester,
          size: _devices['phone 640x360']!,
          names: const {'p2': 'Bartholomew the Magnificent of Nightshade'},
        );
        _placeTokens(container, {'p1': _tilesBehindPlaza + 1, 'p2': 0, 'p3': _tilesBehindPlaza});
        container.read(cityNightProvider.notifier).commitStop(_rounds);
        await tester.pumpAndSettle();
        if (isPhone) {
          final face = tester.widget<CityFace>(
            find.descendant(of: find.byKey(lineKey('p2')), matching: find.byType(CityFace)),
          );
          expect(face.name, 'Bartholomew the Magnificent of Nightshade', reason: 'the chip shows the player\'s face');
        } else {
          expect(
            find.bySemanticsLabel('Bartholomew the Magnificent of Nightshade'),
            findsOneWidget,
            reason: 'the face keeps the whole name for screen readers',
          );
        }
        final subtitle = tester.widget<Text>(crownLine());
        expect(subtitle.maxLines, 1);
        expect(subtitle.softWrap, isFalse, reason: 'the reason is one whole line, never wrapped');
        expect(subtitle.overflow, isNot(TextOverflow.ellipsis), reason: 'the reason is read in full (k6)');
        // The size of the widget itself (the phone's chips keep their size; a long name ends in an ellipsis).
        final line = tester.getSize(find.byKey(lineKey('p2')));
        expect(line.height, tester.getSize(find.byKey(lineKey('p1'))).height);
        expect(
          tester
              .getRect(find.byKey(Key(isPhone ? 'hostHomeChips' : 'mapHomeHeader')))
              .contains(tester.getCenter(crownLine())),
          isTrue,
          reason: 'the reason stays in the header (the phone\'s chips panel)',
        );
        expect(tester.takeException(), isNull);
      });
    });
  }
}
