import 'dart:convert';
import 'dart:io';

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/testing.dart';
import 'package:puzzle_game/puzzle_game.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:test_game/test_game.dart';

/// The fake sound player the last [pumpHost] mounted.
late FakeSoundPlayer sounds;

/// The fake screen-awake adapter the last [pumpHost] mounted.
late FakeScreenAwake awake;

/// Puts the app back to resumed once the test ends, however it left it: the
/// music of a later test then starts where it should. The binding checks the
/// system's moves in debug, so the walk is the one Android makes.
void restoreLifecycle(WidgetTester tester) {
  addTearDown(() {
    final binding = tester.binding;
    if (binding.lifecycleState == AppLifecycleState.paused) {
      binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    }
    if (binding.lifecycleState == AppLifecycleState.hidden) {
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    }
    if (binding.lifecycleState != AppLifecycleState.resumed) {
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    }
  });
}

/// Night settings whose picker is the host, as before the night director became the default: the tests that
/// are about the host-picks start card keep it, and one that wants another picker overrides it.
final class HostPicksNightSettings extends NightSettingsNotifier {
  @override
  NightSettings build() => const NightSettings(picker: NightPicker.host);
}

/// The override that gives a harness the host-picks settings.
final hostPicksOverride = nightSettingsProvider.overrideWith(HostPicksNightSettings.new);

/// The time the harness's clock says: midday, so the look is Sunny unless a
/// test overrides [lookClockProvider] with a time of its own (M13).
final harnessNow = DateTime(2026, 11, 8, 12);

/// Mounts [screen] the way a host app does: inside the look and
/// [ControllerMenus], with every platform input replaced by a fake. A host
/// app's home screen comes from the app; the tests here start on [StubHome].
/// [clock] is the device's time for Auto's palette, [harnessNow] by default.
///
/// [framed] puts the app in the host frame (HostFrame, as both host apps do),
/// for a test that draws a screen at a phone size without its scroll net.
///
/// [hostPicks] gives the night settings whose picker is the host ([hostPicksOverride]); a test that wants the app's
/// own default passes false, since a provider can be overridden only once.
///
/// [stillSky] puts a [ToyStillSky] above the app, as every widget test that
/// settles needs (the sky drifts for as long as a menu is open): a test about
/// the drift itself passes false, and settles by pumping instead.
Future<FakeHostService> pumpHost(
  WidgetTester tester, {
  required Widget screen,
  Size size = const Size(960, 540),
  bool? consent = true,
  List<Map<String, Object?>> sessions = const [],
  List<Override> overrides = const [],
  DateTime Function()? clock,
  bool stillSky = true,
  PuzzleLibrary? library,
  bool framed = false,
  bool hostPicks = true,
}) async {
  sounds = FakeSoundPlayer();
  awake = FakeScreenAwake();
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final fake = FakeHostService(sampleState(), consent: consent);
  fake.stats.summaries.addAll(sessions);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        puzzleLibraryProvider.overrideWith((ref) => library ?? testPuzzles()),
        // The Arena's maps, read from the files as its assets are.
        arenaMapLibraryProvider.overrideWith((ref) => testMaps()),
        hostServiceProvider.overrideWithValue(fake),
        soundPlayerProvider.overrideWithValue(sounds),
        screenAwakeProvider.overrideWithValue(awake),
        lookClockProvider.overrideWithValue(clock ?? () => harnessNow),
        if (hostPicks) hostPicksOverride,
        ...overrides,
      ],
      child: Shortcuts(
        // The TV app's own keys, so the tests press what the remote presses.
        shortcuts: hostActivateShortcuts,
        child: stillSky
            ? ToyStillSky(
                child: _HarnessApp(screen: screen, framed: framed),
              )
            : _HarnessApp(screen: screen, framed: framed),
      ),
    ),
  );
  if (stillSky) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }
  return fake;
}

