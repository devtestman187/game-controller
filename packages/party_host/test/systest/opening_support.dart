import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_audio_provider.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/night_vote.dart';
import 'package:party_host/testing.dart';

import '../support/fake_city_audio_backend.dart';
import '../support/host_harness.dart';
import '../support/night_harness.dart';

/// Support for the opening1a system cases (OP1-OP13). The contract the opening is built to is in the docs: the keys
/// below, the words, and the prefs key [openingSeenKey]. Everything here drives the REAL start card through
/// `_startNight`; remote phones are the fake host's controllers (no WebSocket), so traffic to them is counted by type
/// on the [FakeGameHost].

const openingScreenKey = Key('openingScreen');
const openingSkipKey = Key('openingSkip');
const openingShortKey = Key('openingShort');
const showIntroKey = Key('nightShowIntro');

/// The prefs key that is true only once the long version ran to its end.
const openingSeenKey = 'opening.longSeen';

const openingNextKey = Key('openingNext');

/// The old timed lengths in seconds; kept only for files that still name them (no beat ends by time any more).
const openingLongS = 20;
const openingShortS = 8;

/// The long version has 4 cards and the short one 1; no card ends by time, only Next steps (or Skip ends).
const openingLongCards = 4;
const openingShortCards = 1;

const cityRushNight = NightSettings(length: NightLength.five, cityRush: true, picker: NightPicker.host);
const quickNight = NightSettings(picker: NightPicker.host);

/// A vote as picker over the Bumper Round's maps only, with City Rush on: the voted game is the Bumper Round.
const voteNight = NightSettings(
  length: NightLength.five,
  cityRush: true,
  picker: NightPicker.vote,
  pool: {'bumperRound'},
);

/// The rotating picker: game 1 is not known when the night starts.
const rotatingNight = NightSettings(length: NightLength.five, cityRush: true, picker: NightPicker.rotating);

/// What one test holds: the app's fake host, the presence wired to the app's away signal, and the City audio backend.
final class OpeningRig {
  OpeningRig(this.fake, this.presence, this.clock, this.backend);

  final FakeHostService fake;
  final HostPresence presence;
  final FakeCityAudioBackend backend;
  final MsClock clock;
}

final class MsClock {
  int ms = 0;
}

/// Nobody votes, so the vote settles by chance on a pool of one game.
Override noVotes() => voteStarterProvider.overrideWithValue((setup, duration) => null);

/// A night's start card with [players] players, on a TV host (remote phones only) or, with [phoneHost], a host that
/// plays too (its own local player, and [players] - 1 remote phones). The settings are saved first; the presence is wired
/// as the apps wire it, and the City audio backend is a fake.
Future<OpeningRig> openOpeningNight(
  WidgetTester tester, {
  int players = 4,
  bool phoneHost = false,
  NightSettings settings = cityRushNight,
  List<Override> overrides = const [],
  Size size = const Size(960, 540),
}) async {
  final awayProxy = ValueNotifier<bool>(false);
  addTearDown(awayProxy.dispose);
  final backend = FakeCityAudioBackend();
  final fake = await pumpHost(
    tester,
    screen: const StubHome(),
    size: size,
    overrides: [
      hostAwayProvider.overrideWithValue(awayProxy),
      cityAudioBackendProvider.overrideWithValue(backend),
      ...overrides,
    ],
  );
  restoreLifecycle(tester);
  // The sample state's two phones are not the roster: start from none, then seat who the case needs.
  fake.removeController('p1');
  fake.removeController('p2');
  final ids = <String>[];
  var number = 1;
  if (phoneHost) {
    final own = fake.gameHost.addLocalPlayer(nickname: 'Host');
    ids.add(own.id);
    number++;
  }
  for (; number <= players; number++) {
    fake.state = withController(fake.state, phoneInfo('p$number', number));
    ids.add('p$number');
  }
  fake.emit();
  await neutral(tester, fake, ids);
  final clock = MsClock();
  final presence = HostPresence(
    host: fake,
    nowMs: () => clock.ms,
    onAbandon: () => abandonRound(tester.element(find.byType(StubHome, skipOffstage: false))),
  );
  addTearDown(presence.dispose);
  presence.away.addListener(() => awayProxy.value = presence.away.value);
  appContainer(tester).read(nightSettingsProvider.notifier).update(settings);
  await openNight(tester);
  return OpeningRig(fake, presence, clock, backend);
}

ProviderContainer app(WidgetTester tester) => appContainer(tester);

/// Fake time passes in [step]s so timers and tickers see frames, as a running app does.
Future<void> elapse(WidgetTester tester, Duration total, {Duration step = const Duration(milliseconds: 250)}) async {
  var left = total;
  while (left > Duration.zero) {
    final now = left < step ? left : step;
    await tester.pump(now);
    left -= now;
  }
}

Future<void> elapseS(WidgetTester tester, num seconds) =>
    elapse(tester, Duration(milliseconds: (seconds * 1000).round()));

