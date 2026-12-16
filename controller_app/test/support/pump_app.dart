import 'dart:convert';

import 'package:connection/connection.dart';
import 'package:controller/main.dart';
import 'package:controller/src/discovery.dart';
import 'package:controller/src/gyro.dart';
import 'package:controller/src/haptics.dart';
import 'package:controller/src/home/home_text.dart';
import 'package:controller/src/home/launch_title.dart';
import 'package:controller/src/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:shared_preferences/shared_preferences.dart';

import 'fakes.dart';

final tv = HostAddress(addresses: ['192.168.1.50'], port: 45780, hostId: 'tv-1', name: 'Thumb Party TV (Android TV)');
final connected = ClientSnapshot(
  status: ClientStatus.connected,
  target: tv,
  hostName: 'Android TV',
  rttMs: 9,
  rttStats: const RttSummary(minMs: 5, avgMs: 22, maxMs: 130, samples: 30),
);

/// The app as a test sees it. Without a saved pairing it opens on the
/// Connect screen; with [paired] it stays on the controller.
class TestApp {
  TestApp(this.client, this.discovery, this.haptics, this.prefs, this.motion);

  final FakeClient client;
  final FakeDiscovery discovery;
  final FakeHaptics haptics;
  final SharedPreferences prefs;
  final FakeMotionSensors motion;
}

/// Mounts the app with every platform input faked. [stillSky] puts a
/// [party.ToyStillSky] above it, as every widget test that settles needs (the
/// sky drifts for as long as a menu is open); a test about the drift itself
/// passes false and settles by pumping instead.
Future<TestApp> pumpApp(
  WidgetTester tester, {
  bool paired = false,
  bool isIOS = false,
  LogBuffer? log,
  FakeHaptics? haptics,
  FakeMotionSensors? motion,
  Map<String, Object> saved = const {},
  FakeDeviceStatus? device,
  bool tablet = false,
  Size screen = const Size(852, 393),
  FakeViewPadding padding = const FakeViewPadding(),
  void Function()? click,
  List<Override> extra = const [],
  bool stillSky = true,
  DateTime Function()? clock,

  /// How long the launch waits for discovery to find the remembered host
  /// (M16 item 3). Zero by default so every other test keeps the old launch
  /// behaviour; the tests about preferring a discovered host pass a wait.
  Duration reconnectWait = Duration.zero,

  /// What discovery already holds when the app starts (a TV found before launch).
  DiscoveryState? discovered,

  /// Whether an unpaired launch goes on from Home to the Connect screen (through
  /// [reachConnect]), as every test written before Home existed expects. The tests
  /// about Home itself pass false.
  bool toConnect = true,

  /// The least time the launch's title stays up. Zero by default, which means no title beat, so every other test
  /// starts on the pad or Home as before; the tests about the beat pass the real 0.8 s (startseq slice 3).
  Duration launchTitle = Duration.zero,
}) async {
  // A landscape phone (iPhone 15-ish) unless the test picks another screen.
  // [padding] is its safe area: a notch, the home indicator.
  tester.view.physicalSize = screen;
  tester.view.devicePixelRatio = 1;
  tester.view.padding = padding;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({if (paired) 'lastHost': jsonEncode(tv.toJson()), ...saved});
  final prefs = await SharedPreferences.getInstance();
  final app = TestApp(
    FakeClient(savedTokens: paired ? {'tv-1': 'token'} : {}),
    discovered == null ? FakeDiscovery() : FakeDiscovery(discovered),
    haptics ?? FakeHaptics(),
    prefs,
    motion ?? FakeMotionSensors(),
  );
  await pumpFaked(
    tester,
    const ControllerApp(),
    app: app,
    isIOS: isIOS,
    tablet: tablet,
    log: log,
    device: device,
    click: click,
    extra: [...extra, reconnectDiscoveryWaitProvider.overrideWithValue(reconnectWait)],
    stillSky: stillSky,
    clock: clock,
    launchTitle: launchTitle,
  );
  await settle(tester);
  if (!paired && toConnect) await reachConnect(tester);
  return app;
}

