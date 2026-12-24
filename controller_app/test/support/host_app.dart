// ignore_for_file: implementation_imports
import 'dart:convert';
import 'dart:io';

import 'package:connection/connection.dart';
import 'package:controller/src/host/host_overrides.dart';
import 'package:controller/src/host/host_start_sheet.dart';
import 'package:controller/src/host/hosting.dart';
import 'package:controller/src/host/phone_host.dart';
import 'package:controller/src/layout.dart';
import 'package:controller/src/ui/controller_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:party_host/src/night/night_settings.dart' show NightSettings;
import 'package:party_host/testing.dart' as party_test;
import 'package:protocol/protocol.dart';
import 'package:puzzle_game/puzzle_game.dart';

import 'pump_app.dart';

/// Every puzzle, read from the puzzle package's files once per test file
/// (s9g): the load is real file and asset work, which the test's clock never
/// waits out, so [loadPuzzles] reads it before a file's first test and
/// [pumpHostApp] hands the ready library to the app.
PuzzleLibrary? _puzzles;

/// Reads the puzzle files in the real event loop, once per test file: call it
/// from `setUpAll`, so no test waits on their reads while it runs (s9g).
Future<void> loadPuzzles() async {
  if (_puzzles != null) return;
  TestWidgetsFlutterBinding.ensureInitialized();
  _puzzles = await PuzzleLibrary.load();
}

/// Saved prefs that keep City Rush off: the host's first route then shows the night card, not the map lobby (startseq 4a).
/// The key is the night settings' own prefs key; the body is the default settings, which have City Rush off.
Map<String, Object> savedCityRushOff() => {'party_night_settings_v1': jsonEncode(const NightSettings().toJson())};

/// The app with a real host in it (m12 §3): the fakes the other tests use,
/// the host's own inputs, its folders in a temp folder, and fakes for the
/// advertiser, the sound player and the screen-on adapter. [advertiser] is the
/// fake advertising is recorded on, [sounds] the fake the sounds are counted
/// on, [awake] the fake the screen-on calls are recorded on, [saved] the
/// settings saved before the launch; [extra] overrides more, after these, so a
/// test can replace the host's builder. [stillSky] is [pumpApp]'s: a test about
/// the drift passes false.
Future<TestApp> pumpHostApp(
  WidgetTester tester, {
  bool tablet = false,
  Size screen = const Size(852, 393),
  Map<String, Object> saved = const {},
  party_test.FakeAdvertiser? advertiser,
  party_test.FakeSoundPlayer? sounds,
  party_test.FakeScreenAwake? awake,
  List<Override> extra = const [],
  bool stillSky = true,
}) async {
  final dir = Directory.systemTemp.createTempSync('thumb-party-host-');
  addTearDown(() => dir.deleteSync(recursive: true));
  _appPaused = false;
  final watch = _PauseWatch();
  tester.binding.addObserver(watch);
  addTearDown(() => tester.binding.removeObserver(watch));
  // A file that didn't read the puzzles in setUpAll gets them here, the slow
  // way: the asset bundle never answers inside the test's clock, so the real
  // event loop has to.
  final puzzles = _puzzles ?? await tester.runAsync(PuzzleLibrary.load);
  if (puzzles == null) fail('The puzzles did not load');
  return pumpApp(
    tester,
    tablet: tablet,
    screen: screen,
    saved: saved,
    extra: [
      ...phoneHostOverrides(directories: TempHostDirectories(dir)),
      party.advertiserProvider.overrideWithValue(advertiser ?? party_test.FakeAdvertiser()),
      party.soundPlayerProvider.overrideWithValue(sounds ?? party_test.FakeSoundPlayer()),
      party.screenAwakeProvider.overrideWithValue(awake ?? party_test.FakeScreenAwake()),
      // The ready library, not a load: the screens' puzzle lists show on their
      // first frame, with nothing to wait for (s9g).
      party.puzzleLibraryProvider.overrideWith((ref) => puzzles),
      // The heartbeat clocks of host and phone are real Stopwatches while their timers run on the test's fake clock, so a
      // slow synchronous pump (a cold build on a loaded machine) reads as seconds of silence and drops the phone, which
      // never retries (retryDelays). Only a hung test can reach this long a timeout.
      hostHeartbeatTimeoutProvider.overrideWithValue(const Duration(minutes: 5)),
      ...extra,
    ],
    stillSky: stillSky,
  );
}

/// The host's folders in a temp folder, so a test session never writes into
/// the developer's own folders.
class TempHostDirectories implements party.HostDirectories {
  TempHostDirectories(this.base);

