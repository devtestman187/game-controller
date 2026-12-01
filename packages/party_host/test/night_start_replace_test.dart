import 'dart:async';

import 'package:connection/connection.dart' show GamepadButton;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/ui/route_handoff.dart';
import 'package:party_host/testing.dart';
import 'package:protocol/protocol.dart' show ControllerButton;
import 'package:puzzle_game/puzzle_game.dart';

import 'support/all_looks.dart';
import 'support/host_harness.dart';
import 'systest/systest_support.dart' hide systestWidgets;
import 'systest/systest_support.dart' as base show systestWidgets;

/// The time a held button needs to be read by the join screen's tick, in ms (its step is 50 ms).
const _readMs = 300;

/// One pump of a route transition, in ms; two of them outlast the page animation.
const _routeStepMs = 500;

/// A host on a real socket with [phones] real remote phones, the start card on screen, and the night's picker the
/// director (the way a start card opens the join screen as its first route).
Future<Systest> _openCard(
  WidgetTester tester, {
  required HostLook look,
  bool cityRush = true,
  int phones = 2,
  NightPicker picker = NightPicker.director,
}) async {
  tester.view.physicalSize = const Size(960, 540);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final t = await openSystest(
    tester,
    picker: picker,
    webSocket: true,
    overrides: [
      hostServiceProvider.overrideWithValue(FakeHostService(sampleState())),
      puzzleLibraryProvider.overrideWith((ref) => testPuzzles()),
      soundPlayerProvider.overrideWithValue(FakeSoundPlayer()),
      screenAwakeProvider.overrideWithValue(FakeScreenAwake()),
      if (look == HostLook.tv) toyTvProvider.overrideWithValue(true),
    ],
  );
  t.container
      .read(nightSettingsProvider.notifier)
      .update(
        NightSettings(
          picker: picker,
          cityRush: cityRush,
          length: cityRush ? NightLength.five : NightLength.three,
          difficultyMax: Level.easy,
        ),
      );
  for (var i = 1; i <= phones; i++) {
    await t.addPhone('phone-$i');
  }
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: t.container,
      child: const ToyStillSky(child: _App(home: NightStartScreen(seed: 7))),
    ),
  );
  await tester.pump();
  return t;
}

class _App extends ConsumerWidget {
  const _App({required this.home});

  final Widget home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ref.watch(toyLookProvider);
    return ToyLookScope(
      look: look,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: toyTheme(look),
        builder: (context, child) => HostFocusScope(child: ControllerMenus(child: child!)),
        home: home,
      ),
    );
  }
}

/// One tap of the A button on the remote [phone], as the join screen's tick reads it.
Future<void> _pressA(Systest t, SystestPhone phone) async {
  bool pressed() => t.host.gamepad(phone.id).pressed(GamepadButton.a);
  phone.client.sendInput({ControllerButton.a});
  // A frame lost on a loaded machine is sent once more after a long wait: one retry only, as a second edge would
  // join the phone out again.
  try {
    await t.until(pressed, limit: const Duration(seconds: 15));
  } on TestFailure {
    // Under load the host can miss the phone's heartbeat (1.5 s) and drop it; it then never comes back by itself.
    if (t.host.players.any((p) => p.id == phone.id && p.away)) {
      await t.rejoin(phone);
      await t.settle(time: const Duration(milliseconds: 500));
    }
    if (!pressed()) {
      phone.client.sendInput({});
      phone.client.sendInput({ControllerButton.a});
    }
    await t.until(pressed, limit: const Duration(seconds: 25));
  }
  await t.settle(time: const Duration(milliseconds: _readMs));
  phone.client.sendInput({});
  await t.settle(time: const Duration(milliseconds: _readMs));
}

/// Lets a pushed or replaced route finish its transition, in two pumps of [_routeStepMs].
Future<void> _pumpRoute(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: _routeStepMs));
  await tester.pump(const Duration(milliseconds: _routeStepMs));
}

/// One tap of the Start button on the remote [phone], which pauses the round it plays in.
Future<void> _pressStart(Systest t, SystestPhone phone) async {
  phone.client.sendInput({ControllerButton.start});
  await t.until(() => t.host.gamepad(phone.id).pressed(GamepadButton.start), limit: const Duration(seconds: 40));
  await t.settle(time: const Duration(milliseconds: _readMs));
  phone.client.sendInput({});
  await t.settle(time: const Duration(milliseconds: _readMs));
}

