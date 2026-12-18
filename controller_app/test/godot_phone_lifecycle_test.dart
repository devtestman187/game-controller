import 'package:controller/src/host/hosting.dart';
import 'package:controller/src/host/phone_host.dart';
import 'package:controller/src/providers/haptics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:godot_host/godot_host.dart';
import 'package:party_host/testing.dart' as party_test;

import 'support/godot_fakes.dart';
import 'support/host_app.dart';

/// The audit of every app-lifecycle listener on the host path (M17 godot-phone, slice C2). While the Godot map home is
/// in front its activity takes the window, so the app reports hidden and paused, but the host counts as present: each
/// listener treats that as shown. A hide with Godot not in front still works as it always did (the control half of
/// each case, and the older host_lifecycle and phone_host_stats_lifecycle tests).
// Godot's map home, as the host sees it: the flag is what the app's seam reads (`godotInFrontOverride`).
late FakeGodotHome home;

set inFront(bool value) => home.front = value;

void main() {
  setUpAll(loadPuzzles);

  var nowMs = 0;

  Future<PhoneHost> hostWith(
    WidgetTester tester, {
    party_test.FakeStats? stats,
    party_test.FakeSoundPlayer? sounds,
  }) async {
    await pumpHostApp(
      tester,
      sounds: sounds,
      extra: [
        godotMapHomeProvider.overrideWithValue(home),
        phoneHostBuilderProvider.overrideWithValue(
          (inputs, {required playsHere}) =>
              PhoneHost.live(inputs, playsHere: playsHere, nowMs: () => nowMs, stats: stats),
        ),
      ],
    );
    return enterHostMode(tester);
  }

  setUp(() {
    home = FakeGodotHome();
    addTearDown(home.dispose);
    inFront = true;
    nowMs = 0;
  });

  group('hidden while Godot is in front', () {
    testWidgets('phone_host presence: the phone is not away, and 31 s of it ends no round', (tester) async {
      final host = await hostWith(tester);
      expect(host.away.value, isFalse);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      expect(host.away.value, isFalse, reason: 'no host_away: the host is present behind Godot');
      nowMs += 31000;

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(host.away.value, isFalse);
      expect(host.live, isTrue);
      await tester.runAsync(host.dispose);
    });

    testWidgets('phone_host presence, control: not in front, the same hide is away', (tester) async {
      inFront = false;
      final host = await hostWith(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      expect(host.away.value, isTrue);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await until(tester, () => !host.away.value, () => 'The host did not come back');
      await tester.runAsync(host.dispose);
    });

    testWidgets('phone_host stats: no pause on the way out, no resume on the way back', (tester) async {
      final stats = party_test.FakeStats();
      final host = await hostWith(tester, stats: stats);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(stats.pauses, 0, reason: 'the session goes on behind Godot');

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(stats.resumes, 0);
      expect(stats.pauses, 0);
      await tester.runAsync(host.dispose);
    });

    testWidgets('phone_host stats, control: not in front, the background pauses once and the return resumes once', (
      tester,
    ) async {
      inFront = false;
      final stats = party_test.FakeStats();
      final host = await hostWith(tester, stats: stats);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await until(tester, () => !host.away.value, () => 'The host did not come back');
      expect(stats.pauses, 1);
      expect(stats.resumes, 1);
      await tester.runAsync(host.dispose);
    });

    testWidgets('host_screen: no sound restart when the app is shown again', (tester) async {
      final sounds = party_test.FakeSoundPlayer();
      final host = await hostWith(tester, sounds: sounds);
      expect(sounds.restarts, 0);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(sounds.restarts, 0, reason: 'the engine kept playing under Godot: nothing to start again');
      await tester.runAsync(host.dispose);
    });

    testWidgets('host_screen, control: not in front, showing the app again restarts the sound once', (tester) async {
      inFront = false;
      final sounds = party_test.FakeSoundPlayer();
      final host = await hostWith(tester, sounds: sounds);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await until(tester, () => !host.away.value, () => 'The host did not come back');
      await tester.pump();
      expect(sounds.restarts, 1);
      await tester.runAsync(host.dispose);
    });

    testWidgets('controller_screen: the haptics, the pad and the tilt are not paused', (tester) async {
      final host = await hostWith(tester);
      final haptics = hostContainer(tester).read(hapticsPlayerProvider);
      expect(haptics.paused, isFalse);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(haptics.paused, isFalse, reason: 'the app is present behind Godot');
      await tester.runAsync(host.dispose);
    });

    testWidgets('controller_screen, control: not in front, the haptics pause and come back', (tester) async {
      inFront = false;
      final host = await hostWith(tester);
      final haptics = hostContainer(tester).read(hapticsPlayerProvider);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(haptics.paused, isTrue);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await until(tester, () => !host.away.value, () => 'The host did not come back');
      expect(haptics.paused, isFalse);
      await tester.runAsync(host.dispose);
    });

    testWidgets('Godot dies while in front (the feed drops), then a hide of 31 s: the phone is away', (tester) async {
      final host = await hostWith(tester);
      expect(home.godotInFront, isTrue);
      // The :godot process is killed: the feed's socket closes, the map home gives up and nothing is in front (the real
      // give-up is covered in party_host's godot_map_home_test; the fake stands for its result here).
      inFront = false;
      expect(home.godotInFront, isFalse);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      expect(host.away.value, isTrue, reason: 'host_away is sent: nothing is behind the hide now');
      nowMs += 31000;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await until(tester, () => !host.away.value, () => 'The host did not come back');
      await tester.runAsync(host.dispose);
    });

    testWidgets('the whole trip behind Godot, then a real hide of 31 s: the second one is away', (tester) async {
      final host = await hostWith(tester);
      // Out behind Godot and back (Godot sent to the back: leave, or the visit ended): not away.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      inFront = false;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(host.away.value, isFalse);

      // Godot is at the back now: a real background is a real hide.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      expect(host.away.value, isTrue);
      nowMs += 31000;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await until(tester, () => !host.away.value, () => 'The host did not come back');
      await tester.runAsync(host.dispose);
    });
  });
}
