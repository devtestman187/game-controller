import 'package:game_assets/asset_manifest.dart';

/// What the sound player has loaded, for the screen and the log.
final class SoundStatus {
  const SoundStatus({required this.engine, this.ready = false, this.files = const {}, this.error});

  /// The audio engine's name, e.g. `flutter_soloud`.
  final String engine;

  /// Whether the engine started and every sound was loaded.
  final bool ready;

  /// Per sound: e.g. "hit.ogg, 1.55 s", "no file (silent)" or the load error.
  final Map<SoundKey, String> files;

  /// Set if the audio engine itself couldn't start (everything is silent).
  final String? error;

  /// How many sounds play for real, for the "N of M loaded" line.
  int get loaded => files.values.where((f) => f.contains(' s')).length;
}
