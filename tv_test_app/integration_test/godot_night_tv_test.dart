// The TV Godot night: one whole City Rush night with fake phones (five by default), with the real Godot map home attached (the app's
// GodotMapHome and platform-channel GodotSurface, driven by the step 2F driver), so the Godot activity shows each map
// home on the device. Run it with tools/godot-tv-night.sh, which builds the 32-bit Godot test APK:
//
//   ANDROID_SERIAL=<device> bash tools/godot-tv-night.sh <pack.pck> [night|pools|off|day]
//
// Skips (with a printed reason) unless --dart-define=GODOT_HOST=true. It prints `GODOT NIGHT ...` lines: ready time,
// per visit the switch time and Godot's stats, the largest gap of a 1 s Dart timer while Godot is in front, and a
// final `GODOT NIGHT done crown <seat> visits <n>`. Nothing here changes the night: it only watches.
import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:godot_host/godot_host.dart';
import 'package:integration_test/integration_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/godot/feed_codec.dart';
import 'package:party_host/src/godot/godot_home_driver.dart' show systemCalmProvider;
import 'package:party_host/src/night/night_settings.dart' show NightPicker;
import 'package:test_game/test_game.dart' show ArenaMapLibrary;
import 'package:tvtest/src/godot_night_stats.dart';

import '../../packages/party_host/test/systest/city_rig.dart';

/// How long each map home is held with Godot in front, in real seconds (tools/godot-tv-night.sh passes GODOT_HOLD_S).
const godotHoldS = int.fromEnvironment('GODOT_HOLD_S', defaultValue: 12);

/// How many fake phones play the night (tools/godot-tv-night.sh passes GODOT_PLAYERS).
const godotPlayers = int.fromEnvironment('GODOT_PLAYERS', defaultValue: 5);

/// Wraps the real surface and notes when the host called launch and front.
final class _TimedSurface implements GodotSurface {
  _TimedSurface(this._inner, this._clock, {required this.onFront});

  final GodotSurface _inner;
  final Stopwatch _clock;
  final void Function() onFront;
  int? launchedAtMs;

  @override
  Future<void> launch(int port, String token) {
    launchedAtMs ??= _clock.elapsedMilliseconds;
    return _inner.launch(port, token);
  }

  @override
  Future<void> front() {
    onFront();
    return _inner.front();
  }

  @override
  Future<void> park() => _inner.park();
  @override
  Future<void> back() => _inner.back();

  @override
  Future<void> finish() => _inner.finish();
}

/// One map home shown by Godot.
final class _Visit {
  _Visit(this.frontAtMs);

  final int frontAtMs;
  int? shownAtMs;
  int? leftAtMs;
  int? godotMs;
  bool fellBack = false;

  /// The stats reports that arrived between this visit's shown and its leave.
  final reports = <NightReport>[];

