/// The City Rush stop's music and sounds (M17 audio6a): the theme as three stems that play in step, the build loop,
/// the lead swelling when a player is near the Plaza, the music ducking under Thumby's voice, and the stingers and
/// sounds the stop's events raise.
///
/// The logic is here and has no audio engine: [CityAudioBackend] is what it asks of one, so a test stands in for it.
/// The one-shot sounds go through the app's [SoundPlayer], which already plays them at the Sounds volume.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:game_assets/asset_manifest.dart';

import '../sound.dart';
import 'art/city_scene.dart';
import 'stop_cards.dart';
import 'stop_reveal_steps.dart';

/// What the stop's events sound like: the stingers (overtake, roadworks, gate open, Plaza), the two small sounds and
/// the tick of the "Building in" countdown.
enum CityAudioEvent {
  overtake(SoundKey.cityOvertake),
  roadworks(SoundKey.cityRoadworks),
  gateOpen(SoundKey.cityGate),
  plaza(SoundKey.cityPlaza),
  bolt(SoundKey.cityBolt),
  roadTile(SoundKey.cityTile),
  countdownTick(SoundKey.tick);

  const CityAudioEvent(this.sound);

  /// The sound this event plays.
  final SoundKey sound;
}

/// What [CityAudio] asks of an audio engine; [SoLoudCityBackend] is the app's.
abstract interface class CityAudioBackend {
  /// Loads the files named (`city_build`, ...); false when any failed, so nothing plays.
  Future<bool> load(List<String> names);

  /// Starts every track looping, all released at the same instant so they stay in step; returns the voices in order.
  List<int> startSynced(List<({String name, double volume})> tracks);

  /// Sets how loud [voice] sounds now.
  void setVolume(int voice, double volume);

  /// Moves [voice] to [to] of its volume over [time].
  void fadeVolume(int voice, double to, Duration time);

  /// How far [voice] has played.
  Duration position(int voice);

  /// Moves [voice] to [to].
  void seek(int voice, Duration to);

  /// Stops [voices], over [fade] when one is given.
  void stop(List<int> voices, {Duration fade = Duration.zero});

  /// Drops every source and handle after the engine restarted: they died with it, so nothing is stopped or disposed.
  void forget();
}

/// The theme's three stems, in the order they start; the groove is the clock the other two are held to.
const cityStemNames = ['city_theme_groove', 'city_theme_harmony', 'city_theme_lead'];

/// The 15 s loop under a stop while its picks are open.
const cityBuildName = 'city_build';

/// The lead stem's index in [cityStemNames].
const _leadIndex = 2;

/// The lead's volume when no one is near the Plaza, as a share of the music level.
const cityLeadFar = 0.3;

/// How much of itself the music keeps under Thumby's voice.
const cityDuckLevel = 0.3;

/// How far a stem may wander from the groove before [CityAudio.checkSync] moves it back.
const cityDriftLimit = Duration(milliseconds: 40);

/// How long the lead takes to swell or fall, the duck to go down and to come back.
const cityLeadFade = Duration(milliseconds: 800);
const _duckDownFade = Duration(milliseconds: 150);
const _duckUpFade = Duration(milliseconds: 600);

/// How often a playing theme is checked for drift.
const cityDriftCheckEvery = Duration(seconds: 5);

/// The sounds of the tile [step] reveals: the tile, then the stinger it earns. The tile that finishes a road is the
/// Plaza's (alone); one that passes a rival adds the overtake.
List<CityAudioEvent> cityStepEvents(RevealStep step) {
  final frame = step.frame;
  final token = frame.tokens.where((t) => t.playerId == step.playerId).firstOrNull;
  final built = token == null ? 0 : (frame.tilesBuilt[token.roadId] ?? 0);
  if (token != null && built >= frame.rules.roadLength) return const [CityAudioEvent.plaza];
  return [CityAudioEvent.roadTile, if (step.passedId != null) CityAudioEvent.overtake];
}

