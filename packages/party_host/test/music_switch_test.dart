// B1 (play test): the host music switched back and forth between the menu song and the City Rush map song. These
// tests listen to what is audible after every pump, with a city engine whose faded voices stay audible until the
// fade ends (an engine that goes quiet at once on stop() hides the overlap).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/city_audio.dart';
import 'package:party_host/src/night/city_audio_provider.dart';
import 'package:party_host/src/ui/city_stop_panel.dart';
import 'package:party_host/src/ui/lobby_music.dart';

import 'support/fading_city_audio_backend.dart';
import 'support/host_harness.dart';

void main() {
  late FadingCityAudioBackend backend;
  late List<({bool lobby, Set<int> city, bool panel})> heard;
  late List<String> startOrder;
  var panels = 0;
  var seenLobbyStarts = 0;
  var seenCityStarts = 0;

  void record() {
    // Starts in order of arrival: lobby starts and city starts are told apart by their counters.
    while (seenLobbyStarts < sounds.loopStarts.length) {
      startOrder.add(sounds.loopStarts[seenLobbyStarts++]);
    }
    while (seenCityStarts < backend.starts.length) {
      startOrder.add('city:${backend.starts[seenCityStarts++].first.name}');
    }
    heard.add((lobby: sounds.loop != null, city: backend.audibleSongs, panel: panels > 0));
  }

  Future<void> pumpPicker(WidgetTester tester) async {
    backend = FadingCityAudioBackend();
    heard = [];
    startOrder = [];
    panels = 0;
    seenLobbyStarts = 0;
    seenCityStarts = 0;
    await pumpHost(tester, screen: const StubHome(), overrides: [cityAudioBackendProvider.overrideWithValue(backend)]);
    restoreLifecycle(tester);
    await tapVisible(tester, find.byKey(const Key('openPlay')));
    await tester.pumpAndSettle();
    record();
  }

  /// Pumps [ms] in 50 ms frames, listening after each one.
  Future<void> run(WidgetTester tester, int ms) async {
    for (var t = 0; t < ms; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
      record();
    }
  }

  NavigatorState navigator(WidgetTester tester) => tester.state<NavigatorState>(find.byType(Navigator).first);

  // The stop's panel under the map's city hold, as the map home mounts them.
  Route<void> newRoute() => MaterialPageRoute<void>(
    builder: (_) => const Scaffold(body: CityThemeHold(child: CityStopPanel())),
  );

  Future<Route<void>> openStop(WidgetTester tester) async {
    final route = newRoute();
    unawaited(navigator(tester).push(route));
    panels++;
    await run(tester, 400);
    return route;
  }

  Future<void> closeStop(WidgetTester tester, Route<void> route) async {
    navigator(tester).removeRoute(route);
    panels--;
    await tester.pump();
    record();
  }

  CityAudio audioOf(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(Scaffold).last)).read(cityAudioProvider);

  void expectClean({bool checkRepeats = true}) {
    for (var i = 0; i < heard.length; i++) {
      final h = heard[i];
      final songs = h.city.length + (h.lobby ? 1 : 0);
      expect(songs, lessThanOrEqualTo(1), reason: 'step $i: two songs audible (lobby ${h.lobby}, city ${h.city})');
      if (h.panel) expect(h.lobby, isFalse, reason: 'step $i: the lobby loop sounds while a stop panel is up');
    }
    for (var i = 1; checkRepeats && i < startOrder.length; i++) {
      expect(startOrder[i], isNot(startOrder[i - 1]), reason: 'start $i repeats $startOrder');
    }
  }

  testWidgets('a closing stop panel: the lobby loop starts only once the city song has faded out', (tester) async {
    await pumpPicker(tester);
    final route = await openStop(tester);
    expect(backend.audibleSongs, hasLength(1), reason: 'the map hold plays the theme');
    await run(tester, 200);
    await closeStop(tester, route);
    await run(tester, 600);
    expectClean();
    expect(sounds.loop, 'lobby', reason: 'the lobby is back at the end');
    expect(backend.audibleSongs, isEmpty);
  });

  testWidgets('map home, a stop with its reveal, close, map home again: the theme only, never two songs', (
    tester,
  ) async {
    await pumpPicker(tester);
    final route = await openStop(tester);
    audioOf(tester).setLeadUp(true);
    await run(tester, 500);
    audioOf(tester).setLeadUp(false);
    await run(tester, 500);
    await closeStop(tester, route);
    await run(tester, 800);
    final again = await openStop(tester);
    await run(tester, 300);
    await closeStop(tester, again);
    await run(tester, 800);
    expectClean();
    expect(startOrder.where((s) => s.startsWith('city:')), [
      'city:city_theme_groove',
      'city:city_theme_groove',
    ], reason: 'one theme start per map visit, no build song');
    expect(sounds.loop, 'lobby');
  });

  testWidgets('one panel closing and a new one opening in the same frame: the lobby never sounds, no restart', (
    tester,
  ) async {
    await pumpPicker(tester);
    final first = await openStop(tester);
    await run(tester, 300);
    final second = newRoute();
    navigator(tester).removeRoute(first);
    unawaited(navigator(tester).push(second));
    await run(tester, 800);
    await closeStop(tester, second);
    await run(tester, 600);
    expectClean();
    expect(startOrder.where((s) => s.startsWith('city:')), ['city:city_theme_groove'], reason: 'one start in all');
    expect(sounds.loop, 'lobby');
  });

  testWidgets('the engine restarts while the city music is still loading: one song, started once', (tester) async {
    backend = FadingCityAudioBackend();
    final gate = Completer<void>();
    backend.loadGate = gate.future;
    heard = [];
    startOrder = [];
    panels = 0;
    seenLobbyStarts = 0;
    seenCityStarts = 0;
    await pumpHost(tester, screen: const StubHome(), overrides: [cityAudioBackendProvider.overrideWithValue(backend)]);
    restoreLifecycle(tester);
    await tapVisible(tester, find.byKey(const Key('openPlay')));
    await tester.pumpAndSettle();
    record();
    final route = await openStop(tester);
    await run(tester, 100);
    await sounds.restart();
    await run(tester, 100);
    gate.complete();
    await run(tester, 500);
    expect(backend.starts, hasLength(1), reason: 'the theme starts once, after the load');
    expect(backend.audibleSongs, hasLength(1));
    await closeStop(tester, route);
    await run(tester, 600);
    expectClean();
    expect(sounds.loop, 'lobby');
  });
}
