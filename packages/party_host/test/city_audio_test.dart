// tests-first: audio6a u6d. The player's logic runs on a fake backend and the fake sound player.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:game_assets/asset_manifest.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/city_audio.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stop_reveal_steps.dart';
import 'package:party_host/src/testing/adapter_fakes.dart';

import 'city/art/city_art_support.dart';
import 'support/fake_city_audio_backend.dart';

void main() {
  late FakeCityAudioBackend backend;
  late FakeSoundPlayer sounds;
  late CityAudio audio;

  setUp(() async {
    backend = FakeCityAudioBackend();
    sounds = FakeSoundPlayer();
    audio = CityAudio(backend: backend, sounds: sounds);
    await audio.load();
  });

  tearDown(() => audio.dispose());

  test('the theme starts its three stems together, in one start', () {
    audio.startTheme();
    expect(backend.starts, hasLength(1));
    expect(backend.starts.single.map((t) => t.name), ['city_theme_groove', 'city_theme_harmony', 'city_theme_lead']);
    expect(backend.loaded, containsAll(['city_theme_groove', 'city_theme_harmony', 'city_theme_lead', 'city_build']));
  });

  test('asking for the theme again does not restart it', () {
    audio.startTheme();
    audio.startTheme();
    expect(backend.starts, hasLength(1));
  });

  test('a theme asked for again while it plays leaves its voices alone, whatever the fade asked', () {
    audio.startTheme();
    audio.startTheme(fadeIn: const Duration(milliseconds: 1500));
    expect(backend.starts, hasLength(1));
    expect(backend.stopped, isEmpty, reason: 'no voice is stopped to start again');
    expect(backend.fades, isEmpty, reason: 'and none is faded');
  });

  test('a theme started with a fade-in begins silent and rises to its levels over that time', () {
    audio.setLeadUp(false);
    audio.startTheme(fadeIn: const Duration(milliseconds: 1500));
    expect(backend.starts.single.map((t) => t.volume), [0.0, 0.0, 0.0], reason: 'every stem starts silent');
    expect(backend.fades.map((f) => (f.voice, f.to, f.time.inMilliseconds)), [
      (1, 1.0, 1500),
      (2, 1.0, 1500),
      (3, 0.0, 1500),
    ], reason: 'groove and harmony rise to the music level, the lead stays off');
  });

  test('a fade-in at music level 0 (slider at 0 or muted) rises to silence', () {
    audio.setLevels(music: 0, sound: 1);
    audio.startTheme(fadeIn: const Duration(milliseconds: 1500));
    expect(backend.fades.map((f) => f.to), [0.0, 0.0, 0.0]);
  });

  test('the lead is off while the theme plays without it, and comes in and goes out over 800 ms', () {
    audio.setLeadUp(false);
    audio.startTheme();
    expect(backend.starts.single.map((t) => t.volume), [1.0, 1.0, 0.0], reason: 'the lead starts off');
    audio.setLeadUp(true);
    expect(backend.fades.last.to, cityLeadFar, reason: 'up to the far level while no one is near the Plaza');
    expect(backend.fades.last.time, cityLeadFade);
    audio.setNearPlaza(true);
    expect(backend.fades.last.to, 1.0, reason: 'a token near the Plaza brings it fully in');
    audio.setLeadUp(false);
    expect(backend.fades.last.to, 0.0);
    expect(backend.fades.last.time, cityLeadFade);
    expect(backend.starts, hasLength(1), reason: 'the same voices all along');
  });

  test('a lead that is up when the theme starts is up from the start', () {
    audio.setLeadUp(true);
    audio.startTheme();
    expect(backend.starts.single.map((t) => t.volume), [1.0, 1.0, cityLeadFar]);
  });

  test('a theme asked for before the files load starts once they are in', () async {
    final early = CityAudio(backend: backend, sounds: sounds);
    early.startTheme();
    expect(backend.starts, isEmpty);
    await early.load();
    expect(backend.starts, hasLength(1));
    early.dispose();
  });

  test('a load that failed (the engine was not up yet) is tried again when music is asked for', () async {
    final late = CityAudio(backend: backend..loadOk = false, sounds: sounds);
    await late.load();
    backend.loadOk = true;
    late.startTheme();
    await Future<void>.delayed(Duration.zero);
    expect(backend.starts, hasLength(1));
    late.dispose();
  });

  test('the build loop is one voice, and switching stops the other music', () {
    audio.startBuild();
    expect(backend.starts.single.map((t) => t.name), ['city_build']);
    audio.startTheme();
    expect(backend.stopped, [1]);
    expect(backend.starts, hasLength(2));
  });

  test('the lead stem is low until a player is near the Plaza, then swells, then falls back', () {
    audio.startTheme();
    final lead = backend.starts.single[2].volume;
    expect(lead, lessThan(backend.starts.single[0].volume));
    audio.setNearPlaza(true);
    expect(backend.volumes[3], 1.0);
    expect(backend.fades.last.voice, 3);
    expect(backend.fades.last.time, greaterThan(Duration.zero));
    audio.setNearPlaza(false);
    expect(backend.volumes[3], lead);
    expect(backend.volumes[1], 1.0, reason: 'the groove does not move');
  });

  test("the music ducks under Thumby's voice and comes back", () {
    audio.startTheme();
    audio.setSpeaking(true);
    expect(backend.volumes[1], lessThan(0.5));
    expect(backend.volumes[2], lessThan(0.5));
    audio.setSpeaking(false);
    expect(backend.volumes[1], 1.0);
  });

  test('the music level scales every stem, and zero is silence (muted)', () {
    audio.startTheme();
    audio.setLevels(music: 0.5, sound: 1);
    expect(backend.volumes[1], 0.5);
    audio.setLevels(music: 0, sound: 0);
    expect(backend.volumes.values.every((v) => v == 0), isTrue);
    audio.setLevels(music: 0.6, sound: 0.8);
    expect(backend.volumes[1], closeTo(0.6, 1e-9));
  });

  test('a stem that drifted from the groove is moved back; stems in step are left', () {
    audio.startTheme();
    backend.positions[1] = const Duration(seconds: 5);
    backend.positions[2] = const Duration(seconds: 5, milliseconds: 10);
    backend.positions[3] = const Duration(seconds: 5, milliseconds: 200);
    expect(audio.checkSync(), 1);
    expect(backend.seeks.single.voice, 3);
    expect(backend.seeks.single.to, const Duration(seconds: 5));
  });

  test('every City event plays its own sound', () {
    for (final e in CityAudioEvent.values) {
      audio.onEvent(e);
    }
    expect(sounds.played, [
      'city_overtake',
      'city_roadworks',
      'city_gate',
      'city_plaza',
      'city_bolt',
      'city_tile',
      'tick',
    ]);
  });

  test('a muted device plays no stinger or sound', () {
    audio.setLevels(music: 0, sound: 0);
    audio.onEvent(CityAudioEvent.plaza);
    expect(sounds.played, isEmpty);
  });

  test('stop stops the voices and the next start begins again', () {
    audio.startTheme();
    audio.stop();
    expect(backend.stopped, [1, 2, 3]);
    audio.startTheme();
    expect(backend.starts, hasLength(2));
  });

  test('every City file is bundled and credited', () {
    final credits = File('../../assets/CREDITS.md').readAsStringSync();
    for (final name in [...cityStemNames, cityBuildName, for (final e in CityAudioEvent.values) e.sound.eventName]) {
      expect(File('../../assets/audio/$name.ogg').existsSync(), isTrue, reason: name);
      expect(credits, contains('audio/$name.ogg'), reason: name);
    }
  });

  group('events from the stop', () {
    final board = standardBoard();
    final roads = [for (final d in board.districts.take(2)) d.id];
    final rules = CityRules.standard;

    CitySnapshot snap(int a, int b) => CitySnapshot(
      board: board,
      rules: rules,
      tilesBuilt: {roads[0]: a, roads[1]: b},
      tokens: [
        Token(playerId: 'p1', roadId: roads[0], tilePosition: 0),
        Token(playerId: 'p2', roadId: roads[1], tilePosition: 0),
      ],
      bolts: null,
      hasRoadworks: false,
    );

    test('a tile that passes a rival sounds the tile and the overtake', () {
      final step = RevealStep(frame: snap(3, 2), playerId: 'p1', passedId: 'p2', isLast: false);
      expect(cityStepEvents(step), [CityAudioEvent.roadTile, CityAudioEvent.overtake]);
    });

    test('a plain tile is only the tile sound', () {
      final step = RevealStep(frame: snap(1, 0), playerId: 'p1', passedId: null, isLast: false);
      expect(cityStepEvents(step), [CityAudioEvent.roadTile]);
    });

    test('the tile that reaches the Plaza is the Plaza stinger', () {
      final step = RevealStep(frame: snap(rules.roadLength, 2), playerId: 'p1', passedId: 'p2', isLast: true);
      expect(cityStepEvents(step), [CityAudioEvent.plaza]);
    });

    test('a reveal: gate opened, roadworks, and a Save each sound once', () {
      final events = cityRevealEvents(const [
        StopReveal(playerId: 'p1', builds: 0, saved: false, byDefault: false, openedGate: true),
        StopReveal(playerId: 'p2', builds: 1, saved: false, byDefault: false, roadCrew: true),
        StopReveal(playerId: 'p3', builds: 0, saved: true, byDefault: false),
        StopReveal(playerId: 'p4', builds: 0, saved: true, byDefault: false),
        StopReveal(playerId: 'p5', builds: 0, saved: true, byDefault: true),
      ]);
      expect(events, [CityAudioEvent.gateOpen, CityAudioEvent.roadworks, CityAudioEvent.bolt]);
    });

    test('near the Plaza means a token within two tiles of the end of its road', () {
      expect(cityNearPlaza(snap(rules.roadLength - 3, 0)), isFalse);
      expect(cityNearPlaza(snap(rules.roadLength - 2, 0)), isTrue);
    });

    test("every event's sound is a bundled name", () {
      for (final e in CityAudioEvent.values) {
        expect(SoundKey.byEventName(e.sound.eventName), e.sound);
      }
    });
  });

  group('after the sound engine restarts', () {
    Future<void> settle() async {
      for (var i = 0; i < 5; i++) {
        await Future<void>.delayed(Duration.zero);
      }
    }

    test('M1: the theme playing, then a restart, gives one new 3-stem start', () async {
      audio.startTheme();
      expect(backend.starts, hasLength(1));
      await sounds.restart();
      await settle();
      expect(backend.starts, hasLength(2));
      expect(backend.starts.last.map((t) => t.name), cityStemNames);
      expect(backend.live.length, 4);
      expect(backend.forgets, 1);
    });

    test('M2: the build loop playing, then a restart, gives exactly one new voice', () async {
      audio.startBuild();
      expect(backend.starts, hasLength(1));
      await sounds.restart();
      await settle();
      expect(backend.starts, hasLength(2));
      expect(backend.starts.last.map((t) => t.name), [cityBuildName]);
      expect(backend.starts.last, hasLength(1));
    });

    test('M3: a faded stop with no restart forgets nothing and loads nothing again', () async {
      audio.startTheme();
      audio.stop(fade: const Duration(milliseconds: 500));
      await settle();
      expect(backend.forgets, 0);
      expect(backend.loaded, hasLength(4));
      expect(backend.starts, hasLength(1));
    });

    test('M4: an engine still down throws nothing and starts nothing; a later restart brings the music back', () async {
      audio.startTheme();
      backend.loadOk = false;
      await sounds.restart();
      await settle();
      expect(backend.starts, hasLength(1));
      backend.loadOk = true;
      await sounds.restart();
      await settle();
      expect(backend.starts, hasLength(2));
      expect(backend.starts.last.map((t) => t.name), cityStemNames);
    });

    test('M5: a restart during a load in flight gives one start; dispose and restart after it are quiet', () async {
      final gate = Completer<void>();
      final early = CityAudio(backend: FakeCityAudioBackend()..loadGate = gate.future, sounds: sounds);
      final slow = early.backend as FakeCityAudioBackend;
      early.startTheme();
      await settle();
      await sounds.restart();
      await settle();
      gate.complete();
      await settle();
      expect(slow.starts, hasLength(1));
      expect(slow.forgets, 1);

      early.dispose();
      final forgets = slow.forgets;
      final loads = slow.loaded.length;
      await sounds.restart();
      await settle();
      expect(slow.forgets, forgets);
      expect(slow.loaded, hasLength(loads));
      expect(slow.starts, hasLength(1));
    });

    test('M5: a one-shot event still plays after a restart', () async {
      await sounds.restart();
      await settle();
      audio.onEvent(CityAudioEvent.plaza);
      expect(sounds.played, [CityAudioEvent.plaza.sound.eventName]);
    });

    test(
      'M6: a start that throws once after a restart escapes nowhere; the next restart brings the music back',
      () async {
        audio.startTheme();
        backend.startThrowsOnce = true;
        await sounds.restart();
        await settle();
        expect(backend.starts, hasLength(1));
        await sounds.restart();
        await settle();
        expect(backend.starts, hasLength(2));
      },
    );
  });
}
