import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../city/city_audio.dart';
import '../city/city_audio_soloud.dart';
import '../providers.dart';
import '../sound_settings.dart';

/// The audio engine's side of the City Rush music. A test overrides it with a fake.
final cityAudioBackendProvider = Provider<CityAudioBackend>((ref) => SoLoudCityBackend());

/// The City Rush stop's music and sounds (M17 audio6a), at this device's Music and Sounds volumes and silent while
/// muted, like the rest of the host's audio.
final cityAudioProvider = Provider<CityAudio>((ref) {
  final audio = CityAudio(backend: ref.watch(cityAudioBackendProvider), sounds: ref.watch(soundPlayerProvider));
  ref.listen(
    soundSettingsProvider,
    (_, s) => audio.setLevels(music: s.musicLevel, sound: s.soundLevel),
    fireImmediately: true,
  );
  unawaited(audio.load());
  ref.onDispose(audio.dispose);
  return audio;
});
