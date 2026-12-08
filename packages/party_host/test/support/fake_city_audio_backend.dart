import 'package:party_host/src/city/city_audio.dart';

/// A [CityAudioBackend] that plays nothing and records what it was asked: for the City Rush player's tests.
class FakeCityAudioBackend implements CityAudioBackend {
  /// The names asked to load.
  final loaded = <String>[];

  /// Whether [load] reports success.
  bool loadOk = true;

  /// Each start: the names and the volumes they began at, together.
  final starts = <List<({String name, double volume})>>[];

  /// Each voice's volume, by voice id; fades and sets both land here.
  final volumes = <int, double>{};

  /// Every fade asked: the voice, where to and how long.
  final fades = <({int voice, double to, Duration time})>[];

  /// How far each voice has played; a test moves them to make drift.
  final positions = <int, Duration>{};

  /// The seeks made.
  final seeks = <({int voice, Duration to})>[];

  /// The voices stopped, in order.
  final stopped = <int>[];

  /// Whether [stop] throws, as the engine does for handles from before it restarted.
  bool stopThrows = false;

  /// How many times [forget] was called.
  int forgets = 0;

  /// The names loaded and not forgotten since: what the engine holds.
  final live = <String>{};

  /// Whether the next [startSynced] throws (once), as an engine that is not up yet does.
  bool startThrowsOnce = false;

  /// Held by a test to keep [load] in flight until it completes the future.
  Future<void>? loadGate;

  int _next = 1;

  @override
  Future<bool> load(List<String> names) async {
    loaded.addAll(names);
    final gate = loadGate;
    if (gate != null) await gate;
    if (loadOk) live.addAll(names);
    return loadOk;
  }

  @override
  void forget() {
    forgets++;
    live.clear();
  }

  @override
  List<int> startSynced(List<({String name, double volume})> tracks) {
    if (startThrowsOnce) {
      startThrowsOnce = false;
      throw StateError('the engine is not up');
    }
    starts.add(tracks);
    final ids = <int>[];
    for (final t in tracks) {
      final id = _next++;
      ids.add(id);
      volumes[id] = t.volume;
      positions[id] = Duration.zero;
    }
    return ids;
  }

  @override
  void setVolume(int voice, double volume) => volumes[voice] = volume;

  @override
  void fadeVolume(int voice, double to, Duration time) {
    fades.add((voice: voice, to: to, time: time));
    volumes[voice] = to;
  }

  @override
  Duration position(int voice) => positions[voice] ?? Duration.zero;

  @override
  void seek(int voice, Duration to) {
    seeks.add((voice: voice, to: to));
    positions[voice] = to;
  }

  /// The fade of each stop asked, in order (zero for a hard stop).
  final stopFades = <Duration>[];

  @override
  void stop(List<int> voices, {Duration fade = Duration.zero}) {
    if (stopThrows) throw StateError('the engine restarted: the handles are old');
    stopFades.add(fade);
    stopped.addAll(voices);
    for (final v in voices) {
      volumes.remove(v);
    }
  }
}