/// Pumps a widget of its own with the app's providers faked as [pumpApp]
/// fakes them: for a test that gives a widget a child the app doesn't, such
/// as the game behind [ControlsLayer]. It doesn't settle. [stillSky] is
/// [pumpApp]'s, and [clock] is the device's clock Auto's palette reads.
Future<void> pumpFaked(
  WidgetTester tester,
  Widget child, {
  required TestApp app,
  bool isIOS = false,
  bool tablet = false,
  LogBuffer? log,
  FakeDeviceStatus? device,
  void Function()? click,
  List<Override> extra = const [],
  bool stillSky = true,
  DateTime Function()? clock,
  Duration launchTitle = Duration.zero,
}) => tester.pumpWidget(
  ProviderScope(
    overrides: [
      prefsProvider.overrideWithValue(app.prefs),
      // The host layer's look settings are saved with this phone's other
      // settings, as the app's root scope does while it hosts (m13 §3a).
      party.lookPrefsProvider.overrideWith((ref) => ref.watch(prefsProvider)),
      // This phone's own consent answers live in the host package and are
      // saved in the same prefs, as the app's root gives them
      // (design sentry-consent.md).
      party.prefsProvider.overrideWith((ref) => ref.watch(prefsProvider)),
      // The host phone's race bar reads this phone's see-through setting, as the app's root gives it.
      party.raceBarOpacityProvider.overrideWith((ref) => ref.watch(controlsSettingsProvider).raceBarOpacity),
      // Auto's palette at midday, so no test turns Night after 19:00 (Claude's
      // 4a review: the TV's tests did). A test about the palette passes its
      // own clock, [clock], rather than overriding this one twice.
      party.lookClockProvider.overrideWithValue(clock ?? () => DateTime(2026, 11, 8, 12)),
      // The TV client: while this phone hosts, the screens use its own
      // player's client instead (m12 §3).
      tvClientProvider.overrideWithValue(app.client),
      discoveryProvider.overrideWithValue(app.discovery),
      hapticsProvider.overrideWithValue(app.haptics),
      motionSensorsProvider.overrideWithValue(app.motion),
      isIOSProvider.overrideWithValue(isIOS),
      isTabletProvider.overrideWithValue(tablet),
      clickSoundProvider.overrideWithValue(click ?? () {}),
      deviceStatusSourceProvider.overrideWithValue(device ?? FakeDeviceStatus()),
      if (log != null) logProvider.overrideWithValue(log),
      launchTitleMinimum.overrideWithValue(launchTitle),
      ...extra,
    ],
    child: stillSky ? party.ToyStillSky(child: child) : child,
  ),
);

/// pumpAndSettle never settles while a progress spinner turns, so pump
/// through page transitions instead.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

/// Gets a test from an unpaired launch to the Connect screen. The launch opens
/// Home, and "Join a Game" there opens Connect (owner decision). A launch that
/// already opens Connect has no such button on screen, so this does nothing and
/// the test reads the same either way. A fresh Home shows its coach marks, whose
/// overlay would swallow the tap, so they are skipped first.
Future<void> reachConnect(WidgetTester tester) async {
  final joinGame = find.text(HomeText.joinGame);
  if (joinGame.evaluate().isEmpty) return;
  // The marks come a frame after Home's first (they wait for laid-out anchors), and after a launch's buttons have
  // slid in (startseq: one more frame for the marks to build once the slide ends).
  await settle(tester);
  await tester.pump();
  final skip = find.text(HomeText.skip);
  if (skip.evaluate().isNotEmpty) {
    await tester.tap(skip);
    await settle(tester);
  }
  await tapVisible(tester, joinGame);
  await settle(tester);
}

/// A point [fraction] of the way across the widget behind [key].
Offset at(WidgetTester tester, Key key, Offset fraction) {
  final rect = tester.getRect(find.byKey(key));
  return rect.topLeft + Offset(rect.width * fraction.dx, rect.height * fraction.dy);
}

/// Opens Settings from the shared party menu (the floating dots, then the
/// menu's Settings row).
Future<void> openSettings(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('floatingDots')));
  await settle(tester);
  await tester.tap(find.byKey(const Key('partyMenuSettings')));
  await settleMenuRoute(tester);
}

/// The menu closes before the route it opened is pushed: one settle for the
/// menu, one for the route's transition.
Future<void> settleMenuRoute(WidgetTester tester) async {
  await settle(tester);
  await settle(tester);
}

/// Opens Diagnostics from the shared party menu (the floating dots, then the
/// menu's Diagnostics row). The dots exist on every screen, including
/// "Show on this device".
Future<void> openDiagnostics(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('floatingDots')));
  await settle(tester);
  await tester.tap(find.byKey(const Key('partyMenuDiagnostics')));
  await settleMenuRoute(tester);
}

Future<void> closeSettings(WidgetTester tester) async {
  await tester.pageBack();
  await settle(tester);
}

/// Scrolls the Settings (or Diagnostics) page until [finder] shows.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(finder, 150, scrollable: find.byType(Scrollable).first);
  await tester.pump();
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}
