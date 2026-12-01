import 'dart:async';
import 'dart:convert';

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_save.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/testing.dart';
import 'package:puzzle_game/puzzle_game.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/all_looks.dart';
import 'support/fake_prefs.dart';
import 'support/host_harness.dart';
import 'support/night_harness.dart';

/// The label the start button shows while no player has joined.
const _waiting = 'Waiting for a player...';

/// The prefs key a saved party night lives under.
const _saveKey = 'party_night_v1';

/// The TV's device size and a laptop's, in logical px: the frame is drawn at a 960 px stage scaled from them.
const _tvSize = Size(1920, 1080);
const _laptopSize = Size(1280, 800);

/// A City Rush notifier whose first start throws, as a roster the rules refuse does (1 to 8 players).
class _ThrowsOnce extends CityNightNotifier {
  int starts = 0;

  @override
  void start(NightSettings settings, List<String> playerIds) {
    if (starts++ == 0) throw StateError('no seat');
    super.start(settings, playerIds);
  }
}

NightSettings _settings({required NightPicker picker, required bool cityRush}) => NightSettings(
  picker: picker,
  cityRush: cityRush,
  length: cityRush ? NightLength.five : NightLength.three,
  difficultyMax: Level.easy,
);

/// The start card on a host whose roster the test sets by hand, [players] to begin with.
Future<({ProviderContainer container, TestRoster roster, SharedPreferences prefs})> _openCard(
  WidgetTester tester, {
  HostLook look = HostLook.menu,
  List<GamePlayer> players = const [],
  NightPicker picker = NightPicker.host,
  bool cityRush = false,
  Size? size,
  List<Override> overrides = const [],
}) async {
  await pumpHostLook(
    tester,
    look,
    size: size ?? (look == HostLook.tv ? _tvSize : _laptopSize),
    screen: const NightStartScreen(seed: 7),
    overrides: [gamePlayersProvider.overrideWith(TestRoster.new), ...overrides],
  );
  final container = appContainer(tester);
  final prefs = container.read(prefsProvider);
  container.read(nightSettingsProvider.notifier).update(_settings(picker: picker, cityRush: cityRush));
  final roster = container.read(gamePlayersProvider.notifier) as TestRoster;
  if (players.isNotEmpty) roster.put(players);
  await tester.pumpAndSettle();
  return (container: container, roster: roster, prefs: prefs);
}

HostButton _button(WidgetTester tester, String key) => tester.widget<HostButton>(find.byKey(Key(key)));

bool _isOff(WidgetTester tester, String key) => _button(tester, key).onPressed == null;

List<String> _hostLog(ProviderContainer container) => [
  for (final line in container.read(logProvider).lines)
    if (line.source == 'host') line.message,
];

final _two = [nightPlayer('p1', 1, 'Mia'), nightPlayer('p2', 2, 'Dad')];

/// A night saved by m17.4: started on the card and saved before any round, with no City night beside it.
const _m174Save = {
  'length': 3,
  'round': 0,
  'awards': ['bestHelper', 'comeback', 'sharpshooter'],
  'totals': {'p1': 0},
  'counters': <String, Object?>{},
  'roundsWon': <String, Object?>{},
  'played': <String>[],
  'lastRoundPoints': <String, Object?>{},
  'seen': {
    'p1': {'number': 1, 'nickname': 'Mia', 'character': null},
  },
  'outcomes': <Object?>[],
  'maps': <String>[],
  'isEndedEarly': false,
};