/// The apps' root, as both of them build it (M13): the look over the
/// MaterialApp, which takes the theme made from it, and the look's own route
/// observer, so a page's push or pop works the palette out again. It's a phone
/// look (the menu sizes and the phone's type).
class _HarnessApp extends ConsumerWidget {
  const _HarnessApp({required this.screen, this.framed = false});

  final Widget screen;

  /// Whether the app draws in the host frame, as the TV and the phone host do.
  final bool framed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ref.watch(toyLookProvider);
    return ToyLookScope(
      look: look,
      child: MaterialApp(
        title: 'Thumb Party host',
        // The shipped app hides the debug banner; a screenshot taken here must
        // not show it over the header's code chip (seatfit).
        debugShowCheckedModeBanner: false,
        theme: toyTheme(look),
        navigatorObservers: [ref.watch(toyLookRouteObserverProvider)],
        // The phones work every screen like the remote (PRD v2 T21), and a
        // touch-first host's thumbs take a focus look away (m12 bug 1107f).
        builder: (context, child) {
          final menus = HostFocusScope(child: ControllerMenus(child: child!));
          return CityBoardTimeRoot(child: framed ? hostFrameBuilder(context, menus) : menus);
        },
        home: screen,
      ),
    );
  }
}

/// Stands in for a host app's home screen: one Play button that opens the
/// game picker under its route name, as the TV app's main screen does. It
/// watches the games' sounds and the phone-joined cue, as every host app's
/// main screen does.
class StubHome extends ConsumerWidget {
  const StubHome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(gameSoundsProvider);
    ref.watch(playerJoinedProvider);
    return Scaffold(
      key: const Key('home'),
      body: Center(
        child: HostButton(
          key: const Key('openPlay'),
          label: 'Play',
          icon: Icons.sports_esports_outlined,
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              settings: const RouteSettings(name: gamesRouteName),
              builder: (_) => const GamesScreen(),
            ),
          ),
        ),
      ),
    );
  }
}

/// Scrolls a button into view first: some screens scroll at TV size.
Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
}