  /// The folder the sessions and the exports go in.
  final Directory base;

  @override
  Future<Directory> sessions() async => Directory('${base.path}${Platform.pathSeparator}sessions');

  @override
  Future<Directory> exports() async => base;
}

/// The app's one container: the party host providers live here, and the
/// pause menu's dialog and the host route read it alike (m12 §3).
ProviderContainer hostContainer(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(ControllerScreen).first));

/// The round's phase as the host writes it (m12-host-touch): what the host
/// phone's pad and top bar follow.
party.RoundPhase hostPhase(WidgetTester tester) => hostContainer(tester).read(party.roundPhaseProvider).value;

/// The host the app started: the route is up and `hostingProvider` holds it.
PhoneHost hostOf(WidgetTester tester) {
  final host = hostContainer(tester).read(hostingProvider);
  if (host == null) fail('No host was started');
  return host;
}

/// The longest a wait on the host's own work may take: the puzzle library
/// loads, the server starts and the own player pairs outside the test's clock,
/// and a busy PC slows them all down (s9c). It is the test's clock the wait
/// steps through; [_realWaitLimit] is the real time it also gets.
const _waitLimit = Duration(seconds: 5);

/// The real time a wait on the host's own work gets, whatever the steps count:
/// each step costs a few ms of real time, so [_waitLimit]'s steps alone end
/// after about two seconds on a fast PC, and sooner than the host's work on a
/// slow one.
const _realWaitLimit = Duration(seconds: 30);

/// The most test-clock time the real-time extension may add: it stays below the game's 30 s timers (stop, away grace,
/// latency log), so a long real wait never lets one of them fire and stand in for the condition.
const _fakeWaitCap = Duration(seconds: 29);

/// This phone's own player of a host that plays here: a host in "Show on this
/// device" has none (m12 bug 1108a rule A), and asking this one for it fails
/// the test rather than reading a null.
ControllerClient ownClientOf(PhoneHost host) {
  final client = host.client;
  if (client == null) fail('This host has no own player: ${host.service.shareView}');
  return client;
}

/// The test's clock one wait step moves, after [_hostWorkStep] of real time:
/// the host's file work, its socket and its own player's link need the event
/// loop between the pumps, and the screens' timers need the pumps between them.
const _frameStep = Duration(milliseconds: 16);
const _hostWorkStep = Duration(milliseconds: 5);

/// The real time a step costs once the wait is past [_waitLimit]: at least this much per [_frameStep] of test clock, so
/// the [_realWaitLimit] of real time (30 s) is used up before the [_fakeWaitCap] (29 s of test clock is 1813 steps, which
/// need 16.5 ms of real time each to reach 30 s) even on a fast PC, where a 5 ms step plus its pump costs less.
const _extensionStep = Duration(milliseconds: 20);

/// Lets the real time the host needs pass in small steps until [done] is
/// true: its file work, its socket and its own player's link run outside the
/// test's clock, so every wait in the real event loop is followed by a pump
/// that hands the result back to the test's zone. The wait goes on until both
/// [_waitLimit] of the test's clock and [_realWaitLimit] of real time are used
/// up, so a slow PC gets the time a fast one's steps would have; then it fails
/// with [why]'s message.
Future<void> until(WidgetTester tester, bool Function() done, String Function() why) async {
  final real = Stopwatch()..start();
  var steps = 0;
  var waited = Duration.zero;
  while (waited < _waitLimit || (real.elapsed < _realWaitLimit && waited < _fakeWaitCap)) {
    if (done()) return;
    await tester.runAsync(() => Future<void>.delayed(waited < _waitLimit ? _hostWorkStep : _extensionStep));
    await tester.pump(_frameStep);
    steps++;
    waited += _frameStep;
  }
  if (done()) return;
  final limit = real.elapsed >= _realWaitLimit ? 'real budget' : 'fake cap';
  fail(
    '${why()} (waited ${real.elapsedMilliseconds} ms real, ${waited.inMilliseconds} ms test clock, $steps steps; '
    'ended by the $limit)',
  );
}

/// Pumps in small steps until [finder] matches: for a screen that is up only
/// after the host's own work — the puzzle library's load, a pad press reaching
/// the host's menus, the own player's pairing — which a fixed number of pumps
/// can race (s9c). [what] names it in the failure.
Future<void> untilShown(WidgetTester tester, Finder finder, String what) =>
    until(tester, () => finder.evaluate().isNotEmpty, () => '$what did not show');

