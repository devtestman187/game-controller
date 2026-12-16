import 'package:shared_preferences/shared_preferences.dart';

/// How the controls look over a game on this phone (m12 §2.7, PRD v2 C28),
/// saved between launches like the stick settings. It also holds how see-through
/// the Rally race bar is (race bar S3b).
final class ControlsSettings {
  const ControlsSettings({this.opacity = defaultOpacity, this.raceBarOpacity = defaultRaceBarOpacity});

  /// How opaque the controls are over a game until the player changes it.
  static const double defaultOpacity = 0.6;

  /// The faintest the controls go: below this the game hides them.
  static const double minOpacity = 0.2;

  /// Fully opaque: the controls as they are in controller mode.
  static const double maxOpacity = 1.0;

  /// The faintest the race bar's paper goes, set by a contrast test: the bar's ink (#2B2340) on the paper, blended at
  /// this amount over black (the darkest thing that can be under it) and over the road's brightest (#EFE8DC), must reach
  /// 4.5:1. Measured over black: 50% gives about 3.5:1 and 60% passes, so the floor is 60%.
  static const double minRaceBarOpacity = 0.6;

  /// Where the race bar starts: the floor plus one step (10%), or 70%, whichever is higher.
  static const double defaultRaceBarOpacity = 0.7;

  /// 0.2 to 1: how opaque the controls are while a game shows behind them.
  /// Sizes and touch areas don't change with it (C14 to C16).
  final double opacity;

  /// [minRaceBarOpacity] to 1: how much of the race bar's and the message's paper shows. Only their backgrounds fade.
  final double raceBarOpacity;

  ControlsSettings copyWith({double? opacity, double? raceBarOpacity}) =>
      ControlsSettings(opacity: opacity ?? this.opacity, raceBarOpacity: raceBarOpacity ?? this.raceBarOpacity);

  static ControlsSettings load(SharedPreferences prefs) => ControlsSettings(
    opacity: (prefs.getDouble('controlsOpacity') ?? defaultOpacity).clamp(minOpacity, maxOpacity),
    raceBarOpacity: (prefs.getDouble('raceBarOpacity') ?? defaultRaceBarOpacity).clamp(minRaceBarOpacity, maxOpacity),
  );

  Future<void> save(SharedPreferences prefs) async {
    await prefs.setDouble('controlsOpacity', opacity);
    await prefs.setDouble('raceBarOpacity', raceBarOpacity);
  }
}
