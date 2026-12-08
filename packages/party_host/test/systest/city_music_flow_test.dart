import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_audio_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/testing.dart' show FakeSoundPlayer;

import '../support/fading_city_audio_backend.dart';
import '../support/music_probe.dart';
import 'maphome_tv_support.dart';
import 'systest_support.dart';

/// One city song on the City Rush map (music proposal, option A). The sequence is the owner's: results close, map
/// home, stop picks, reveal, stop end, next game start. Before the change this showed the menu song on the map and
/// hard switches between up to four songs; now the city theme plays alone, its lead rises at the reveal and falls
/// after, and it fades out under the next game.
const _bumperOnly = {'bumperRound'};

void main() {
  systestWidgets('city music: one city song from the map home to the next game, menu song never on the map', (
    tester,
  ) async {
    final sounds = FakeSoundPlayer();
    final backend = FadingCityAudioBackend();
    final rig = await openTv(
      tester,
      3,
      picker: NightPicker.shuffle,
      overrides: [
        soundPlayerProvider.overrideWithValue(sounds),
        cityAudioBackendProvider.overrideWithValue(backend),
        ...gameScreenOverrides(),
      ],
    );
    rig.container
        .read(nightSettingsProvider.notifier)
        .update(
          const NightSettings(picker: NightPicker.shuffle, length: NightLength.five, cityRush: true, pool: _bumperOnly),
        );
    final probe = MusicProbe(tester, sounds, backend);
    final problems = <String>[];
    void check(bool ok, String what) {
      if (!ok) problems.add(what);
    }

    // Results have closed: the map home is up.
    await probe.run('map home', 2000);
    check(probe.citySongs.length == 1, 'map home: the city theme should be the one song, saw ${probe.citySongs}');
    check(probe.citySongs.contains('city_theme_groove'), 'map home: the song should be the theme');
    check(sounds.loop == null, 'map home: the menu song should not play, saw ${sounds.loop}');
    check(probe.leadVolume == 0, 'map home: the lead should be off, saw ${probe.leadVolume}');
    check(
      backend.fades.any((f) => f.time == const Duration(milliseconds: 1500) && f.to > 0),
      'map home: the theme should fade in over 1.5 s, fades ${backend.fades}',
    );
    final themeStarts = backend.starts.length;

    // The stop opens: picks.
    await rig.play(rig.solo({for (final (i, id) in rig.seats.indexed) id: 9 - i}));
    await probe.run('stop picks', 1000);
    check(sounds.loop == null, 'stop picks: the menu song should not play');
    check(
      backend.starts.length == themeStarts,
      'stop picks: the theme should keep playing, starts ${backend.starts.length}',
    );
    check(!backend.starts.any((t) => t.first.name == 'city_build'), 'stop picks: the build song should not play');
    check(probe.leadVolume == 0, 'stop picks: the lead should stay off, saw ${probe.leadVolume}');

    // The reveal: the lead swells, the song stays. The stop's end follows.
    final done = rig.finishStop(1, picks: everyoneSaves(rig));
    await done;
    // The lead's own fades: up over 800 ms at the reveal, down over 800 ms after it.
    final lead = (backend.songOf.keys.toList()..sort())[2];
    final leadFades = [
      for (final f in backend.fades)
        if (f.voice == lead) f,
    ];
    check(
      leadFades.length == 3 &&
          leadFades[1].to > 0 &&
          leadFades[1].time == const Duration(milliseconds: 800) &&
          leadFades[2].to == 0 &&
          leadFades[2].time == const Duration(milliseconds: 800),
      'reveal: the lead should swell up over 800 ms and fall back, lead fades $leadFades',
    );
    await probe.run('stop end', 1500);
    check(probe.leadVolume == 0, 'stop end: the lead should be down again, saw ${probe.leadVolume}');
    check(probe.citySongs.length == 1, 'stop end: the theme should still play, saw ${probe.citySongs}');
    check(
      backend.starts.length == themeStarts,
      'stop: the theme should never restart, starts ${backend.starts.length}',
    );
    check(sounds.loop == null, 'stop end: the menu song should not play');

    // The next game starts: the theme fades out over about 1 s.
    await tester.pump();
    await tester.tap(find.byKey(const Key(mapHomeStartGame)));
    await probe.run('game start', 1500);
    check(find.byType(GameScreen).evaluate().isNotEmpty, 'game start: the game should be open');
    check(probe.citySongs.isEmpty, 'game start: the theme should be gone, saw ${probe.citySongs}');
    check(
      backend.stopFades.any((d) => d == const Duration(seconds: 1)),
      'game start: the theme should fade out over 1 s, stops ${backend.stopFades}',
    );
    check(probe.loopSteps.isEmpty, 'the menu song sounded at: ${probe.loopSteps}');
    check(probe.overlaps.isEmpty, 'two songs at once: ${probe.overlaps}');

    expect(problems, isEmpty, reason: 'order of songs:\n${probe.dump}\nfades: ${backend.fades}');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

/// The map home's button key, as the map-home systests name it.
const mapHomeStartGame = 'mapHomeStartGame';