/// Waits until this phone's own player has paired on its host's link; a host
/// that shows the game on this device pairs none (m12 bug 1108a rule A), so
/// asking this of it fails the test.
Future<void> hostReady(WidgetTester tester, PhoneHost host) => until(
  tester,
  () => ownClientOf(host).snapshot.isConnected,
  () => 'The own player did not pair: ${ownClientOf(host).snapshot}',
);

/// Waits for the round's "Get ready" beat to end (m12-host-touch rule 3): the
/// round steps, and the pad's presses reach it, only then. The phone app asks
/// its host for the beat, so every round starts with one.
Future<void> untilPlaying(WidgetTester tester) => until(
  tester,
  () => hostPhase(tester) == party.RoundPhase.playing,
  () => 'The Get ready beat did not end: ${hostPhase(tester)}',
);

/// What the adult answers when the first host asks about sharing stats
/// (B-023): one of the prompt's two buttons, or the prompt closed without an
/// answer, as the back gesture does.
enum ConsentAnswer { share, dontShare, dismiss }

/// Answers the host stats prompt, as an adult does (B-023): the first host
/// asks it over its route's first frame. "Don't share" unless the test says
/// otherwise, so no stats leave the phone in a test. [mayBeAbsent] is for a
/// host that is not the first — a second host, or one whose saved answer is
/// already there: no prompt is expected, and the test checks that itself.
Future<void> answerConsent(
  WidgetTester tester, [
  ConsentAnswer answer = ConsentAnswer.dontShare,
  bool mayBeAbsent = false,
]) async {
  // A frame for the prompt to come up: it opens after the host route's first.
  await tester.pump();
  final dialog = find.byKey(const Key('consentDialog'));
  if (mayBeAbsent) {
    expect(dialog, findsNothing, reason: 'a host that is not the first asks nothing (B-023)');
    return;
  }
  expect(dialog, findsOneWidget, reason: 'the first host asks about sharing stats (B-023)');
  switch (answer) {
    case ConsentAnswer.share:
      await tester.tap(find.byKey(const Key('consentYes')));
    case ConsentAnswer.dontShare:
      await tester.tap(find.byKey(const Key('consentNo')));
    case ConsentAnswer.dismiss:
      Navigator.of(tester.element(dialog)).pop();
  }
  await settle(tester);
}

/// Opens the start sheet and picks [choice]; returns the host. [consent] is
/// what the first host's prompt is answered with (B-023); [mayBeAbsent] says
/// this host is not the first, so no prompt is expected.
Future<PhoneHost> enterHostMode(
  WidgetTester tester, {
  HostChoice choice = HostChoice.onPhone,
  ConsentAnswer consent = ConsentAnswer.dontShare,
  bool mayBeAbsent = false,
  bool gameList = true,
}) async {
  final key = switch (choice) {
    HostChoice.onPhone => const Key('hostOnPhone'),
    HostChoice.onDevice => const Key('hostOnDevice'),
  };
  await tester.tap(find.byKey(const Key('hostGame')));
  await settle(tester);
  await tester.tap(find.byKey(key));
  await settle(tester);
  // The first host asks about sharing stats over its route's first frame
  // (B-023).
  await answerConsent(tester, consent, mayBeAbsent);
  final host = hostOf(tester);
  if (choice == HostChoice.onPhone) {
    // This phone's own player is what its screens wait for (m12 §3).
    await hostReady(tester, host);
  } else {
    // "Show on this device" has no own player to wait for: the host's start is
    // what its screens wait on (m12 bug 1108a).
    await until(tester, () => host.started, () => 'The host did not start');
  }
  await settle(tester);
  // The first route is the night's home now (startseq 4a). Most tests want the game list they always started on: it is
  // one tap on the lobby's "Other games". [gameList] false stays on the first route, as the lobby tests need.
  if (gameList) await openGameList(tester);
  return host;
}

