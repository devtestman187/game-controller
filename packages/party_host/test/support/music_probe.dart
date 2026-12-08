import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/testing.dart' show FakeSoundPlayer;

import 'fading_city_audio_backend.dart';

/// Pumps a widget test in 50 ms steps and records what is audible after each pump: the host's loop (menu song) and
/// the city voices, a voice still fading out counting as audible. Only changes are written to [trace], each with the
/// time since the probe began, so a failing expectation prints the whole order of songs.
class MusicProbe {
  MusicProbe(this.tester, this.sounds, this.backend);

  final WidgetTester tester;
  final FakeSoundPlayer sounds;
  final FadingCityAudioBackend backend;

  /// The changes of what is audible, in order.
  final trace = <String>[];

  /// Steps where more than one song sounded.
  final overlaps = <String>[];

  /// Every step where the host's own loop (the menu song) sounded, by name.
  final loopSteps = <String>[];

  int _elapsedMs = 0;
  String? _last;

  /// The audible city songs, by the name of their first stem.
  List<String> get citySongs => [for (final s in backend.audibleSongs) backend.starts[s - 1].first.name];

  /// The number of songs sounding now: the host's loop plus every audible city song.
  int get songs => backend.audibleSongs.length + (sounds.loop == null ? 0 : 1);

  /// The volume the lead stem of the audible theme is set to, or null when no theme voice is held.
  double? get leadVolume {
    for (final s in backend.audibleSongs) {
      final tracks = backend.starts[s - 1];
      final lead = tracks.indexWhere((t) => t.name.endsWith('lead'));
      if (lead < 0) continue;
      final ids = backend.songOf.entries.where((e) => e.value == s).map((e) => e.key).toList()..sort();
      return backend.volumes[ids[lead]];
    }
    return null;
  }

  /// Pumps [ms] in 50 ms steps, recording each.
  Future<void> run(String step, int ms) async {
    for (var t = 0; t < ms; t += 50) {
      await tester.pump(const Duration(milliseconds: 50));
      _elapsedMs += 50;
      record(step);
    }
  }

  /// Records what is audible now, under [step].
  void record(String step) {
    final lead = leadVolume;
    final state = 'menu=${sounds.loop} city=$citySongs${lead == null ? '' : ' lead=$lead'}';
    if (state != _last) {
      trace.add('${_elapsedMs}ms $step: $state');
      _last = state;
    }
    if (sounds.loop != null) loopSteps.add('${_elapsedMs}ms $step');
    if (songs > 1) overlaps.add('${_elapsedMs}ms $step: $state');
  }

  /// The trace as one text, for a failure reason.
  String get dump => trace.join('\n');
}
