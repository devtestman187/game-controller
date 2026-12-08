import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/city_snapshot.dart';
import 'package:party_host/src/night/city_audio_provider.dart';
import 'package:party_host/src/night/opening_plan.dart';
import 'package:party_host/src/night/variant.dart';
import 'package:party_host/src/ui/opening_stage.dart';
import 'package:party_host/testing.dart' show FakeSoundPlayer;

import '../support/fading_city_audio_backend.dart';
import '../support/music_probe.dart';
import 'city_rig.dart';
import 'maphome_tv_support.dart';
import 'systest_support.dart';

/// The city theme on the City Rush map (music proposal, option A) around the cases the order test
/// (city_music_flow_test.dart) does not walk: a dialog, a round, a hidden app, the sliders, the opening and the night's
/// end. Every case reads what is audible after each pump.
Future<(CityRig, MusicProbe, FakeSoundPlayer, FadingCityAudioBackend)> _open(WidgetTester tester) async {
  final sounds = FakeSoundPlayer();
  final backend = FadingCityAudioBackend();
  final rig = await openTv(
    tester,
    3,
    overrides: [soundPlayerProvider.overrideWithValue(sounds), cityAudioBackendProvider.overrideWithValue(backend)],
  );
  final probe = MusicProbe(tester, sounds, backend);
  await probe.run('map home', 2000);
  expect(backend.starts, hasLength(1), reason: 'the theme plays on the map: ${probe.dump}');
  return (rig, probe, sounds, backend);
}

NavigatorState _navigator(WidgetTester tester) => Navigator.of(tester.element(find.byKey(const Key('nightMapHome'))));