/// The sounds of what the stop's picks did, each at most once: a gate opened, the road crew, a Bolt saved by choice.
List<CityAudioEvent> cityRevealEvents(List<StopReveal> reveal) => [
  if (reveal.any((r) => r.openedGate)) CityAudioEvent.gateOpen,
  if (reveal.any((r) => r.roadCrew)) CityAudioEvent.roadworks,
  if (reveal.any((r) => r.saved && !r.byDefault)) CityAudioEvent.bolt,
];

/// Whether any token is within [within] tiles of the Plaza (the end of its road): the lead swells then.
bool cityNearPlaza(CitySnapshot snapshot, {int within = 2}) =>
    snapshot.tokens.any((t) => !t.absent && snapshot.rules.roadLength - (snapshot.tilesBuilt[t.roadId] ?? 0) <= within);

/// The stop's music and sounds. Starts, swells, ducks and stops the music; plays an event's sound.
class CityAudio {
  /// [backend] is the audio engine's side, [sounds] plays the one-shots.
  CityAudio({required this.backend, required this.sounds}) {
    _restartSub = sounds.restarted.listen(_onRestarted);
  }

  final CityAudioBackend backend;
  final SoundPlayer sounds;

  double _music = 1;
  double _sound = 1;
  bool _near = false;

  /// Whether the lead stem sounds at all (up until a screen says otherwise, as the opening plays it).
  bool _leadUp = true;

  /// How long the next theme start comes in over; read by [_reconcile] when the start happens.
  Duration _fadeIn = Duration.zero;
  bool _speaking = false;
  bool _loaded = false;
  bool _loading = false;
  bool _disposed = false;

  /// What is wanted (`theme`, `build` or null) and what plays, with its voices.
  String? _wanted;
  String? _playing;
  List<int> _voices = const [];
  Timer? _watch;
  StreamSubscription<void>? _restartSub;

  /// Counts engine restarts: a load that began before one is stale when it ends.
  int _epoch = 0;

  /// Loads the music; anything wanted before it finished starts now. Never throws.
  Future<void> load() async {
    if (_loading) return;
    _loading = true;
    final epoch = _epoch;
    var loaded = false;
    try {
      loaded = await backend.load([...cityStemNames, cityBuildName]);
    } catch (e) {
      // The error type only: a message can carry file names or paths.
      debugPrint('City Rush music did not load: ${e.runtimeType}');
    }
    if (epoch != _epoch) return;
    _loaded = loaded;
    _loading = false;
    _reconcile();
  }

  /// The engine restarted: its sources and voices are dead, so forget them, load again and start what is wanted.
  void _onRestarted(void _) {
    if (_disposed) return;
    _epoch++;
    _loaded = false;
    _loading = false;
    _watch?.cancel();
    _watch = null;
    _voices = const [];
    _playing = null;
    try {
      backend.forget();
    } catch (_) {}
    unawaited(load());
  }

  /// Sets the music and the sound levels, 0 to 1 (0 while muted): the stems follow at once, and a sound level of 0 plays
  /// no sound.
  void setLevels({required double music, required double sound}) {
    _music = music;
    _sound = sound;
    _applyVolumes(Duration.zero);
  }

  /// The theme, three stems in step: for the map home and the stop on it. Does nothing while the theme already plays
  /// (the voices are never restarted); a new start comes in over [fadeIn].
  void startTheme({Duration fadeIn = Duration.zero}) {
    _wanted = 'theme';
    _retryLoad();
    if (_playing == 'theme') return;
    _fadeIn = fadeIn;
    _reconcile();
  }

  /// Raises the lead stem (to its proximity level, see [setNearPlaza]) or takes it out: the map home plays the theme
  /// with the lead off and the stop's reveal brings it in. A lead that is up when the theme starts is up from the start.
  void setLeadUp(bool up) {
    if (_leadUp == up) return;
    _leadUp = up;
    _applyVolumes(cityLeadFade);
  }

  /// The 15 s build loop: for a stop while its picks are open.
  void startBuild() {
    _wanted = 'build';
    _retryLoad();
    _reconcile();
  }

