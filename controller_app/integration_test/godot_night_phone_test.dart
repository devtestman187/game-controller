// The phone Godot night: a whole hosted City Rush night on a phone host with two joined phones, with the real Godot map
// home attached (the app's own wiring: GodotMapHome, the platform-channel surface with --touch-ui=1, the phone's taps).
// Run it with tools/godot-phone-night.sh, which builds the Godot test APK, drives the device with adb and reads this
// test's markers:
//
//   ANDROID_SERIAL=<device> bash tools/godot-phone-night.sh <pack.pck>
//
// Skips (with a printed reason) unless --dart-define=GODOT_HOST=true. Four map homes are held (after rounds 1 to 4); the
// script acts on each by a marker line `GODOT PHONE ACT <visit> <action>` and this test checks the effect from Dart. A
// visit is the how-to card after a round's stop (the only map home with a Start button): the scoreboard shows Godot for
// its 8 s, the City Rush stop takes it away (the test draws frames then so the stop can finish), and the how-to card
// brings it back:
//   visit 1 `tap`   the script taps Godot's Start button (its rect is in logcat); the night must move on.
//   visit 2 `back`  the script sends KEYCODE_BACK: the 2D map home is in front, no host_away, Godot is not given up.
//   visit 3 `hold`  nothing: the visit after a back is 3D again.
//   visit 4 `kill`  the script kills the :godot process: the night carries on in 2D (fallback).
// Other lines: `GODOT PHONE visit <n> length <s> s [SLOW]`, and a final `GODOT PHONE done visits <n> away <n> fallback <0|1>`.
// The rounds themselves are the flow's own steps (as the phone host's widget tests drive them), not played games. Nothing
// here changes the night beyond that.
// ignore_for_file: implementation_imports
import 'dart:io';
import 'dart:math' show min;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart' show RoundResult;
import 'package:godot_host/godot_host.dart';
import 'package:integration_test/integration_test.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:party_host/src/godot/feed_codec.dart';
import 'package:party_host/src/godot/godot_home_driver.dart' show systemCalmProvider;
import 'package:party_host/src/night/city_stop_provider.dart' show cityStopProvider;
import 'package:party_host/src/night/night_flow.dart' show NightStage;
import 'package:party_host/src/night/night_flow_controller.dart' show NightPacing;
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/ui/night_map_home_screen.dart' show NightMapHomeScreen;

import '../test/support/host_app.dart';

/// How long each map home is held with Godot in front, in real seconds (tools/godot-phone-night.sh passes GODOT_HOLD_S).
const godotHoldS = int.fromEnvironment('GODOT_HOLD_S', defaultValue: 12);

/// A map home longer than this is flagged SLOW in its length line.
const _slowS = 30;

