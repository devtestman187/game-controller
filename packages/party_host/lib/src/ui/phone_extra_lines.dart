import 'package:flutter/widgets.dart';

import 'host_frame.dart';

/// The widest phone screen, in logical px, that drops the extra lines of a full night (owner, Dec 10: "Drop extra lines").
const phoneExtraLinesMaxWidthLp = 667.0;

/// How many seats make a full night.
const _fullNightSeats = 8;

/// Whether the screen at [context] hides its extra lines: a full night of eight seats on a phone 667 px wide or less. The
/// reveal's gate sentence and the final scores' "Closest to the Plaza, most Bolts" line give their room to the rows then.
///
/// The width is the device's: the frame's width times the frame's scale (a map screen is laid out in device px, where the
/// media query can report the TV's size).
bool hidesExtraLines(BuildContext context, int seatCount) {
  if (seatCount < _fullNightSeats) return false;
  final info = HostFrameInfo.maybeOf(context);
  final deviceWidth = info == null ? MediaQuery.sizeOf(context).width : info.frame.width * info.scale;
  return deviceWidth <= phoneExtraLinesMaxWidthLp;
}