/// Taps Next [cards] times (the long version is [openingLongCards], the short one [openingShortCards]); the last tap
/// ends the opening (ranToEnd), and the route's pop is let finish.
Future<void> nextThroughCards(WidgetTester tester, {int cards = openingLongCards}) async {
  for (var i = 0; i < cards; i++) {
    await tester.tap(find.byKey(openingNextKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }
  await tester.pump(const Duration(milliseconds: 500));
}

Finder get openingScreen => find.byKey(openingScreenKey);

/// Pumps (up to [maxS] seconds) until the opening's screen is up; true when it showed. The caller's own clock for the
/// opening starts here, to within one step.
Future<bool> waitForOpening(WidgetTester tester, {int maxS = 6}) async {
  for (var i = 0; i < maxS * 4; i++) {
    if (openingScreen.evaluate().isNotEmpty) return true;
    await tester.pump(const Duration(milliseconds: 250));
  }
  return openingScreen.evaluate().isNotEmpty;
}

/// The first stop a night opened once the opening is gone: 'GameScreen' (the Bumper Round), 'PuzzleScreen' (Shape
/// Race) or 'RallyReadyScreen' (Wind-Up Rally's race room with its Start, which the director can pick for round 1),
/// or '' while the opening still shows or not exactly one of them is up.
String firstStopKind() {
  if (openingScreen.evaluate().isNotEmpty) return '';
  final kinds = <String>[
    for (final _ in find.byType(GameScreen).evaluate()) 'GameScreen',
    for (final _ in find.byType(PuzzleScreen).evaluate()) 'PuzzleScreen',
    for (final _ in find.byKey(const Key('rallyStart')).evaluate()) 'RallyReadyScreen',
  ];
  return kinds.length == 1 ? kinds.single : '';
}

/// Taps the start card's Bumper Round and lets only the route's push finish: no settle, so the opening's clock is not run.
Future<void> tapBumper(WidgetTester tester) async {
  await tapVisible(tester, find.byKey(const Key('nightBumper')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

/// The start card's Shape Race button, as [tapBumper].
Future<void> tapShapeRace(WidgetTester tester) async {
  await tapVisible(tester, find.byKey(const Key('nightShapeRace')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

/// The picked-games start button (director, vote, rotating ...).
Future<void> tapStartPick(WidgetTester tester) async {
  await tapVisible(tester, find.byKey(const Key('nightStartPick')));
  await tester.pump();
}

/// The opening's own beat for [tapBumper], then shows it: expects the screen to come up.
Future<void> startAndSeeOpening(WidgetTester tester) async {
  await tapBumper(tester);
  expect(await waitForOpening(tester), isTrue, reason: 'Start the night shows the opening (Key openingScreen)');
}

/// A system back (the Android back key or the TV remote's Back).
Future<void> systemBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> escapeKey(WidgetTester tester) async {
  await tester.sendKeyEvent(LogicalKeyboardKey.escape);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> tapSkip(WidgetTester tester) async {
  await tester.tap(find.byKey(openingSkipKey));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

/// Game 1 as the Bumper Round opens it: the Arena's waiting card.
void expectGameOneOpen(WidgetTester tester) {
  expect(openingScreen, findsNothing, reason: 'the opening is gone');
  expect(find.byType(GameScreen), findsOneWidget, reason: 'game 1 (the Bumper Round) opens as today');
}

/// The night and the City night are both kept (not dropped).
void expectNightKept(WidgetTester tester) {
  expect(app(tester).read(partyNightProvider), isNotNull, reason: 'the night is kept, not dropped');
  expect(app(tester).read(cityNightProvider), isNotNull, reason: 'the City night is kept, not cleared');
}

/// Backs out of game 1 to the start card (B-032: the unplayed night is dropped), ready for another start.
Future<void> backOutToStartCard(WidgetTester tester) async {
  await escapeKey(tester);
  await tester.pumpAndSettle();
  // The opening's theme fades out over 1 s, and the lobby's loop waits for the fade to end.
  await tester.pump(const Duration(seconds: 1));
  await tester.pump();
  expect(find.byType(NightStartScreen), findsOneWidget, reason: 'back on the start card');
  expect(app(tester).read(partyNightProvider), isNull, reason: 'the unplayed night is dropped (B-032)');
}

/// How many messages of each kind the fake host sent to the phones (the types no start card sends in a City Rush
/// night's first minute): a control for what the phones hear during the opening.
Map<String, int> phoneTraffic(FakeHostService fake) {
  final host = fake.gameHost;
  return {
    'viewStarts': host.viewStarts.length,
    'frames': host.frames.length,
    'viewEnds': host.viewEnds.length,
    'shownResults': host.shownResults.length,
    'shownNightEnds': host.shownNightEnds.length,
    'hostAways': host.hostAways.length,
    'haptics': fake.haptics.length,
    'asks': host.asks.length,
    'goOnWithouts': host.goOnWithouts.length,
  };
}
