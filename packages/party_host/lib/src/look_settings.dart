import 'package:toy_look/toy_look.dart';

/// How this device shows the look (M13, docs/design/look-and-sound.md D1 and
/// D8): which palette the Look setting picks, and whether the effects are on.
///
/// Both are this device's own: a joined phone on an older device turns its
/// effects off without changing anyone else's screen, and each device follows
/// its own clock.
final class LookSettings {
  const LookSettings({this.choice = LookChoice.auto, this.effects = true, this.mapTime = MapTime.mix});

  /// The Look setting: Auto (by the device's local time), Sunny or Night.
  final LookChoice choice;

  /// The effects setting: the shaders and the menu motion, on this device
  /// only (D8). Off, every shape and colour is the same on the Canvas
  /// fallback.
  final bool effects;

  /// The Map setting: Mix (the games alternate day and night), Day or Night.
  final MapTime mapTime;

  /// The same settings with the given ones changed.
  LookSettings copyWith({LookChoice? choice, bool? effects, MapTime? mapTime}) =>
      LookSettings(choice: choice ?? this.choice, effects: effects ?? this.effects, mapTime: mapTime ?? this.mapTime);

  @override
  bool operator ==(Object other) =>
      other is LookSettings && other.choice == choice && other.effects == effects && other.mapTime == mapTime;

  @override
  int get hashCode => Object.hash(choice, effects, mapTime);
}

/// Which time of day the City Rush map shows (batch 4, the Map setting): Mix alternates the games, Day and Night hold one.
///
/// Saved by [name], like [LookChoice]: [fromName] reads an unknown or missing name as [mix].
enum MapTime {
  /// The games alternate day and night, from the Look palette at night start.
  mix,

  /// Always day.
  day,

  /// Always night.
  night;

  /// The choice saved as [name], or [mix] for an unknown or a missing name.
  static MapTime fromName(String? name) {
    for (final time in values) {
      if (time.name == name) return time;
    }
    return mix;
  }
}