  /// Stops the music over [fade].
  void stop({Duration fade = Duration.zero}) {
    _wanted = null;
    _stopVoices(fade);
  }

  /// Swells the lead while [near] (a player is near the Plaza), and lets it fall back after.
  void setNearPlaza(bool near) {
    if (_near == near) return;
    _near = near;
    _applyVolumes(cityLeadFade);
  }

  /// The hook for Thumby's voice: ducks the music while [speaking] and brings it back after. Nothing calls it yet; the
  /// speech events of the Thumby host (M17 thumby1a) will.
  void setSpeaking(bool speaking) {
    if (_speaking == speaking) return;
    _speaking = speaking;
    _applyVolumes(speaking ? _duckDownFade : _duckUpFade);
  }

  /// Plays the sound of [event], unless sounds are off.
  void onEvent(CityAudioEvent event) {
    if (_disposed || _sound <= 0) return;
    sounds.play(event.sound.eventName);
  }

  /// Plays each of [events] in turn.
  void onEvents(Iterable<CityAudioEvent> events) => events.forEach(onEvent);

  /// Moves any stem more than [cityDriftLimit] away from the groove back to it; returns how many were moved.
  int checkSync() {
    if (_playing != 'theme' || _voices.length < 2) return 0;
    final clock = backend.position(_voices.first);
    var moved = 0;
    for (final voice in _voices.skip(1)) {
      final off = (backend.position(voice) - clock).abs();
      if (off > cityDriftLimit) {
        backend.seek(voice, clock);
        moved++;
      }
    }
    return moved;
  }

  /// Stops everything; the player is not used after.
  void dispose() {
    _disposed = true;
    unawaited(_restartSub?.cancel());
    _wanted = null;
    _stopVoices(Duration.zero);
  }

  /// The engine may have started after the first [load]: asking for music tries again until the files are in.
  void _retryLoad() {
    if (!_loaded && !_loading && !_disposed) unawaited(load());
  }

  void _reconcile() {
    if (_disposed || !_loaded || _wanted == _playing) return;
    _stopVoices(Duration.zero);
    final wanted = _wanted;
    if (wanted == null) return;
    try {
      final coming = _fadeIn > Duration.zero;
      _voices = backend.startSynced([
        for (var i = 0; i < _names(wanted).length; i++)
          (name: _names(wanted)[i], volume: coming ? 0.0 : _volume(wanted, i)),
      ]);
      _playing = wanted;
    } catch (_) {
      _voices = const [];
      _playing = null;
      return;
    }
    if (wanted == 'theme') {
      _watch = Timer.periodic(cityDriftCheckEvery, (_) => checkSync());
    }
    if (_fadeIn > Duration.zero) {
      // Start silent and rise to the levels, so nothing begins with a click.
      final fade = _fadeIn;
      _fadeIn = Duration.zero;
      _applyVolumes(fade);
    }
  }

  List<String> _names(String what) => what == 'theme' ? cityStemNames : const [cityBuildName];

  double _volume(String what, int index) {
    final isLead = what == 'theme' && index == _leadIndex;
    final lead = !isLead ? 1.0 : (!_leadUp ? 0.0 : (_near ? 1.0 : cityLeadFar));
    return _music * lead * (_speaking ? cityDuckLevel : 1.0);
  }

  void _applyVolumes(Duration fade) {
    final what = _playing;
    if (what == null) return;
    for (var i = 0; i < _voices.length; i++) {
      final volume = _volume(what, i);
      if (fade == Duration.zero) {
        backend.setVolume(_voices[i], volume);
      } else {
        backend.fadeVolume(_voices[i], volume, fade);
      }
    }
  }

  void _stopVoices(Duration fade) {
    _watch?.cancel();
    _watch = null;
    if (_voices.isNotEmpty) {
      try {
        backend.stop(_voices, fade: fade);
      } catch (_) {
        // The engine is gone: nothing left to stop.
      }
    }
    _voices = const [];
    _playing = null;
  }
}
