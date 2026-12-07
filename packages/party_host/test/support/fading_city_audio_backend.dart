import 'dart:async';

import 'fake_city_audio_backend.dart';

/// A city engine whose voices stay audible for the whole of a fade, like the real one (an engine that goes quiet at
/// once on stop() would hide an overlap with the host's own loop).
class FadingCityAudioBackend extends FakeCityAudioBackend {
  /// Voice id to the song (start number, from 1) it belongs to.
  final songOf = <int, int>{};
  final _audible = <int>{};
  int _startCount = 0;

  /// The songs (start numbers) with at least one voice still sounding.
  Set<int> get audibleSongs => {for (final v in _audible) songOf[v]!};

  @override
  List<int> startSynced(List<({String name, double volume})> tracks) {
    final ids = super.startSynced(tracks);
    _startCount++;
    for (final id in ids) {
      songOf[id] = _startCount;
      _audible.add(id);
    }
    return ids;
  }

  @override
  void stop(List<int> voices, {Duration fade = Duration.zero}) {
    super.stop(voices, fade: fade);
    if (fade == Duration.zero) {
      _audible.removeAll(voices);
    } else {
      Timer(fade, () => _audible.removeAll(voices));
    }
  }
}