void main() {
  systestWidgets('a dialog over the map does not cut the theme', (tester) async {
    final (_, probe, sounds, backend) = await _open(tester);
    final context = tester.element(find.byKey(const Key('nightMapHome')));
    final closed = showDialog<void>(
      context: context,
      builder: (_) => const AlertDialog(title: Text('End the night?')),
    );
    await probe.run('dialog up', 1500);
    expect(probe.citySongs, ['city_theme_groove'], reason: 'the theme plays on: ${probe.dump}');
    expect(backend.stopped, isEmpty, reason: 'no voice was stopped');
    Navigator.of(context, rootNavigator: true).pop();
    await closed;
    await probe.run('dialog closed', 1500);
    expect(backend.starts, hasLength(1), reason: 'and is not restarted: ${probe.dump}');
    expect(probe.citySongs, ['city_theme_groove']);
    expect(sounds.loop, isNull);
    expect(probe.overlaps, isEmpty);
  });

  systestWidgets('a round opening fades the theme out over 1 s and it fades back in after the round', (tester) async {
    final (rig, probe, sounds, backend) = await _open(tester);
    final music = rig.container.read(lobbyMusicProvider);
    music.openRound();
    await probe.run('round open', 1200);
    expect(probe.citySongs, isEmpty, reason: 'the theme is gone under the round: ${probe.dump}');
    expect(backend.stopFades.last, const Duration(seconds: 1), reason: 'it left over 1 s');
    expect(sounds.loop, isNull, reason: 'the round has not reached its go: nothing else plays');
    music.closeRound();
    await probe.run('round closed', 2000);
    expect(probe.citySongs, ['city_theme_groove'], reason: 'the theme is back: ${probe.dump}');
    expect(backend.starts, hasLength(2), reason: 'one new start for the way back');
    expect(backend.fades.where((f) => f.time == const Duration(milliseconds: 1500)).length, 6, reason: 'both fade-ins');
    expect(probe.loopSteps, isEmpty, reason: 'the menu song never plays: ${probe.loopSteps}');
    expect(probe.overlaps, isEmpty);
  });

  systestWidgets('a hidden app stops the theme, a shown app brings it back', (tester) async {
    final (_, probe, sounds, backend) = await _open(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await probe.run('hidden', 500);
    expect(probe.citySongs, isEmpty, reason: 'nothing plays in the background: ${probe.dump}');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await probe.run('shown', 2000);
    expect(probe.citySongs, ['city_theme_groove'], reason: 'the theme returns: ${probe.dump}');
    expect(backend.starts, hasLength(2));
    expect(sounds.loop, isNull, reason: 'the menu song stays off');
    expect(probe.overlaps, isEmpty);
  });

  systestWidgets('the Music slider at 0 and Mute keep the theme silent, and a theme that starts then starts silent', (
    tester,
  ) async {
    final (rig, probe, _, backend) = await _open(tester);
    final settings = rig.container.read(soundSettingsProvider.notifier);
    List<double> levels() => [for (final v in backend.volumes.values) v];
    expect(levels().any((v) => v > 0), isTrue, reason: 'the theme sounds at the default level');
    settings.setMusicVolume(0);
    await probe.run('slider 0', 100);
    expect(levels(), everyElement(0.0), reason: 'every stem is at 0');
    settings.setMusicVolume(60);
    await probe.run('slider up', 100);
    expect(levels().any((v) => v > 0), isTrue, reason: 'raised again, it sounds');
    settings.setMuted(true);
    await probe.run('muted', 100);
    expect(levels(), everyElement(0.0), reason: 'muted: every stem at 0');
    final music = rig.container.read(lobbyMusicProvider)..openRound();
    await probe.run('round', 1200);
    music.closeRound();
    await probe.run('back', 2000);
    expect(backend.starts, hasLength(2));
    expect(levels(), everyElement(0.0), reason: 'a theme that starts while muted comes in silent');
    settings.setMuted(false);
    await probe.run('unmuted', 100);
    expect(levels().any((v) => v > 0), isTrue);
  });

  systestWidgets('the night end reveal keeps the theme with the lead up, and the lobby returns only on leaving', (
    tester,
  ) async {
    final (_, probe, sounds, backend) = await _open(tester);
    expect(probe.leadVolume, 0, reason: 'the lead is off on the map');
    unawaited(_navigator(tester).pushReplacement(MaterialPageRoute<void>(builder: (_) => const NightRevealScreen())));
    await probe.run('night reveal', 1500);
    expect(backend.starts, hasLength(1), reason: 'the theme is kept, not restarted: ${probe.dump}');
    expect(probe.citySongs, ['city_theme_groove']);
    expect(probe.leadVolume, greaterThan(0), reason: 'the lead is up at the night end');
    expect(sounds.loop, isNull, reason: 'no menu song inside the night');
    // The players leave the night: a menu screen takes the reveal's place.
    unawaited(
      Navigator.of(tester.element(find.byType(NightRevealScreen))).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: LobbyHold(child: SizedBox())),
        ),
      ),
    );
    await probe.run('left the night', 1500);
    expect(probe.citySongs, isEmpty, reason: 'the theme faded out: ${probe.dump}');
    expect(sounds.loop, 'lobby', reason: 'the menu song is back on a menu screen');
    final firstLobby = probe.trace.indexWhere((t) => t.contains('menu=lobby'));
    final lastCity = probe.trace.lastIndexWhere((t) => t.contains('city_theme') && t.contains('menu=null'));
    expect(firstLobby, greaterThan(lastCity), reason: 'only after the theme: ${probe.dump}');
    expect(probe.overlaps, isEmpty);
  });

  systestWidgets('the opening hands its theme to a map under it: nothing stops, nothing restarts', (tester) async {
    final (rig, probe, sounds, backend) = await _open(tester);
    final plan = OpeningPlan.from(night: rig.night, kids: false, long: true, gameOne: VariantGame.shapeRace);
    final context = tester.element(find.byKey(const Key('nightMapHome')));
    final done = Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => OpeningStage(plan: plan, snapshot: citySnapshot(rig.night)),
      ),
    );
    await probe.run('opening', 1000);
    expect(probe.leadVolume, greaterThan(0), reason: 'the opening plays the theme with its lead');
    Navigator.of(context).pop();
    await done;
    await probe.run('map again', 2000);
    expect(backend.starts, hasLength(1), reason: 'one theme start the whole time: ${probe.dump}');
    expect(backend.stopped, isEmpty, reason: 'no voice was stopped at the hand-over');
    expect(probe.citySongs, ['city_theme_groove']);
    expect(probe.leadVolume, 0, reason: 'the map has the lead off again');
    expect(sounds.loop, isNull);
    expect(probe.overlaps, isEmpty);
  });
}