  String get line {
    final shownAt = shownAtMs;
    final switchMs = shownAt == null ? 'never shown' : '${shownAt - frontAtMs} ms';
    final stats = reports.isEmpty
        ? 'stats none'
        : 'stats ${reports.length} reports p95 worst ${reports.map((r) => r.p95).reduce(max).toStringAsFixed(1)} ms '
              'fps worst ${reports.map((r) => r.fps).reduce(min)} draws max ${reports.map((r) => r.draws).reduce(max)}';
    final window = visitWindowText(NightVisitStats(shownAtMs, reports));
    return 'switch $switchMs godot ${godotMs == null ? 'n/a' : '$godotMs ms'} $stats $window fallback ${fellBack ? 'yes' : 'no'}';
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  if (!godotHostEnabled) {
    // ignore: avoid_print
    print('GODOT NIGHT skipped: GODOT_HOST is not on (use tools/godot-tv-night.sh)');
  }

  testWidgets(
    'a City Rush night plays to the crown with Godot drawing the map home',
    (tester) async {
      final clock = Stopwatch()..start();
      final visits = <_Visit>[];
      GodotMapHome? home;
      var fellBack = false;
      int? readyMs;
      final surface = _TimedSurface(
        ChannelGodotSurface(lookArgs: godotLaunchArgs(godotLook, touch: false)),
        clock,
        onFront: () => visits.add(_Visit(clock.elapsedMilliseconds)),
      );
      final subs = <StreamSubscription<Object?>>[];

      // The 1 s Dart timer: the gap between ticks, counted only while Godot is in front (both ticks).
      var maxGapMs = 0;
      var ticks = 0;
      int? lastTickMs;
      final timer = Timer.periodic(const Duration(seconds: 1), (_) {
        final h = home;
        final now = clock.elapsedMilliseconds;
        if (h == null || !h.godotInFront) {
          lastTickMs = null;
          return;
        }
        ticks++;
        final last = lastTickMs;
        if (last != null) maxGapMs = max(maxGapMs, now - last);
        lastTickMs = now;
      });
      addTearDown(timer.cancel);

      void watch(ProviderContainer container) {
        final h = container.read(godotMapHomeProvider)!;
        home = h;
        container.read(godotHomeDriverProvider);
        // The driver sends `still: true` in init when the map stands still: the life switch, Effects, or the device's own
        // "remove animations" setting. The night turns life on, so a still init would measure a map that does not move.
        final still =
            !container.read(cityLifeProvider) ||
            container.read(systemCalmProvider)() ||
            !container.read(lookSettingsProvider).effects;
        expect(
          still,
          isFalse,
          reason:
              'the init sent has still: true, so the 2D map stands still: check the life switch (cityLifeProvider), '
              'Effects (lookSettingsProvider), or the device\'s "remove animations" setting (systemCalmProvider)',
        );
        void changed() {
          if (h.isFallback && !fellBack) {
            fellBack = true;
            if (visits.isNotEmpty) visits.last.fellBack = true;
          }
          if (!h.godotInFront && visits.isNotEmpty && visits.last.leftAtMs == null) {
            visits.last.leftAtMs = clock.elapsedMilliseconds;
          }
        }

        h.addListener(changed);
        subs.add(
          h.reports.listen((GodotMessage m) {
            final now = clock.elapsedMilliseconds;
            final visit = visits.isEmpty ? null : visits.last;
            switch (m) {
              case GodotReady():
                readyMs ??= now - (surface.launchedAtMs ?? now);
              case GodotShown():
                if (visit != null && visit.shownAtMs == null) {
                  visit.shownAtMs = now;
                  visit.godotMs = m.ms;
                }
              case GodotStats():
                // Matched to the visit by arrival: after its shown and before its leave.
                if (visit != null && visit.shownAtMs != null && visit.leftAtMs == null) {
                  visit.reports.add(NightReport(now, m.fps, m.p95Ms, m.draws));
                }
              default:
                break;
            }
          }),
        );
      }

      // Every map home (each scoreboard, and each how-to card after a stop) is held with Godot in front for [godotHoldS]
      // real seconds, between its shown and the flow step that leaves it (the rig runs this hook there). Real waits only:
      // Flutter is stopped behind Godot, so a pump would never return.
      var held = 0;
      Future<void> hold(int game) => tester.runAsync(() async {
        Future<void> waitFor(bool Function() test, int capMs) async {
          final until = clock.elapsedMilliseconds + capMs;
          while (!test() && clock.elapsedMilliseconds < until) {
            await Future<void>.delayed(const Duration(milliseconds: 50));
          }
        }

        // A new visit (not one already held) that Godot has shown.
        await waitFor(() => visits.length > held && visits[held].shownAtMs != null, 14000);
        if (visits.length <= held) return;
        final visit = visits[held];
        // A visit is counted as held even if Godot never showed it, so the next hold waits for the next visit.
        held++;
        if (visit.shownAtMs == null) return;
        final n = held;
        final t = DateTime.now();
        String two(int v) => v.toString().padLeft(2, '0');
        // ignore: avoid_print
        print(
          'GODOT NIGHT hold visit $n start +${(clock.elapsedMilliseconds / 1000).round()}s '
          'at ${two(t.hour)}:${two(t.minute)}:${two(t.second)}',
        );
        final until = clock.elapsedMilliseconds + godotHoldS * 1000;
        while (clock.elapsedMilliseconds < until && visit.leftAtMs == null) {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
      });

      final maps = await tester.runAsync(ArenaMapLibrary.load);
      final seat = await playWholeNight(
        tester,
        godotPlayers,
        picker: NightPicker.vote,
        maps: maps,
        mount: true,
        overrides: [
          godotHostEnabledProvider.overrideWithValue(true),
          godotSurfaceProvider.overrideWithValue(surface),
          cityLifeProvider.overrideWithValue(true),
        ],
        onOpen: watch,
        // A stopped Flutter activity behind Godot gets no frames, so a pump would never return.
        pauseWhile: () => home?.godotInFront ?? false,
        atMapHome: hold,
      );
      timer.cancel();
      for (final s in subs) {
        await s.cancel();
      }

      // ignore: avoid_print
      void say(String line) => print('GODOT NIGHT $line');
      // (one print site: every summary line goes through say)
      say('look ${godotLook.isEmpty ? 'default' : godotLook}');
      say(readyMs == null ? 'ready never' : 'ready $readyMs ms after launch');
      for (var i = 0; i < visits.length; i++) {
        say('visit ${i + 1} ${visits[i].line}');
      }
      final nightVisits = [for (final v in visits) NightVisitStats(v.shownAtMs, v.reports)];
      say(p95Summary(nightVisits));
      say(firstWindowSummary(nightVisits));
      say('timer largest gap $maxGapMs ms of a 1000 ms timer while Godot in front ($ticks ticks)');
      say('heartbeat n/a (the host does not expose heartbeat gaps without a protocol change)');
      say('fallbacks ${fellBack ? 1 : 0}');
      say('done crown $seat visits ${visits.length}');
    },
    skip: !godotHostEnabled,
    timeout: const Timeout(Duration(minutes: 14)),
  );
}
