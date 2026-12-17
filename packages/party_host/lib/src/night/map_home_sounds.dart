import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../city/city_audio.dart';
import '../city/stop_cards.dart';
import 'city_audio_provider.dart';
import 'city_stop_provider.dart';
import 'night_final.dart';

/// The sounds of the map home's stop that follow the stop's state, not a drawing: the reveal's gate, roadworks and
/// Bolt sounds, and the theme's lead (up for the reveal, swelling near the Plaza, down after).
///
/// The sounds start when something watches this provider and stop with the last watcher, so they play with no widget
/// mounted (the Godot map home) and, with the 2D panel mounted too, still once each: there is one listener, however
/// many watch. The panel's own timed sounds (the countdown tick, the reveal's tile sounds) stay in the panel, since
/// the panel's animation sets their moments.
final mapHomeSoundsProvider = Provider.autoDispose<void>((ref) {
  final CityAudio audio = ref.watch(cityAudioProvider);
  List<StopReveal>? heardReveal;

  void sound(CityStopState? next) {
    final reveal = next?.reveal;
    if (next == null || reveal == null) {
      heardReveal = null;
      audio.setNearPlaza(false);
      audio.setLeadUp(next == null && ref.read(nightFinalProvider));
      return;
    }
    final after = next.after;
    audio.setNearPlaza(after != null && cityNearPlaza(after));
    audio.setLeadUp(true);
    if (!identical(heardReveal, reveal)) {
      heardReveal = reveal;
      audio.onEvents(cityRevealEvents(reveal));
    }
  }

  ref.listen(cityStopProvider, (_, next) => sound(next), fireImmediately: true);
});