void _say(String line) {
  // ignore: avoid_print
  print('GODOT PHONE $line');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!godotHostEnabled) {
    // ignore: avoid_print
    print('GODOT PHONE skipped: GODOT_HOST is not on (use tools/godot-phone-night.sh)');
  }

  setUpAll(loadPuzzles);
  setUp(() {
    // The test binding blocks real WebSockets; the fake phones join over one (host_app.dart joinPhone).
    HttpOverrides.global = null;
  });

  testWidgets(
    'a phone-hosted City Rush night plays to its end with Godot drawing the map home',
    (tester) async {
      final clock = Stopwatch()..start();
      // The how-to card starts its round by itself after its wait; the script's screencap and adb take seconds, so this
      // night's how-to card waits 9 s (the 10 s most a how-to card may stay) with a 5 s scoreboard to stay playable (the
      // gap under 15 s). Each action asserts the stage is still the how-to card when it lands.
      const pacing = NightPacing(scoreboard: Duration(seconds: 5), howTo: Duration(seconds: 9));
      expect(pacing.isPlayable, isTrue);
      await pumpHostApp(
        tester,
        extra: [nightPacingProvider.overrideWithValue(pacing), party.cityLifeProvider.overrideWithValue(true)],
      );
      final host = await enterHostMode(tester, gameList: false);
      final container = hostContainer(tester);
      final home = container.read(godotMapHomeProvider);
      expect(home, isNotNull, reason: 'GODOT_HOST is on, so the phone has a Godot map home');
      final godot = home!;
      // The driver sends `still: true` in init when the map stands still: the life switch, Effects, or the device's own
      // "remove animations" setting. The night turns life on, so a still init would measure a map that does not move.
      final still =
          !container.read(party.cityLifeProvider) ||
          container.read(systemCalmProvider)() ||
          !container.read(party.lookSettingsProvider).effects;
      expect(
        still,
        isFalse,
        reason:
            'the init sent has still: true, so the 2D map stands still: check the life switch (cityLifeProvider), '
            'Effects (lookSettingsProvider), or the device\'s "remove animations" setting (systemCalmProvider)',
      );

      // host_away is counted for the whole night: Godot in front, a back and a kill must never send one.
      var awayEvents = 0;
      host.away.addListener(() {
        if (host.away.value) awayEvents++;
      });

      // Real-time waits only while Godot is in front: Flutter is stopped behind it, so a pump would never return.
      Future<bool> waitFor(bool Function() test, int capMs) async {
        return (await tester.runAsync(() async {
          final until = clock.elapsedMilliseconds + capMs;
          while (!test() && clock.elapsedMilliseconds < until) {
            await Future<void>.delayed(const Duration(milliseconds: 50));
          }
          return test();
        }))!;
      }

      Future<void> sleep(int ms) async => tester.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));

      container
          .read(nightSettingsProvider.notifier)
          .update(const NightSettings(length: party.NightLength.five, cityRush: true));
      await joinPhone(tester, host, 'p1');
      await joinPhone(tester, host, 'p2');
      final night = container.read(party.partyNightProvider.notifier)
        ..start(
          length: party.NightLength.five,
          awards: const [party.NightAward.bestHelper, party.NightAward.comeback, party.NightAward.sharpshooter],
        );
      final flow = container.read(nightFlowControllerProvider)!;
      flow.startNow();
      final me = container.read(party.gamePlayersProvider).where((p) => p.ownPlayer || p.local).map((p) => p.id);
      final who = me.isEmpty ? 'p1' : me.first;

      // A visit is the how-to card after a round's stop (the only map home with a Start button): when Godot came to the
      // front at the how-to card, when it left, and how many times Godot reported the how-to card shown. The scoreboard
      // before the stop also shows Godot (without Start); it is not a visit.
      final frontAt = <int>[];
      final leftAt = <int?>[];
      var howToShown = 0;
      var fellBackAtMs = -1;
      void changed() {
        final now = clock.elapsedMilliseconds;
        if (godot.godotInFront && flow.flow.stage == NightStage.howTo && frontAt.length == leftAt.length) {
          frontAt.add(now);
          leftAt.add(null);
        } else if (!godot.godotInFront && leftAt.isNotEmpty && leftAt.last == null) {
          leftAt[leftAt.length - 1] = now;
        }
        if (godot.isFallback && fellBackAtMs < 0) fellBackAtMs = now;
      }

      godot.addListener(changed);
      final sub = godot.reports.listen((GodotMessage m) {
        if (m is GodotShown && flow.flow.stage == NightStage.howTo) howToShown++;
      });
      addTearDown(sub.cancel);

      // The scoreboard (Godot in front for what is left of its 8 s), then the City Rush stop (Godot out of front), then the
      // how-to card (Godot in front again, with Start). Flutter draws frames only while Godot is not in front, so the stop
      // can finish; it is closed early the way its hold timer closes it, so the night does not wait its 30 s per stop.
      Future<bool> waitHowToWindow(int visit, int capMs) async {
        bool ready() =>
            godot.godotInFront && flow.flow.stage == NightStage.howTo && howToShown >= visit && frontAt.length >= visit;
        final until = clock.elapsedMilliseconds + capMs;
        Object? closed;
        while (!ready() && clock.elapsedMilliseconds < until && !godot.isFallback) {
          if (godot.godotInFront) {
            await sleep(50);
            continue;
          }
          final round = container.read(cityStopProvider)?.controller.round;
          if (round != null && !round.isClosed && !identical(round, closed)) {
            closed = round;
            round.close();
          }
          await tester.pump();
          await sleep(100);
        }
        return ready();
      }

      final actions = ['tap', 'back', 'hold', 'kill'];
      var startMovedOn = false;
      for (var round = 1; round <= 5; round++) {
        night.recordRound(RoundResult(game: 'puzzle', winners: {who}, points: {who: 1}));
        // The first route swaps to the night's map home (2D, with the registered Start) once a round is on the night.
        await tester.pump();
        flow.roundEnded();
        flow.next();
        await tester.pump();
        if (round > actions.length) break; // after the fifth round the night is over: 2D only
        final visit = round;
        final action = actions[visit - 1];
        final fellBack = godot.isFallback;
        if (fellBack) {
          // After the kill: the night carries on in 2D and no map home is Godot's.
          expect(godot.godotInFront, isFalse, reason: 'a given-up Godot is never in front');
          flow.startNow();
          continue;
        }
        // The visit starts when Godot is in front at the how-to card after the stop and has shown it.
        expect(
          await waitHowToWindow(visit, 90000),
          isTrue,
          reason:
              'visit $visit: Godot did not show the how-to map home (in front ${godot.godotInFront}, '
              'stage ${flow.flow.stage}, stop ${container.read(cityStopProvider) != null}, fallback ${godot.isFallback})',
        );
        expect(
          container.read(party.godotStartRegistryProvider).isRegistered,
          isTrue,
          reason: 'visit $visit: the 2D map home is not mounted behind Godot, so Start has nothing to run',
        );
        _say('visit $visit shown +${(clock.elapsedMilliseconds / 1000).round()}s');
        await sleep(2000); // the button rects reach logcat on the next frame
        // The how-to card has not started its round by itself (its wait is longer than the script's reaction).
        expect(flow.flow.stage, NightStage.howTo, reason: 'visit $visit: the how-to wait ran out before the action');
        expect(godot.godotInFront, isTrue, reason: 'visit $visit: Godot left before the action');
        _say('ACT $visit $action');
        final stageBefore = flow.flow.stage;

        switch (action) {
          case 'tap':
            // The script taps Start; the night must move on (the stage leaves the map home).
            final moved = await waitFor(() => flow.flow.stage != stageBefore, 30000);
            expect(moved, isTrue, reason: 'the Start tap did not move the night on (stage still $stageBefore)');
            startMovedOn = true;
            _say('visit $visit start tap moved the night on ($stageBefore -> ${flow.flow.stage})');
          case 'back':
            // BACK while Godot is in front: Godot goes to the back, the 2D map home shows, no host_away.
            final out = await waitFor(() => !godot.godotInFront, 30000);
            expect(out, isTrue, reason: 'BACK did not take Godot out of the front');
            expect(flow.flow.stage, NightStage.howTo, reason: 'BACK landed after the how-to card started its round');
            await tester.pump(const Duration(milliseconds: 500));
            expect(godot.isFallback, isFalse, reason: 'BACK must not give Godot up');
            expect(
              find.byKey(const Key('mapShopRail')),
              findsOneWidget,
              reason: 'the 2D map home is in front after BACK',
            );
            expect(awayEvents, 0, reason: 'no host_away across the BACK switch');
            _say('visit $visit back: 2D map home in front, no host_away');
          case 'kill':
            final gone = await waitFor(() => godot.isFallback, 40000);
            expect(gone, isTrue, reason: 'killing :godot did not end in a fallback');
            expect(godot.godotInFront, isFalse);
            expect(
              flow.flow.stage,
              NightStage.howTo,
              reason: 'the kill landed after the how-to card started its round',
            );
            await tester.pump(const Duration(milliseconds: 500));
            // The diagnostic below logs what is on screen when the 2D map home's rail is missing after the Godot process is killed; the check after it still decides.
            final railAtFirstLook = find.byKey(const Key('mapShopRail')).evaluate().isNotEmpty;
            if (!railAtFirstLook) {
              final keys = find
                  .byWidgetPredicate((w) => w.key is ValueKey<String>)
                  .evaluate()
                  .map((e) => (e.widget.key! as ValueKey<String>).value)
                  .toSet();
              _say('DIAG no rail; stage ${flow.flow.stage} size ${tester.view.physicalSize} keys $keys');
              final t0 = clock.elapsedMilliseconds;
              while (clock.elapsedMilliseconds - t0 < 5000 && find.byKey(const Key('mapShopRail')).evaluate().isEmpty) {
                await sleep(100);
                await tester.pump();
              }
              _say(
                'DIAG rail ${find.byKey(const Key('mapShopRail')).evaluate().isEmpty ? 'still missing' : 'appeared'} after ${clock.elapsedMilliseconds - t0} ms; stage ${flow.flow.stage}',
              );
            }
            expect(railAtFirstLook, isTrue, reason: 'the 2D map home shows after the kill');
            _say('visit $visit kill: night carries on in 2D');
          default:
            // The visit after a back: 3D again (Godot is in front and shown), held for the hold time.
            expect(godot.godotInFront, isTrue, reason: 'the visit after a back is 3D again');
            // Held for the hold time, but under the how-to wait (9 s, 2 s of it spent): the card must not start the round.
            await sleep(min(godotHoldS, 5) * 1000);
            expect(flow.flow.stage, NightStage.howTo, reason: 'the how-to card started its round during the hold');
            expect(godot.godotInFront, isTrue, reason: 'Godot stayed in front for the hold');
        }
        if (action == 'tap') {
          // The real Start opened the next game's route; this night does not play it: the flow steps stand for the round.
          await sleep(godotHoldS * 1000);
          // Godot is out of front now (the round began), so frames draw. The game route is ended as a game's leave does
          // (a pop), so the 2D map home is the current route again for the next how-to card's auto start and the checks.
          await tester.pump();
          final mapHome = find.byType(NightMapHomeScreen, skipOffstage: false);
          if (!ModalRoute.of(tester.element(mapHome))!.isCurrent) {
            Navigator.of(tester.element(mapHome)).pop();
            await tester.pump();
            await tester.pump(const Duration(seconds: 1));
          }
          expect(
            ModalRoute.of(tester.element(mapHome))!.isCurrent,
            isTrue,
            reason: 'the 2D map home is the current route again after the game route',
          );
        } else {
          flow.startNow();
        }
        // Godot goes back with the step that leaves the map home.
        await waitFor(() => !godot.godotInFront, 30000);
        await tester.pump(const Duration(milliseconds: 300));
      }

      // The night's last round: the night is over, Godot is never in front for it.
      expect(startMovedOn, isTrue);
      expect(godot.godotInFront, isFalse);
      var slow = 0;
      for (var i = 0; i < frontAt.length; i++) {
        final end = leftAt[i] ?? clock.elapsedMilliseconds;
        final s = ((end - frontAt[i]) / 1000).round();
        if (s > _slowS) slow++;
        _say('visit ${i + 1} length $s s${s > _slowS ? ' SLOW' : ''}');
      }
      expect(awayEvents, 0, reason: 'host_away was sent during the night');
      _say('done visits ${frontAt.length} away $awayEvents fallback ${fellBackAtMs >= 0 ? 1 : 0} slow $slow');
      godot.removeListener(changed);
      expect(flow.flow.stage, isNot(NightStage.howTo), reason: 'the night did not stall at a how-to card');
      await tester.runAsync(host.dispose);
    },
    skip: !godotHostEnabled,
    timeout: const Timeout(Duration(minutes: 14)),
  );
}
