/// Tells the rally's board below it whether to draw the clay look (the new look's switch, `LookSettings.newLook` in the
/// host app). Absent means today's board.
library;

import 'package:flutter/widgets.dart';

class RallyClayScope extends InheritedWidget {
  const RallyClayScope({super.key, required this.clay, required super.child});

  final bool clay;

  /// Whether the board at [context] draws clay: false without a scope. Registers a dependency.
  static bool of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<RallyClayScope>()?.clay ?? false;

  @override
  bool updateShouldNotify(RallyClayScope oldWidget) => clay != oldWidget.clay;
}