/// Starts round 1 from the join screen and opens the pause menu from phone-1's Start button.
Future<void> _pauseInRound(WidgetTester tester, Systest t) async {
  await _toJoin(tester, t);
  await tester.tap(find.byKey(const Key('joinStart')));
  await _pumpRoute(tester);
  expect(find.byType(PuzzleScreen), findsOneWidget);
  await t.settle(time: Pausable.startGrace * 2);
  await _pressStart(t, t.phones.first);
  await tester.pump();
  expect(find.byKey(const Key('pauseMenu')), findsOneWidget, reason: 'the Start button opened the pause menu');
}

/// Presses the start card's pick button and joins every phone on the join screen it opens.
Future<void> _toJoin(WidgetTester tester, Systest t) async {
  await tester.tap(find.byKey(const Key('nightStartPick')));
  await _pumpRoute(tester);
  expect(find.byType(JoinScreen), findsOneWidget, reason: 'the first route of a picked night is the join screen');
  await t.settle(time: const Duration(milliseconds: _readMs));
  for (final phone in t.phones) {
    await _pressA(t, phone);
  }
}

/// A system test whose screens come down before the host's providers do, so no timer reads a closed container.
void systestWidgets(String description, Future<void> Function(WidgetTester tester) body) {
  base.systestWidgets(description, (tester) async {
    try {
      await body(tester);
    } finally {
      await tester.pumpWidget(const SizedBox());
    }
  });
}

NightState? _night(Systest t) => t.container.read(partyNightProvider);

