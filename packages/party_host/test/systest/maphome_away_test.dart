import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/testing.dart';
import 'package:protocol/protocol.dart';

import '../support/host_harness.dart';
import '../support/night_harness.dart';

/// MH15 (map-home Part C): the host phone hidden for 35 s, past the 30 s grace, in game 1 of a City Rush night: from
/// the game's start card, and from round 1 itself. The night must still be there when the host is back. The rig is
/// night_host_away_test.dart's: a [HostPresence] on an injected clock, wired to [abandonRound] as the phone host does.

/// The text the host sees when a game in the night ended because they were away.
const _awayLine = 'The game ended because you were away too long.';

const _cityRush = NightSettings(length: NightLength.five, cityRush: true, picker: NightPicker.host);

/// The hidden time in ms: 35 s, past the 30 s grace.
const _awayMs = 35000;

final class _Rig {
  _Rig(this.fake, this.presence, this.clock);

  final FakeHostService fake;
  final HostPresence presence;
  final _Clock clock;
}

final class _Clock {
  int ms = 0;
}

/// A City Rush night's start card with one player, and the presence wired in as the phone host wires it.
Future<_Rig> _openNightApp(WidgetTester tester) async {
  final awayProxy = ValueNotifier<bool>(false);
  addTearDown(awayProxy.dispose);
  final fake = await pumpHost(
    tester,
    screen: const StubHome(),
    overrides: [hostAwayProvider.overrideWithValue(awayProxy)],
  );
  await neutral(tester, fake, ['p1']);
  final clock = _Clock();
  final presence = HostPresence(
    host: fake,
    nowMs: () => clock.ms,
    onAbandon: () => abandonRound(tester.element(find.byType(StubHome, skipOffstage: false))),
  );
  addTearDown(presence.dispose);
  presence.away.addListener(() => awayProxy.value = presence.away.value);
  appContainer(tester).read(nightSettingsProvider.notifier).update(_cityRush);
  await openNight(tester);
  return _Rig(fake, presence, clock);
}

/// Hides the app, leaves it hidden for [_awayMs], and brings it back; then lets the screens settle.
Future<void> _hostAway(WidgetTester tester, _Rig rig) async {
  rig.presence.hidden();
  await tester.pump();
  rig.clock.ms += _awayMs;
  await rig.presence.shown();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

/// A City Rush night shows its opening before game 1: Skip it.
Future<void> _skipOpening(WidgetTester tester) async {
  final skip = find.byKey(const Key('openingSkip'));
  if (skip.evaluate().isEmpty) return;
  await tester.tap(skip);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

/// The start card's Bumper Round, ready and under way.
Future<void> _startBumper(WidgetTester tester, _Rig rig) async {
  await tapVisible(tester, find.byKey(const Key('nightBumper')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await _skipOpening(tester);
  await readyUp(tester, rig.fake);
  await roundStarted(tester);
}

/// Plays the Arena round out to its results card.
Future<void> _playArenaOut(WidgetTester tester) async {
  while (arenaSnapshot(tester).timeLeftMs! > 0) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

ProviderContainer _app(WidgetTester tester) => appContainer(tester);

void _expectNightKept(WidgetTester tester) {
  final night = _app(tester).read(partyNightProvider);
  expect(night, isNotNull, reason: 'the night is kept, not dropped');
  expect(night!.round, 0, reason: 'the night is still at game 1');
  expect(_app(tester).read(cityNightProvider), isNotNull, reason: 'the City night is kept, not cleared');
}

void main() {
  group('MH15: the host phone away 35 s in game 1', () {
    testWidgets('from the start card the night is still there and game 1 plays on', (tester) async {
      final rig = await _openNightApp(tester);
      expect(find.byType(NightStartScreen), findsOneWidget, reason: 'game 1\'s start card is up');

      // The night and the City night are made when game 1 starts, so before it neither exists: the away leaves that as is.
      final cityBefore = _app(tester).read(cityNightProvider);
      final nightBefore = _app(tester).read(partyNightProvider);

      await _hostAway(tester, rig);

      expect(find.byType(NightStartScreen), findsOneWidget, reason: 'the host is back on the start card');
      expect(find.byType(GamesScreen), findsNothing, reason: 'not the game picker');
      expect(_app(tester).read(cityNightProvider), cityBefore, reason: 'the City night is as it was');
      expect(_app(tester).read(partyNightProvider), nightBefore, reason: 'the night is as it was');
      expect(rig.fake.gameHost.hostAways, [30, null], reason: 'the phones hear that the host is back');
      expect(rig.fake.gameHost.viewEnds, isEmpty, reason: 'no game was running, so no view_end');

      await _startBumper(tester, rig);
      await _playArenaOut(tester);
      await tester.tap(find.byKey(const Key('next')));
      await navigated(tester);
      expect(find.byType(NightScoreboardScreen), findsOneWidget, reason: 'game 1 counted');
      expect(_app(tester).read(partyNightProvider)!.round, 1);
    });

    testWidgets('from round 1 the night is kept, the start card is back, and Start plays game 1 again', (tester) async {
      final rig = await _openNightApp(tester);
      await _startBumper(tester, rig);
      expect(find.byKey(const Key('arena')), findsOneWidget, reason: 'game 1 is playing');

      await _hostAway(tester, rig);

      _expectNightKept(tester);
      expect(find.byType(GamesScreen), findsNothing, reason: 'not the game picker');
      expect(find.byType(NightStartScreen), findsOneWidget, reason: 'back on the night\'s start card');
      expect(find.text(_awayLine), findsOneWidget, reason: 'the host is told why');
      expect(rig.fake.gameHost.viewEnds.last.reason, ViewEndReason.abandoned);
      expect(rig.fake.gameHost.hostAways, [30, null]);

      await _startBumper(tester, rig);
      await _playArenaOut(tester);
      await tester.tap(find.byKey(const Key('next')));
      await navigated(tester);
      expect(find.byType(NightScoreboardScreen), findsOneWidget, reason: 'the replayed game 1 counted');
      expect(_app(tester).read(partyNightProvider)!.round, 1);
      expect(_app(tester).read(cityNightProvider)!.gamesPlayed, 1);
    });
  });
}
