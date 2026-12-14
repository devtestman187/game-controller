import 'package:flutter/widgets.dart';

import 'toy_look_scope.dart';

/// Whether a board is drawn as day or as night (lighting standard, section 1).
///
/// A board takes its time from [ToyBoardTime] and from nothing else; Mix is
/// resolved to plain day or night before it reaches here.
enum ToyTime { day, night }

/// Hands a board's time of day down the widget tree. The host puts one above
/// each game or map (the Map setting); a board reads it with [of].
final class ToyBoardTime extends InheritedWidget {
  const ToyBoardTime({super.key, required this.time, required super.child});

  /// The time of day every board below this scope draws.
  final ToyTime time;

  /// The time above [context], or null if there is no [ToyBoardTime].
  static ToyTime? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<ToyBoardTime>()?.time;

  /// The time above [context]; night when there is no [ToyBoardTime], so a
  /// board with no scope never draws half a day.
  static ToyTime of(BuildContext context) => maybeOf(context) ?? ToyTime.night;

  @override
  bool updateShouldNotify(ToyBoardTime oldWidget) => time != oldWidget.time;
}

/// The time a light animation reads: [t] while motion and effects are on, and
/// a pinned 0 under calm (MediaQuery.disableAnimations) or with Effects off, so
/// the lights hold a still pose (lighting standard, section 4). With no
/// [ToyLookScope] above, Effects count as on and the light moves.
double toyLightTime(BuildContext context, double t) {
  if (MediaQuery.disableAnimationsOf(context)) return 0;
  final look = ToyLookScope.maybeOf(context);
  if (look != null && !look.effects) return 0;
  return t;
}