/// A phone that joins [host] over a socket on this machine, as one on the LAN
/// would: the host sees it as a phone, not as its own player. The test binding
/// blocks real WebSockets, so a file that joins one sets
/// `HttpOverrides.global = null` in its `setUp`.
Future<ControllerClient> joinPhone(WidgetTester tester, PhoneHost host, String id) async {
  await until(
    tester,
    () => host.service.state.host.port != null,
    () => 'The host did not start listening: ${host.service.state.host}',
  );
  final state = host.service.state;
  final port = state.host.port;
  if (port == null) fail('The host is not listening');
  final client = ControllerClient(
    identity: ControllerIdentity(controllerId: id, name: id, platform: 'android', appVersion: 't'),
    connector: WebSocketConnector(),
    heartbeatInterval: const Duration(milliseconds: 100),
    // The quiet time is measured on the real clock while a test pumps a fake one, so a loaded machine can pass
    // seconds between two pumps with no socket event handled. No test here needs the phone to give up on the host.
    heartbeatTimeout: const Duration(minutes: 5),
    retryDelays: const [Duration(milliseconds: 50)],
  );
  client.connect(
    HostAddress(addresses: ['127.0.0.1'], port: port),
    code: state.host.pairingCode,
  );
  await until(
    tester,
    () => client.snapshot.isConnected && host.service.gameHost.players.any((p) => p.id == id),
    () => 'The phone did not join: ${client.snapshot} / ${host.service.gameHost.players}',
  );
  return client;
}

/// Stops the host from the corner menu, as a player does (s7d2 Q1): the three
/// dots, then "Stop hosting", then the host route pops and the Connect screen
/// is back under it.
Future<void> stopHosting(WidgetTester tester, PhoneHost host) async {
  await tester.tap(find.byKey(const Key('floatingDots')));
  await settle(tester);
  await tester.tap(find.byKey(const Key('partyMenuStopHosting')));
  await until(tester, () => !host.live, () => 'The host did not stop');
  await settle(tester);
}

/// Ends a test's host: waits for its start to finish, then disposes it. The
/// start reads the machine's addresses in real time and then sets the timer
/// that re-reads them; a dispose that runs before that leaves the timer behind,
/// and the test fails on it. A test that never waited for its host (no
/// [enterHostMode], which does) ends it with this.
///
/// A host the app paused is also waited on until that pause's stats save is
/// done: [PhoneHost.dispose] does not wait for it, and the temp folder can't be
/// deleted while its session file is open.
Future<void> disposeHost(WidgetTester tester, PhoneHost host) async {
  await until(tester, () => host.started, () => 'The host did not start');
  if (_appPaused) await _untilPauseSaved(tester, host);
  await tester.runAsync(host.dispose);
}

/// True once the app reached `paused` in the running test; [pumpHostApp] resets it.
bool _appPaused = false;

class _PauseWatch with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) _appPaused = true;
  }
}

/// Waits for the save a pause started. The host's stats show the session in `current` until its file is written, then
/// count the saved files (which opens each one): every session the log says is saved has to be in that count. A pause
/// that saved nothing (behind Godot) has neither, so it waits for nothing. The save began on the test's clock, so it
/// goes on only while the test pumps, which [until] does.
Future<void> _untilPauseSaved(WidgetTester tester, PhoneHost host) {
  final stats = host.service.stats;
  final log = hostContainer(tester).read(party.logProvider);
  int logged() => log.lines.where((l) => _savedLine.hasMatch(l.message)).length;
  return until(
    tester,
    () => stats.state.current == null && stats.state.saved >= logged(),
    () => 'The paused session was not saved: ${stats.state.saved} counted, ${logged()} logged as saved',
  );
}

final _savedLine = RegExp(r'^Stats: session \w+ saved ');

/// The host phone's own player on the join screen's [side] panel, where it
/// says "(you)" (m12-host-touch rule 5).
Finder ownPlayerOn(String side) =>
    find.descendant(of: find.byKey(Key('side-$side')), matching: find.textContaining('(you)'));

/// Opens the game list from the host's first route: the map lobby's "Other games" (startseq 4a). A first route that is
/// already the game list, or has no such button, is left as it is.
Future<void> openGameList(WidgetTester tester) async {
  final other = find.byKey(const Key('lobbyOtherGames'));
  if (other.evaluate().isEmpty) return;
  await tester.tap(other);
  await settle(tester);
}

/// Hosts on this phone and opens a solo Shape Race round: a tap on the
/// picker's card and on a random easy puzzle, then Start on the join screen,
/// where the own player is in by itself (m12-host-touch rule 5). The round's
/// "Get ready" beat is waited out (rule 3), so the round plays when it returns.
Future<PhoneHost> soloRound(WidgetTester tester) async {
  final host = await enterHostMode(tester);
  await tester.tap(find.byKey(const Key('pickShapeRace')));
  await untilShown(tester, find.byType(party.ShapeRaceScreen), 'The Shape Race screen');
  await untilShown(tester, find.byKey(const Key('random-easy')), 'The puzzle list');
  await tester.tap(find.byKey(const Key('random-easy')));
  await untilShown(tester, find.byType(party.JoinScreen), 'The join screen');
  await untilShown(tester, ownPlayerOn('left'), 'The own player on the left');
  // The own player shows on the join screen's first tick, while the route is
  // still sliding in: let it land so the Start button is where a finger is.
  await settle(tester);
  await tester.tap(find.byKey(const Key('joinStart')));
  await untilShown(tester, find.byType(party.PuzzleScreen), 'The puzzle screen');
  await untilPlaying(tester);
  await settle(tester);
  return host;
}