void main() {
  group('the start card with no seat joined', () {
    testWidgets('a TV host with an empty roster shows the waiting state and both buttons are off', (tester) async {
      for (final look in HostLook.values) {
        if (look != HostLook.values.first) await tester.pumpWidget(const SizedBox.shrink());
        final (:container, roster: _, prefs: _) = await _openCard(tester, look: look);
        expect(find.text(_waiting), findsOneWidget, reason: '$look: Shape Race says what it waits for');
        expect(_isOff(tester, 'nightShapeRace'), isTrue, reason: '$look: Shape Race is off');
        expect(_isOff(tester, 'nightBumper'), isTrue, reason: '$look: the Bumper Round is off');
        expect(container.read(partyNightProvider), isNull);
        expect(tester.takeException(), isNull, reason: '$look: the longer label fits the footer');
      }
    });

    testWidgets('the waiting footer fits the TV look on a laptop-sized screen too', (tester) async {
      await _openCard(tester, look: HostLook.tv, size: _laptopSize);
      expect(find.text(_waiting), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the waiting footer fits the frame without overflow in every look at the TV and the phone host', (
      tester,
    ) async {
      await forEachLook(tester, (look) async {
        for (final size in const [_tvSize, Size(640, 360)]) {
          await tester.pumpWidget(const SizedBox.shrink());
          final fake = await pumpHostLook(
            tester,
            look,
            size: size,
            screen: Builder(builder: (context) => hostFrameBuilder(context, const NightStartScreen(seed: 7))),
          );
          fake.removeController('p1');
          fake.removeController('p2');
          fake.emit();
          await tester.pumpAndSettle();
          expect(find.text(_waiting), findsOneWidget, reason: '$look at $size');
          expect(tester.takeException(), isNull, reason: '$look at $size: the pair shrinks instead of overflowing');
        }
      });
    });

    testWidgets('a live pair keeps each button as wide as its own content, edge to edge, in every look', (
      tester,
    ) async {
      await forEachLook(tester, (look) async {
        for (final size in const [_tvSize, Size(640, 360)]) {
          await tester.pumpWidget(const SizedBox.shrink());
          await pumpHostLook(
            tester,
            look,
            size: size,
            screen: Builder(builder: (context) => hostFrameBuilder(context, const NightStartScreen(seed: 7))),
          );
          await tester.pumpAndSettle();
          final race = find.byKey(const Key('nightShapeRace'));
          final bumper = find.byKey(const Key('nightBumper'));
          final pair = tester.getRect(find.byType(NightFooterButtons));
          final context = tester.element(find.byType(NightFooterButtons));
          final where = '$look at $size';
          expect(
            tester.renderObject<RenderBox>(race).size.width,
            closeTo(nightFooterButtonWidthFor(context, 'Shape Race'), 0.5),
            reason: where,
          );
          expect(
            tester.renderObject<RenderBox>(bumper).size.width,
            closeTo(nightFooterButtonWidthFor(context, 'Bumper Round'), 0.5),
            reason: where,
          );
          expect(tester.getRect(bumper).right, closeTo(pair.right, 0.5), reason: '$where: the pair ends at its edge');
        }
      });
    });

    testWidgets('the first phone to pair while the card is open makes the buttons live, with no tap', (tester) async {
      final (:container, :roster, prefs: _) = await _openCard(tester);
      roster.put([nightPlayer('p1', 1, 'Mia')]);
      await tester.pump();
      expect(find.text(_waiting), findsNothing);
      expect(find.text('Shape Race'), findsOneWidget);
      expect(_isOff(tester, 'nightShapeRace'), isFalse);
      expect(_isOff(tester, 'nightBumper'), isFalse);
      expect(container.read(partyNightProvider), isNull, reason: 'going live starts nothing');
    });

    testWidgets('a phone that drops and returns on the card: waiting, then live again', (tester) async {
      final (container: _, :roster, prefs: _) = await _openCard(tester, players: [nightPlayer('p1', 1, 'Mia')]);
      expect(_isOff(tester, 'nightShapeRace'), isFalse, reason: 'one player is live');
      roster.put(const []);
      await tester.pump();
      expect(find.text(_waiting), findsOneWidget);
      expect(_isOff(tester, 'nightShapeRace'), isTrue);
      roster.put([nightPlayer('p1', 1, 'Mia')]);
      await tester.pump();
      expect(_isOff(tester, 'nightShapeRace'), isFalse);
    });

    testWidgets('the host state changing under the open card (the provider read again) moves the buttons', (
      tester,
    ) async {
      final fake = await pumpHost(tester, screen: const NightStartScreen(seed: 7));
      fake.state = HostViewState(
        hostName: fake.state.hostName,
        host: const HostSnapshot(running: true, pairingCode: '0427', controllers: []),
      );
      fake.emit();
      await tester.pumpAndSettle();
      expect(find.text(_waiting), findsOneWidget, reason: 'the host lists no phone');
      expect(_isOff(tester, 'nightShapeRace'), isTrue);

      fake.state = withController(fake.state, phoneInfo('p1', 1));
      fake.emit();
      await tester.pumpAndSettle();
      expect(find.text(_waiting), findsNothing, reason: 'a phone listed later is a seat');
      expect(_isOff(tester, 'nightShapeRace'), isFalse);
    });

    testWidgets('a phone host whose own seat joins after the card opened goes live', (tester) async {
      final (container: _, :roster, prefs: _) = await _openCard(tester);
      expect(_isOff(tester, 'nightShapeRace'), isTrue);
      roster.put([const GamePlayer(id: 'local', number: 1, local: true)]);
      await tester.pump();
      expect(_isOff(tester, 'nightShapeRace'), isFalse);
    });

    testWidgets('a Quick night with no player stays off and starts nothing', (tester) async {
      final (:container, roster: _, prefs: _) = await _openCard(tester);
      await tester.tap(find.byKey(const Key('nightShapeRace')), warnIfMissed: false);
      await tester.tap(find.byKey(const Key('nightBumper')), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(container.read(partyNightProvider), isNull);
      expect(container.read(cityNightProvider), isNull);
      expect(find.byType(NightStartScreen), findsOneWidget, reason: 'no route opened');
    });

    testWidgets('the picked footer button waits too, in both looks, and goes live with the first seat', (tester) async {
      for (final look in HostLook.values) {
        if (look != HostLook.values.first) await tester.pumpWidget(const SizedBox.shrink());
        final (container: _, :roster, prefs: _) = await _openCard(tester, look: look, picker: NightPicker.director);
        expect(find.byKey(const Key('nightStartPick')), findsOneWidget);
        expect(find.text(_waiting), findsOneWidget, reason: '$look: the picked button says what it waits for');
        expect(_isOff(tester, 'nightStartPick'), isTrue, reason: '$look: off');
        roster.put([nightPlayer('p1', 1, 'Mia')]);
        await tester.pump();
        expect(_isOff(tester, 'nightStartPick'), isFalse, reason: '$look: live');
        expect(find.text('Start the night'), findsOneWidget, reason: '$look: its own label back');
      }
    });

    testWidgets('City Rush waits the same way', (tester) async {
      final (:container, roster: _, prefs: _) = await _openCard(tester, picker: NightPicker.director, cityRush: true);
      expect(_isOff(tester, 'nightStartPick'), isTrue);
      expect(container.read(cityNightProvider), isNull);
    });
  });

  group('starting the night', () {
    testWidgets('a double tap starts one night and one route', (tester) async {
      final (:container, roster: _, :prefs) = await _openCard(tester, players: _two);
      // Two presses before the first route is built: the second reaches the handler as a second tap in one frame does.
      _button(tester, 'nightShapeRace').onPressed!();
      _button(tester, 'nightShapeRace').onPressed!();
      await tester.pumpAndSettle();
      expect(container.read(partyNightProvider), isNotNull);
      expect(prefs.containsKey(_saveKey), isTrue, reason: 'the night is saved');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(ShapeRaceScreen), findsNothing, reason: 'one Back leaves the one route the tap opened');
      expect(find.byType(NightStartScreen), findsOneWidget);
      expect(container.read(partyNightProvider), isNull, reason: 'the unplayed night is dropped (B-032)');
    });

    testWidgets('a City start that throws saves no night, leaves it null, and the next tap starts clean', (
      tester,
    ) async {
      final (:container, roster: _, :prefs) = await _openCard(
        tester,
        players: _two,
        cityRush: true,
        overrides: [cityNightProvider.overrideWith(_ThrowsOnce.new)],
      );
      final errors = <Object>[];
      runZonedGuarded(() => _button(tester, 'nightShapeRace').onPressed!(), (error, _) => errors.add(error));
      await tester.pump();
      expect(errors, [isStateError], reason: 'the refused start surfaces, as it did');
      expect(container.read(partyNightProvider), isNull, reason: 'no night stands on a refused city start');
      expect(prefs.containsKey(_saveKey), isFalse, reason: 'and none is saved');
      expect(container.read(cityNightProvider), isNull);

      await tester.tap(find.byKey(const Key('nightShapeRace')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(container.read(partyNightProvider), isNotNull, reason: 'the guard was released, the next tap starts');
      expect(container.read(cityNightProvider), isNotNull);
      expect(prefs.containsKey(_saveKey), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
    });

    testWidgets('the host log says the card opened and the start was pressed, with the roster size only', (
      tester,
    ) async {
      final (:container, roster: _, prefs: _) = await _openCard(tester, players: _two, cityRush: true);
      // The card opened on the empty roster, and the players joined after it.
      expect(_hostLog(container), contains('Start card: roster 0'));
      await tester.tap(find.byKey(const Key('nightShapeRace')));
      await tester.pumpAndSettle();
      expect(_hostLog(container), contains('Start the night: roster 2, city created yes'));
      final text = _hostLog(container).join('\n');
      expect(text.contains('Mia') || text.contains('p1'), isFalse, reason: 'no names, no codes');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
    });

    testWidgets('a Quick start logs that no city night was created', (tester) async {
      final (:container, roster: _, prefs: _) = await _openCard(tester, players: _two);
      await tester.tap(find.byKey(const Key('nightShapeRace')));
      await tester.pumpAndSettle();
      expect(_hostLog(container), contains('Start the night: roster 2, city created no'));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
    });
  });

  group('PartyNight.start order', () {
    ({ProviderContainer container, FakePrefs prefs, TestRoster roster}) setUpNight({required bool cityRush}) {
      final prefs = FakePrefs();
      final container = ProviderContainer(
        overrides: [prefsProvider.overrideWithValue(prefs), gamePlayersProvider.overrideWith(TestRoster.new)],
      );
      addTearDown(container.dispose);
      container.read(nightSettingsProvider.notifier).update(_settings(picker: NightPicker.host, cityRush: cityRush));
      return (container: container, prefs: prefs, roster: container.read(gamePlayersProvider.notifier) as TestRoster);
    }

    test('a City night with no player is refused, and no party night is set or saved', () {
      final (:container, :prefs, roster: _) = setUpNight(cityRush: true);
      expect(
        () => container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards),
        throwsA(anything),
        reason: 'the city rules take 1 to 8 players',
      );
      expect(container.read(partyNightProvider), isNull, reason: 'the state stays null');
      expect(prefs.containsKey(_saveKey), isFalse, reason: 'nothing is saved');
      expect(container.read(cityNightProvider), isNull);
    });

    test('a City night starts with its city night, and both stand', () {
      final (:container, :prefs, :roster) = setUpNight(cityRush: true);
      roster.put(_two);
      container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
      expect(container.read(partyNightProvider), isNotNull);
      expect(container.read(cityNightProvider), isNotNull);
      expect(prefs.containsKey(_saveKey), isTrue);
    });

    test('after a refused start the next start on a roster of two starts clean', () {
      final (:container, :prefs, :roster) = setUpNight(cityRush: true);
      final night = container.read(partyNightProvider.notifier);
      expect(() => night.start(length: NightLength.five, awards: threeAwards), throwsA(anything));
      roster.put(_two);
      night.start(length: NightLength.five, awards: threeAwards);
      expect(container.read(partyNightProvider), isNotNull);
      expect(prefs.containsKey(_saveKey), isTrue);
    });

    test('a night already running is left as it is', () {
      final (:container, prefs: _, :roster) = setUpNight(cityRush: false);
      roster.put(_two);
      final night = container.read(partyNightProvider.notifier)..start(length: NightLength.three, awards: threeAwards);
      final first = container.read(partyNightProvider);
      night.start(length: NightLength.five, awards: threeAwards);
      expect(container.read(partyNightProvider), same(first));
    });
  });

  group('a save from m17.4', () {
    test(
      'a night saved at round 0 with no city night key is dropped at round 0, because load needs a round played',
      () {
        final prefs = FakePrefs()..saved[_saveKey] = jsonEncode(_m174Save);
        expect(NightSave(prefs).load(), isNull, reason: 'round 0 is a night nobody played (B-032)');
        expect(prefs.containsKey(_saveKey), isFalse, reason: 'and the save is cleared');

        prefs.saved[_saveKey] = jsonEncode({..._m174Save, 'round': 1});
        expect(
          NightSave(prefs).load(),
          isNotNull,
          reason: 'the same save with a round played reads back: round was the gate',
        );
      },
    );
  });
}
