// The TV Godot night: one whole City Rush night with five fake phones, with the real Godot map home attached (the app's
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
import 'package:integration_test/integration_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/godot/feed_codec.dart';
import 'package:test_game/test_game.dart' show ArenaMapLibrary;
import 'package:tvtest/src/godot_host.dart';

import '../../packages/party_host/test/systest/city_rig.dart';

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
  Future<void> back() => _inner.back();

  @override
  Future<void> finish() => _inner.finish();
}

/// One map home shown by Godot.
final class _Visit {
  _Visit(this.frontAtMs);

  final int frontAtMs;
  int? shownAtMs;
  int? godotMs;
  bool fellBack = false;
  final fps = <int>[];
  final p95 = <double>[];
  final draws = <int>[];

  String get line {
    final shownAt = shownAtMs;
    final switchMs = shownAt == null ? 'never shown' : '${shownAt - frontAtMs} ms';
    final stats = fps.isEmpty
        ? 'stats none'
        : 'stats ${fps.length} fps worst ${fps.reduce(min)} last ${fps.last} '
              'p95 worst ${p95.reduce(max)} ms last ${p95.last} ms draws worst ${draws.reduce(max)} last ${draws.last}';
    return 'switch $switchMs godot ${godotMs == null ? 'n/a' : '$godotMs ms'} $stats fallback ${fellBack ? 'yes' : 'no'}';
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
        ChannelGodotSurface(lookArgs: godotLookArgs(godotLook)),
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
        void changed() {
          if (h.isFallback && !fellBack) {
            fellBack = true;
            if (visits.isNotEmpty) visits.last.fellBack = true;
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
                if (visit != null && h.godotInFront) {
                  visit.fps.add(m.fps);
                  visit.p95.add(m.p95Ms);
                  visit.draws.add(m.draws);
                }
              default:
                break;
            }
          }),
        );
      }

      // The scoreboard after each game is the map home: give Godot time to show it and to send a few stats.
      Future<void> dwell(int game) => tester.runAsync(() async {
        Future<void> waitFor(bool Function() test, int capMs) async {
          final until = clock.elapsedMilliseconds + capMs;
          while (!test() && clock.elapsedMilliseconds < until) {
            await Future<void>.delayed(const Duration(milliseconds: 50));
          }
        }

        await waitFor(() => home?.godotInFront ?? false, 8000);
        if (!(home?.godotInFront ?? false)) return;
        await waitFor(() => visits.isNotEmpty && visits.last.shownAtMs != null, 6000);
        await Future<void>.delayed(const Duration(seconds: 3));
      });

      final maps = await tester.runAsync(ArenaMapLibrary.load);
      final seat = await playWholeNight(
        tester,
        5,
        maps: maps,
        mount: true,
        overrides: [godotHostEnabledProvider.overrideWithValue(true), godotSurfaceProvider.overrideWithValue(surface)],
        onOpen: watch,
        // A stopped Flutter activity behind Godot gets no frames, so a pump would never return.
        pauseWhile: () => home?.godotInFront ?? false,
        afterPay: dwell,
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
      say('timer largest gap $maxGapMs ms of a 1000 ms timer while Godot in front ($ticks ticks)');
      say('heartbeat n/a (the host does not expose heartbeat gaps without a protocol change)');
      say('fallbacks ${fellBack ? 1 : 0}');
      say('done crown $seat visits ${visits.length}');
    },
    skip: !godotHostEnabled,
    timeout: const Timeout(Duration(minutes: 14)),
  );
}
