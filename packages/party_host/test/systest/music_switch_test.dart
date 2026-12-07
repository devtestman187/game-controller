import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/night/city_audio_provider.dart';
import 'package:party_host/src/providers.dart';
import 'package:party_host/testing.dart' show FakeSoundPlayer;

import '../support/fading_city_audio_backend.dart';
import 'maphome_tv_support.dart';
import 'systest_support.dart';

/// S-music (docs/test/system-test-plan.md): the host's music over a City Rush night. At most one song sounds at every
/// step, and the lobby loop is back only once the city song has faded out.
void main() {
  systestWidgets('S-music: night start, a stop with its reveal, map home: one song at a time', (tester) async {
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
    }

    Future<void> run(String step, int ms) async {
      for (var t = 0; t < ms; t += 50) {
        await tester.pump(const Duration(milliseconds: 50));
        listen(step);
      }
    }

    await run('night start', 400);
    expect(sounds.loop, 'lobby', reason: 'map home plays the lobby loop');
    expect(backend.audibleSongs, isEmpty);

    await playGame(rig, 1);
    await run('stop open', 400);
    expect(sounds.loop, isNull, reason: 'the lobby loop is silent while the stop is up');
    expect(backend.audibleSongs, hasLength(1), reason: 'the stop build loop plays');

    var lobbyWhileCity = false;
    final done = rig.finishStop(1, picks: everyoneSaves(rig));
    for (var i = 0; i < 400; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      listen('reveal');
      if (sounds.loop != null && backend.audibleSongs.isNotEmpty) lobbyWhileCity = true;
      if (sounds.loop != null) break;
    }
    await done;
    expect(lobbyWhileCity, isFalse, reason: 'the lobby loop never sounds over the city song: $trace');
    expect(
      backend.starts.map((t) => t.first.name),
      ['city_build', 'city_theme_groove'],
      reason: 'the build loop while the picks are open, the theme at the reveal',
    );

    // The stop is over: the panel closes, the city song fades out over 300 ms, and only then the lobby loop returns.
    await run('stop closed', 100);
    await run('map home', 1000);
    expect(backend.audibleSongs, isEmpty, reason: 'the city song has faded out');
    expect(sounds.loop, 'lobby', reason: 'back on map home, the lobby loop plays');
    final lobbyStarts = sounds.loopStarts.where((s) => s == 'lobby').length;
    expect(lobbyStarts, 2, reason: 'once at night start, once after the stop: $trace');
  });
}
