// The lobby loop is silent while a map stop is up (the owner heard both at once): the map's city hold keeps it off and plays the theme under the panel. Two tests below are regression guards: they also pass without the hold (HostMusic.dispose and CityAudio already swallow those cases) and stay so no later change breaks them.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_audio_provider.dart';
import 'package:party_host/src/ui/city_stop_panel.dart';

import 'support/fake_city_audio_backend.dart';
import 'support/host_harness.dart';

void main() {
  late FakeCityAudioBackend backend;

  /// The picker is open (the lobby plays); the stop's panel is not mounted yet.
  Future<void> pumpPicker(WidgetTester tester, {List<Override> overrides = const []}) async {
    backend = FakeCityAudioBackend();
    await pumpHost(
      tester,
      screen: const StubHome(),
      overrides: [cityAudioBackendProvider.overrideWithValue(backend), ...overrides],
    );
    restoreLifecycle(tester);
    await tapVisible(tester, find.byKey(const Key('openPlay')));
    await tester.pumpAndSettle();
    expect(sounds.loop, 'lobby');
  }

  NavigatorState navigator(WidgetTester tester) => tester.state<NavigatorState>(find.byType(Navigator).first);

  /// Pushes a route holding a [CityStopPanel], as the stop's own screen does, and returns it so a test can pop it.
  Future<Route<void>> openStop(WidgetTester tester) async {
    final route = MaterialPageRoute<void>(
      builder: (_) => const Scaffold(body: CityThemeHold(child: CityStopPanel())),
    );
    unawaited(navigator(tester).push(route));
    await tester.pumpAndSettle();
    return route;
  }

  Future<void> closeStop(WidgetTester tester, Route<void> route) async {
    navigator(tester).removeRoute(route);
    await tester.pumpAndSettle();
    // The lobby loop waits for the city music's 300 ms fade-out, then starts on the next frame.
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  }

  ProviderContainer containerOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(Scaffold).last));

  testWidgets('a stop up silences the lobby loop and the city music plays; gone, the lobby is back once', (
    tester,
  ) async {
    await pumpPicker(tester);
    final route = await openStop(tester);
    await tester.pump();

    expect(sounds.loop, isNull, reason: 'the lobby loop is silent while the stop is up');
    expect(backend.starts, hasLength(1), reason: 'the city theme plays');

    await closeStop(tester, route);
    expect(sounds.loop, 'lobby');
    expect(sounds.loopStarts, ['lobby', 'lobby'], reason: 'the lobby starts exactly once more');
    expect(backend.stopped, isNotEmpty, reason: 'the city music is faded out with the panel');
  });

  testWidgets('a first stop and a later stop each silence the lobby and give it back once', (tester) async {
    await pumpPicker(tester);
    for (var i = 1; i <= 2; i++) {
      final route = await openStop(tester);
      expect(sounds.loop, isNull, reason: 'stop $i silences the lobby');
      await closeStop(tester, route);
      expect(sounds.loop, 'lobby');
      expect(sounds.loopStarts, hasLength(i + 1), reason: 'one start per return');
    }
  });

  testWidgets('hidden then shown while the stop is up keeps the lobby silent', (tester) async {
    await pumpPicker(tester);
    final route = await openStop(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump();
    expect(sounds.loop, isNull, reason: 'shown again, the hold still keeps the lobby off');

    await closeStop(tester, route);
    expect(sounds.loop, 'lobby');
  });

  testWidgets('two panels alive in a transition keep the lobby silent, then it is back once', (tester) async {
    await pumpPicker(tester);
    final first = await openStop(tester);
    final second = MaterialPageRoute<void>(
      builder: (_) => const Scaffold(body: CityThemeHold(child: CityStopPanel())),
    );
    unawaited(navigator(tester).push(second));
    await tester.pumpAndSettle();
    await closeStop(tester, first);
    expect(sounds.loop, isNull, reason: 'the old panel went after the new one mounted');

    await closeStop(tester, second);
    expect(sounds.loop, 'lobby');
    expect(sounds.loopStarts, ['lobby', 'lobby']);
  });

  testWidgets('guard: the scope leaving with a panel up never throws and leaves no loop playing', (tester) async {
    await pumpPicker(tester);
    await openStop(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(sounds.loop, isNull);
  });

  testWidgets('guard: a panel disposed after the sound engine restarted never throws', (tester) async {
    await pumpPicker(tester);
    final route = await openStop(tester);
    backend.stopThrows = true;
    await sounds.restart();
    await closeStop(tester, route);
    expect(tester.takeException(), isNull);
    expect(sounds.loop, 'lobby');
  });

  testWidgets('a TV host and a phone host both silence the lobby under the stop', (tester) async {
    for (final isTv in [true, false]) {
      await pumpPicker(tester, overrides: [toyTvProvider.overrideWithValue(isTv)]);
      final route = await openStop(tester);
      expect(sounds.loop, isNull, reason: 'tv: $isTv');
      await closeStop(tester, route);
      expect(sounds.loop, 'lobby', reason: 'tv: $isTv');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the hold is above a waiting card and a playing round, and release is never below zero', (tester) async {
    await pumpPicker(tester);
    final container = containerOf(tester);
    final music = container.read(lobbyMusicProvider);
    final writer = Object();

    music.openRound();
    music.roundScreenOpened(writer, waiting: true);
    await tester.pump();
    expect(sounds.loop, 'lobby', reason: 'a waiting card plays the lobby loop');
    music.holdSilent();
    await tester.pump();
    expect(sounds.loop, isNull, reason: 'the hold is above the waiting branch');
    music.release();
    music.release();
    await tester.pump();
    expect(sounds.loop, 'lobby', reason: 'an extra release changes nothing');

    music.roundScreenOpened(writer);
    container.read(roundPhaseProvider).value = RoundPhase.playing;
    await tester.pump();
    expect(sounds.loop, 'round');
    music.holdSilent();
    await tester.pump();
    expect(sounds.loop, isNull, reason: 'the hold is above the round branch');
    music.release();
    await tester.pump();
    expect(sounds.loop, 'round');
  });

  testWidgets('a stop logs when it opens and when it closes', (tester) async {
    await pumpPicker(tester);
    final log = containerOf(tester).read(logProvider);
    final route = await openStop(tester);
    await closeStop(tester, route);
    final lines = log.lines.map((l) => l.toString()).toList();
    expect(lines.any((l) => l.contains('Map stop opened')), isTrue);
    expect(lines.any((l) => l.contains('Map stop closed')), isTrue);
  });
}
