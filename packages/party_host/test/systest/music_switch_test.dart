import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/night/city_audio_provider.dart';
import 'package:party_host/src/providers.dart';
import 'package:party_host/testing.dart' show FakeSoundPlayer;

import '../support/fading_city_audio_backend.dart';
import 'maphome_tv_support.dart';
import 'systest_support.dart';

/// S-music (docs/test/system-test-plan.md): the host's music over a City Rush night. At most one song sounds at every
/// step: the city theme plays on the map from the start, through the stop's picks and its reveal, and the lobby loop
/// never sounds on the map. The whole way to the next game is walked in city_music_flow_test.dart.
void main() {
  systestWidgets('S-music: night start, a stop with its reveal, map home: one song at a time, the theme throughout', (
    tester,
  ) async {
    final sounds = FakeSoundPlayer();
    final backend = FadingCityAudioBackend();
    final rig = await openTv(
      tester,
      3,
      overrides: [soundPlayerProvider.overrideWithValue(sounds), cityAudioBackendProvider.overrideWithValue(backend)],
    );
    final trace = <String>[];
    void listen(String step) {
      final songs = backend.audibleSongs.length + (sounds.loop == null ? 0 : 1);
      trace.add('$step: lobby=${sounds.loop} city=${backend.audibleSongs}');
      expect(songs, lessThanOrEqualTo(1), reason: 'two songs at once at "$step": $trace');
      expect(sounds.loop, isNull, reason: 'the lobby loop sounded on the map at "$step": $trace');
    }

    Future<void> run(String step, int ms) async {
      for (var t = 0; t < ms; t += 50) {
        await tester.pump(const Duration(milliseconds: 50));
        listen(step);
      }
    }

    await run('night start', 400);
    expect(backend.audibleSongs, hasLength(1), reason: 'map home plays the city theme');
    expect(backend.starts.single.first.name, 'city_theme_groove');

    await playGame(rig, 1);
    await run('stop open', 400);
    expect(backend.audibleSongs, hasLength(1), reason: 'the theme plays on through the stop picks');

    final done = rig.finishStop(1, picks: everyoneSaves(rig));
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      listen('reveal');
    }
    await done;

    // The stop is over: the theme carries on, calm again, on the map home.
    await run('map home', 1500);
    expect(backend.audibleSongs, hasLength(1), reason: 'the theme still plays on the map home');
    expect(backend.starts.map((t) => t.first.name), [
      'city_theme_groove',
    ], reason: 'one start all night, no build song');
    expect(sounds.loopStarts, isEmpty, reason: 'the lobby loop never started: $trace');
  });
}