/// Shape Race's pick → the best-times board (M14 f1). The pick's list scrolls
/// once every level has puzzles, and a list builds only what it shows, so the
/// button under the levels is scrolled to before it is tapped.
Future<void> openBestTimes(WidgetTester tester) async {
  final button = find.byKey(const Key('openBestTimes'));
  await tester.scrollUntilVisible(button, 200);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

/// Home → Play → Arena → the waiting card, with every joined phone ready and
/// the round under way: the 3-2-1 beat and the pause's start grace are past
/// when it returns (M14 b2, design section 8).
Future<void> openArena(WidgetTester tester, FakeHostService fake) async {
  await openArenaCard(tester);
  await readyUp(tester, fake);
  await roundStarted(tester);
}

/// Home → Play → Arena, stopping at the waiting card.
Future<void> openArenaCard(WidgetTester tester) async {
  await tapVisible(tester, find.byKey(const Key('openPlay')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('pickArena')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

/// The card's start, the 3-2-1 beat and the pause's start grace, in frames a
/// real round gets them in: the field is in play when it returns.
Future<void> roundStarted(WidgetTester tester) async {
  for (var i = 0; i < 50; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Every joined phone readies itself on the waiting card, as a player does: the
/// round starts once all of them have. A phone works the card through the menus
/// (M14 bugs B-013), so its own row — the card's Start button — takes the focus
/// before its A; the host device's own player, which the menus leave alone, has
/// its pad read by the card. The A a phone already holds was pressed for
/// another screen, so it is let go first: the card readies a phone on a press of
/// its own. Every pad is left as it was found.
Future<void> readyUp(WidgetTester tester, FakeHostService fake) async {
  for (final p in fake.gameHost.players) {
    if (p.simulated) continue;
    if (!p.local) await focusRow(tester, p.id);
    final held = fake.gameHost.gamepad(p.id);
    fake.gameHost.setGamepad(p.id, _letGoOfA(held));
    await tester.pump(const Duration(milliseconds: 16));
    fake.gameHost.setGamepad(p.id, held.withButtons({GamepadButton.a}));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));
    fake.gameHost.setGamepad(p.id, held);
    await tester.pump(const Duration(milliseconds: 16));
  }
}

/// Puts the focus on [id]'s row on the Arena's waiting card, the button that
/// readies that player, as the directions would.
Future<void> focusRow(WidgetTester tester, String id) async {
  final row = find.byKey(Key('arenaPlayer-$id'));
  if (row.evaluate().isEmpty) return;
  Focus.of(tester.element(focusText('arenaPlayer-$id'))).requestFocus();
  await tester.pump();
}

/// [held] with A let go, so the press after it is a press the card sees.
GamepadState _letGoOfA(GamepadState held) => GamepadState(
  buttons: {...held.buttons}..remove(GamepadButton.a),
  leftX: held.leftX,
  leftY: held.leftY,
  rightX: held.rightX,
  rightY: held.rightY,
  tiltX: held.tiltX,
  tiltY: held.tiltY,
  mode: held.mode,
);

/// The snapshot the field is drawing now (M14 b2): its map, its mode and its
/// clock, as the rules left them.
ArenaSnapshot arenaSnapshot(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(find.byKey(const Key('arena')));
  return (paint.painter! as ArenaPainter).s;
}

/// Home → Play → Shape Race.
Future<void> openShapeRace(WidgetTester tester) async {
  await tapVisible(tester, find.byKey(const Key('openPlay')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('pickShapeRace')));
  await tester.pumpAndSettle();
}

/// Home → Play → Shape Race → the house puzzle's join screen.
Future<void> openJoin(WidgetTester tester) async {
  await openShapeRace(tester);
  await tester.tap(find.byKey(const Key('puzzle-house')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

/// From the join screen: P1 joins the left side and starts the round.
Future<void> startRound(WidgetTester tester, FakeHostService fake) async {
  await press(tester, fake, 'p1', GamepadButton.a);
  await press(tester, fake, 'p1', GamepadButton.a);
  await navigated(tester);
}

/// From the join screen with both phones on the roster: P1 takes the left
/// side, P2 the right, and P1 starts the race.
Future<void> startRace(WidgetTester tester, FakeHostService fake) async {
  await press(tester, fake, 'p1', GamepadButton.a);
  await press(tester, fake, 'p2', GamepadButton.a);
  await press(tester, fake, 'p1', GamepadButton.start);
  await navigated(tester);
}

/// Home → Play → Shape Race → the house puzzle, with P1 on the left and P2 on
/// the right: a race is running when it returns. [size] and [clock] are
/// [pumpHost]'s.
Future<FakeHostService> openRace(
  WidgetTester tester, {
  List<Override> overrides = const [],
  Size size = const Size(960, 540),
  DateTime Function()? clock,
}) async {
  final fake = await pumpHost(tester, screen: const StubHome(), overrides: overrides, size: size, clock: clock);
  fake.state = withController(fake.state, phoneInfo('p2', 2));
  fake.emit();
  await neutral(tester, fake, ['p1', 'p2']);
  await openJoin(tester);
  await startRace(tester, fake);
  return fake;
}

/// The round's clock in ms, as the rules left it (Shape Race's first board).
int timeLeftMs(WidgetTester tester) =>
    tester.state<PuzzlePlayViewState>(find.byType(PuzzlePlayView)).snapshot.boards.first.timeLeftMs;

/// Puts [id]'s phone away, at the host clock's zero unless the test set it,
/// and lets the screens hear it: the round waits for that player.
Future<void> holdSlot(WidgetTester tester, FakeHostService fake, String id) async {
  fake.gameHost.clockMs ??= 0;
  fake.gameHost.setAway(id, isAway: true);
  await tester.pump();
  await tester.pump();
}

/// Puts every piece of [side]'s board in place by hand, so the round ends on
/// the steps after it. Returns the play view's match.
PuzzleMatch lockEveryPiece(WidgetTester tester, {PuzzleSide side = PuzzleSide.left}) {
  final match = tester.state<PuzzlePlayViewState>(find.byType(PuzzlePlayView)).match;
  final game = match.gameOf(side);
  for (var i = 0; i < game.pieces.length; i++) {
    game.pieces[i]
      ..state = PieceState.locked
      ..pos = game.targetAt(i);
  }
  return match;
}

/// The frames the rules need to see the end and show the results: a 16 ms
/// frame can pass without one of their 1/60 s steps. A finished picture
/// celebrates first, so the results card is up only after its 2.5 s (design
/// 3a); a round that ran out of time has nothing to celebrate.
Future<void> endRound(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
  await tester.pump(const Duration(milliseconds: Celebration.totalMs));
  await tester.pump();
}

/// A phone's buttons, read by the menus two frames later.
Future<void> phone(WidgetTester tester, FakeHostService fake, String id, Set<GamepadButton> buttons) async {
  fake.gameHost.setGamepad(id, GamepadState(buttons: buttons, mode: InputMode.dpad));
  await tester.pump(const Duration(milliseconds: 16));
  await tester.pump(const Duration(milliseconds: 16));
}

/// A press: the button held, then let go (the menus act on the change).
Future<void> press(WidgetTester tester, FakeHostService fake, String id, GamepadButton button) async {
  await phone(tester, fake, id, {button});
  await phone(tester, fake, id, {});
}

/// A new player counts as holding what it holds now: settle it first.
Future<void> neutral(WidgetTester tester, FakeHostService fake, Iterable<String> ids) async {
  for (final id in ids) {
    await phone(tester, fake, id, {});
  }
}

/// Lets a push, a pop or a replacement finish.
Future<void> navigated(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Finder focusText(String key) => find.descendant(of: find.byKey(Key(key)), matching: find.byType(Text)).first;

bool focused(WidgetTester tester, String key) => Focus.of(tester.element(focusText(key))).hasFocus;

/// The tooltip of the button under the focus (the settings screen's steps).
String? focusedTooltip() =>
    FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<Tooltip>()?.message;

/// The puzzle data folder, relative to this package, or to the repo root when
/// a single test file is run from there.
final puzzleDataDir = Directory.current.path.endsWith('party_host')
    ? '../puzzle_game/puzzles'
    : 'packages/puzzle_game/puzzles';

/// A puzzle, read straight from the package's data files.
Puzzle housePuzzle() => Puzzle.parse(File('$puzzleDataDir/house.json').readAsStringSync());

/// The puzzles, read straight from the package's data files (the asset
/// bundle loads them outside the test's clock).
PuzzleLibrary testPuzzles() {
  final index = jsonDecode(File('$puzzleDataDir/index.json').readAsStringSync()) as Map<String, Object?>;
  return PuzzleLibrary([
    for (final id in (index['puzzles'] as List).cast<String>())
      Puzzle.parse(File('$puzzleDataDir/$id.json').readAsStringSync()),
  ]);
}

/// The Arena's maps' data folder, relative to this package, or to the repo
/// root when a single test file is run from there ([puzzleDataDir]'s shape).
final mapDataDir = Directory.current.path.endsWith('party_host') ? '../test_game/maps' : 'packages/test_game/maps';

/// The Arena's maps, read straight from the package's data files (the asset
/// bundle loads them outside the test's clock), as the host's does.
ArenaMapLibrary testMaps() {
  final index = jsonDecode(File('$mapDataDir/index.json').readAsStringSync()) as Map<String, Object?>;
  return ArenaMapLibrary([
    for (final id in (index['maps'] as List).cast<String>())
      ArenaMap.parse(File('$mapDataDir/$id.json').readAsStringSync()),
  ]);
}