/// Presses A on the pad to work the host's menus: the press goes out to the
/// host, the menus act on it, and the next screen is up.
Future<void> pressA(WidgetTester tester) async {
  await pressFace(tester, ControllerButton.a);
  await settle(tester);
}

/// Presses B on the pad, as the menus' "Back".
Future<void> pressB(WidgetTester tester) async {
  await pressFace(tester, ControllerButton.b);
  await settle(tester);
}

/// Presses Start where a finger would: the corner's Pause button, which is the
/// pad's own Start press (topbar1). How the host phone pauses its round
/// (m12-host-touch rule 4), whatever the game labels the button.
///
/// The finger stays down until the host has the press ([holdPause]), as a press is kept for a frame to read and a plain
/// tap can be gone before the pause menu's 16 ms tick sees it on a loaded PC.
Future<void> pressStart(WidgetTester tester) async {
  await holdPause(tester, hostOf(tester));
  await _afterPress(tester);
}

/// How much real time past [holdPause]'s `delay` the host gets to show it has the press, before the test gives up.
const _heldSlack = Duration(seconds: 14);

/// Presses the corner's Pause with the finger kept down until the host has the press, then lifts it.
///
/// The pause menu reads Start as a level on a 16 ms tick of the test's clock and acts only on the change from up to
/// down. A tap sends press and release together, and a press the host has not yet read can be lost to a pump that is
/// held up (a loaded PC): no edge. The wait for the press is in real time, with the test's clock still, so the next
/// pump's tick finds Start down. [delay] is how late the press is expected to arrive (a slowed pad); [diagnostics]
/// adds to the failure message when the host never gets it.
Future<void> holdPause(
  WidgetTester tester,
  PhoneHost host, {
  Duration delay = Duration.zero,
  String Function()? diagnostics,
}) async {
  final id = ownClientOf(host).identity.controllerId;
  final gesture = await tester.startGesture(tester.getCenter(find.byKey(const Key('floatingPause'))));
  final real = Stopwatch()..start();
  bool received() =>
      host.service.gameHost.gamepad(id).pressed(GamepadButton.start) || hostPhase(tester) != party.RoundPhase.playing;
  while (!received()) {
    if (real.elapsed > delay + _heldSlack) {
      fail('The host never got the held press${diagnostics == null ? '' : ': ${diagnostics()}'}');
    }
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
  }
  // A pump held up for longer than the host keeps a short press: what a loaded PC does. The finger is still down, so
  // the tick that follows finds Start down; a tap's press would have gone by now. The pumps are made with the finger
  // still down, so the tick reads the level and not a release that has already reached the host.
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
  await tester.pump(const Duration(milliseconds: 16));
  await tester.pump(const Duration(milliseconds: 16));
  await gesture.up();
}

/// Where a finger presses [button] on the pad.
Offset atFace(WidgetTester tester, ControllerButton button) {
  final rect = tester.getRect(find.byKey(const Key('faceButtons')));
  return rect.topLeft + FaceGeometry.classic.centers[button]! * rect.width;
}

/// Presses a face button on the pad, where a finger would.
Future<void> tapFace(WidgetTester tester, ControllerButton button) async {
  await tester.tapAt(atFace(tester, button));
  await tester.pump();
}

/// A press the menus count as a new one. The host holds every press for
/// [GameHost.minPressMs] of real time (M10), which the test's clock doesn't
/// move, so the button has to be up again before the next press.
Future<void> pressFace(WidgetTester tester, ControllerButton button) async {
  await tapFace(tester, button);
  await _afterPress(tester);
}

/// The frames and the real time a press needs to reach the host and the menus
/// to act on it, and the button to be up again for the next one.
Future<void> _afterPress(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 80)));
  await tester.pump(const Duration(milliseconds: 16));
  await settle(tester);
}

/// The labels the pad shows for its face buttons, as the menus set them.
String faceLabels(WidgetTester tester) =>
    tester.widget<Semantics>(find.byKey(const Key('faceButtonLabels'))).properties.label!;
