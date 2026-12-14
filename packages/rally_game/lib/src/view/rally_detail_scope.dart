/// The paint detail a screen asks of the rally's board: the host phone sets [RallyDetail.low] while it runs hot or low.
library;

import 'package:flutter/widgets.dart';

import 'rally_detail.dart';

/// How long the host device must stay calm before the board goes back to the full look.
const rallyCalmDuration = Duration(seconds: 30);

/// The battery level under which an unplugged host device is strained.
const rallyLowBattery = 0.15;

/// True when the host device is under strain: a thermal state of serious or critical, the system's low-power mode, or a
/// battery under 15% while not charging. Unknown readings (null) never strain.
bool rallyHostStrained({double? battery, bool charging = false, String? thermal, bool lowPower = false}) {
  if (thermal == 'serious' || thermal == 'critical') return true;
  if (lowPower) return true;
  return battery != null && battery < rallyLowBattery && !charging;
}

/// The detail chosen so far and when the calm began (null while strained or never strained).
final class RallyDetailPick {
  const RallyDetailPick({this.detail = RallyDetail.normal, this.calmSince});

  final RallyDetail detail;
  final Duration? calmSince;
}

/// The next pick after a reading at [now] (a clock that only moves forward). Strain goes low at once; low goes back to
/// normal only after [rallyCalmDuration] of unbroken calm, so the look never flickers.
RallyDetailPick rallyPickDetail(RallyDetailPick prev, {required bool strained, required Duration now}) {
  if (strained) return const RallyDetailPick(detail: RallyDetail.low);
  if (prev.detail == RallyDetail.normal) return const RallyDetailPick();
  final since = prev.calmSince ?? now;
  if (now - since >= rallyCalmDuration) return const RallyDetailPick();
  return RallyDetailPick(detail: RallyDetail.low, calmSince: since);
}

/// Tells the rally's board below it which detail to paint. Absent means [RallyDetail.normal].
class RallyDetailScope extends InheritedWidget {
  const RallyDetailScope({super.key, required this.detail, required super.child});

  final RallyDetail detail;

  /// The detail asked of the board at [context]: [RallyDetail.normal] without a scope.
  static RallyDetail of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RallyDetailScope>()?.detail ?? RallyDetail.normal;

  @override
  bool updateShouldNotify(RallyDetailScope oldWidget) => detail != oldWidget.detail;
}
