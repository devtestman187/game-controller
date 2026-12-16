/// How the app wants the Wind-Up Rally phone HUD ([RallyPhoneHud]) drawn: not at all while a results card is up
/// ([hidden]), and with the bar's and the message's paper at [opacity] (1.0 is fully opaque). The app puts it above the
/// game's view; a game with none above it draws as before. Only the two backgrounds fade: the text, the gold place chip,
/// the bolt and the drift charge stay fully opaque.
library;

import 'package:flutter/widgets.dart';

class RallyHudLook extends InheritedWidget {
  const RallyHudLook({super.key, this.opacity = 1.0, this.hidden = false, required super.child});

  /// How opaque the bar's and the message's background paper is, 0 to 1.
  final double opacity;

  /// Whether the HUD builds nothing (the results card is up).
  final bool hidden;

  /// The look above [context], or the default (opaque, shown) when there is none.
  static RallyHudLook? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<RallyHudLook>();

  @override
  bool updateShouldNotify(RallyHudLook oldWidget) => opacity != oldWidget.opacity || hidden != oldWidget.hidden;
}
