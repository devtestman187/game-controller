/// [CityAudioBackend] on flutter_soloud (M17 audio6a): the stems are started paused, put in one voice group and
/// released with one call, so they begin on the same audio block and stay in step.
library;

import 'dart:async';

import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:game_assets/asset_manifest.dart';

import 'city_audio.dart';

/// The app's audio engine, for the City Rush music. Every call is a no-op while the engine is not running.
/// A level change is a very short fade: a fade still running (the lead's swell) would otherwise win over a plain set.
const _setFade = Duration(milliseconds: 20);

class SoLoudCityBackend implements CityAudioBackend {
  SoLoudCityBackend();

  final _sources = <String, AudioSource>{};
  final _handles = <int, SoundHandle>{};

  SoLoud get _soloud => SoLoud.instance;

  @override
  Future<bool> load(List<String> names) async {
    if (!_soloud.isInitialized) return false;
    for (final name in names) {
      if (_sources.containsKey(name)) continue;
      _sources[name] = await _soloud.loadAsset(assetKey('audio/$name.ogg'));
    }
    return true;
  }

  @override
  List<int> startSynced(List<({String name, double volume})> tracks) {
    final handles = <SoundHandle>[];
    try {
      for (final t in tracks) {
        handles.add(_soloud.play(_sources[t.name]!, looping: true, volume: t.volume, paused: true));
      }
    } catch (_) {
      for (final h in handles) {
        unawaited(_soloud.stop(h));
      }
      rethrow;
    }
    if (handles.length > 1) {
      final group = _soloud.createVoiceGroup();
      _soloud.addVoicesToGroup(group, handles);
      _soloud.setPause(group, false);
      _soloud.destroyVoiceGroup(group);
    } else {
      for (final h in handles) {
        _soloud.setPause(h, false);
      }
    }
    return [
      for (final h in handles)
        () {
          _handles[h.id] = h;
          return h.id;
        }(),
    ];
  }

  @override
  void setVolume(int voice, double volume) => _handle(voice).let((h) => _soloud.fadeVolume(h, volume, _setFade));

  @override
  void fadeVolume(int voice, double to, Duration time) => _handle(voice).let((h) => _soloud.fadeVolume(h, to, time));

  @override
  Duration position(int voice) => _handle(voice).let((h) => _soloud.getPosition(h)) ?? Duration.zero;

  @override
  void seek(int voice, Duration to) => _handle(voice).let((h) => _soloud.seek(h, to));

  @override
  void stop(List<int> voices, {Duration fade = Duration.zero}) {
    for (final voice in voices) {
      final handle = _handles.remove(voice);
      if (handle == null || !_soloud.getIsValidVoiceHandle(handle)) continue;
      if (fade == Duration.zero) {
        unawaited(_soloud.stop(handle));
      } else {
        _soloud.fadeVolume(handle, 0, fade);
        _soloud.scheduleStop(handle, fade);
      }
    }
  }

  @override
  void forget() {
    _sources.clear();
    _handles.clear();
  }

  SoundHandle? _handle(int voice) {
    final handle = _handles[voice];
    if (handle == null || !_soloud.isInitialized || !_soloud.getIsValidVoiceHandle(handle)) return null;
    return handle;
  }
}

extension on SoundHandle? {
  R? let<R>(R Function(SoundHandle) f) {
    final h = this;
    return h == null ? null : f(h);
  }
}