void main() {
  group('a screen that replaces itself keeps the night', () {
    for (final look in HostLook.values) {
      for (final cityRush in [true, false]) {
        systestWidgets('(a) join -> Start keeps the night at the joinStart frame and after round 1, $look, '
            'City Rush ${cityRush ? 'on' : 'off'}', (tester) async {
          final t = await _openCard(tester, look: look, cityRush: cityRush);
          await _toJoin(tester, t);
          expect(_night(t), isNotNull, reason: 'the night stands on the join screen');

          await tester.tap(find.byKey(const Key('joinStart')));
          await _pumpRoute(tester);
          expect(find.byType(PuzzleScreen), findsOneWidget, reason: 'Start replaced the join screen with the round');
          expect(_night(t), isNotNull, reason: 'the replaced route did not drop the night');
          expect(t.container.read(cityNightProvider) != null, cityRush, reason: 'the city night follows the setting');

          t.recordRound({'phone-1': 3, 'phone-2': 1});
          await tester.pump();
          expect(_night(t)!.round, 1, reason: 'round 1 is recorded');
          expect(t.container.read(cityNightProvider) != null, cityRush, reason: 'and the city night stays');
        });
      }
    }

    systestWidgets('(c) B-032: Escape at the join screen drops the unplayed night', (tester) async {
      final t = await _openCard(tester, look: HostLook.menu);
      await _toJoin(tester, t);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(NightStartScreen), findsOneWidget);
      expect(_night(t), isNull, reason: 'a pop of the last route at round 0 drops the night');
    });

    systestWidgets('(d) B-032: Escape in round 1 before a record drops the night', (tester) async {
      final t = await _openCard(tester, look: HostLook.menu);
      await _toJoin(tester, t);
      await tester.tap(find.byKey(const Key('joinStart')));
      await _pumpRoute(tester);
      expect(find.byType(PuzzleScreen), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(NightStartScreen), findsOneWidget);
      expect(_night(t), isNull, reason: 'backing out of round 1 before a record drops the night');
    });

    systestWidgets('(c) B-032: the frame back arrow at the join screen drops the unplayed night', (tester) async {
      final t = await _openCard(tester, look: HostLook.menu);
      await _toJoin(tester, t);
      await tester.tap(find.byKey(const Key('hostTitleBarBack')));
      await tester.pumpAndSettle();
      expect(find.byType(NightStartScreen), findsOneWidget);
      expect(_night(t), isNull, reason: 'the arrow pops the last route at round 0');
    });

    systestWidgets('(d) B-032: pause Quit in round 1 before a record drops the night', (tester) async {
      final t = await _openCard(tester, look: HostLook.menu);
      await _pauseInRound(tester, t);
      await tester.tap(find.byKey(const Key('pauseQuit')));
      await tester.pumpAndSettle();
      expect(find.byType(NightStartScreen), findsOneWidget);
      expect(_night(t), isNull, reason: 'Quit pops to the game picker with null before any record');
    });

    systestWidgets('(f) pause Quit after round 1 is recorded keeps the night', (tester) async {
      final t = await _openCard(tester, look: HostLook.menu);
      await _pauseInRound(tester, t);
      t.recordRound({'phone-1': 3, 'phone-2': 1});
      await tester.tap(find.byKey(const Key('pauseQuit')));
      await tester.pumpAndSettle();
      expect(_night(t), isNotNull, reason: 'a recorded round is never dropped');
      expect(_night(t)!.round, 1);
    });

    // The round screen draws no frame arrow (its header is its own), so the arrow is tried on round 1's
    // first frame screen, Shape Race's pick, which the host-picks card opens with the phones in.
    systestWidgets('(d) B-032: the frame back arrow in round 1 before a record drops the night', (tester) async {
      final t = await _openCard(tester, look: HostLook.menu, picker: NightPicker.host, cityRush: false);
      await tester.tap(find.byKey(const Key('nightShapeRace')));
      await tester.pumpAndSettle();
      expect(_night(t), isNotNull);
      await tester.tap(find.byKey(const Key('hostTitleBarBack')));
      await tester.pumpAndSettle();
      expect(find.byType(NightStartScreen), findsOneWidget);
      expect(_night(t), isNull, reason: 'the arrow is a real back-out');
    });

    systestWidgets('(e) the solo path starts the round on its own board and drops on a back-out', (tester) async {
      final t = await _openCard(tester, look: HostLook.menu, phones: 1);
      await tester.tap(find.byKey(const Key('nightStartPick')));
      await _pumpRoute(tester);
      expect(find.byType(JoinScreen), findsNothing, reason: 'one player skips the join screen (B-002)');
      expect(find.byType(PuzzleScreen), findsOneWidget);
      expect(_night(t), isNotNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(_night(t), isNull, reason: 'a back-out drops it as before');
    });

    systestWidgets('(e) the host-picks path still drops on a back-out from its pick', (tester) async {
      final t = await _openCard(tester, look: HostLook.menu, picker: NightPicker.host, cityRush: false);
      await tester.tap(find.byKey(const Key('nightShapeRace')));
      await tester.pumpAndSettle();
      expect(_night(t), isNotNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(_night(t), isNull);
    });

    systestWidgets('(f) a pop at round > 0 keeps the night', (tester) async {
      final t = await _openCard(tester, look: HostLook.menu);
      await _toJoin(tester, t);
      await tester.tap(find.byKey(const Key('joinStart')));
      await _pumpRoute(tester);
      t.recordRound({'phone-1': 3, 'phone-2': 1});
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(_night(t), isNotNull, reason: 'a recorded round is never dropped');
      expect(_night(t)!.round, 1);
    });

    systestWidgets('(g) the start card gone while the join screen waits: no throw, the night stays', (tester) async {
      final t = await _openCard(tester, look: HostLook.menu);
      await _toJoin(tester, t);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(_night(t), isNotNull, reason: 'nothing was backed out');
    });
  });

  group('followRoute', () {
    testWidgets('(h) two replaces in a row keep the wait until the last route pops, with null', (tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (c) {
              context = c;
              return const SizedBox();
            },
          ),
        ),
      );
      Object? result = 'waiting';
      var isDone = false;
      final route = Navigator.of(context).push(MaterialPageRoute<Object?>(builder: (_) => const Text('first')));
      unawaited(
        followRoute(route).then((value) {
          result = value;
          isDone = true;
        }),
      );
      await tester.pumpAndSettle();
      for (final name in ['second', 'third']) {
        RouteHandoff.replace(tester.element(find.byType(Text)), MaterialPageRoute<Object?>(builder: (_) => Text(name)));
        await tester.pumpAndSettle();
        expect(isDone, isFalse, reason: 'the replace to $name is not the end of the wait');
      }
      Navigator.of(tester.element(find.text('third'))).pop();
      await tester.pumpAndSettle();
      expect(isDone, isTrue, reason: 'the last pop ends it');
      expect(result, isNull, reason: 'a genuine pop is null');
    });

    test('(h) a handoff with no future ends the loop with the handoff itself, never null', () async {
      final handoff = RouteHandoff();
      expect(await followRoute(Future<Object?>.value(handoff)), same(handoff));
    });

    test('(h) a plain result comes back unchanged', () async {
      expect(await followRoute(Future<Object?>.value(true)), isTrue);
    });
  });
}
