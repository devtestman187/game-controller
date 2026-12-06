import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'host_frame.dart';

/// The smallest text the stop's banners and callouts show, in real dp (device logical px).
const flooredTextMinDp = 12.0;

/// A text style at the frame's size, raised so it is never under [flooredTextMinDp] real dp.
TextStyle flooredStyle(BuildContext context, TextStyle base, Color color) {
  final scale = HostFrameInfo.maybeOf(context)?.scale ?? 1.0;
  return base.copyWith(color: color, fontSize: math.max(base.fontSize ?? 0, flooredTextMinDp / scale));
}
