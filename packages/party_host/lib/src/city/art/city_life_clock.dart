/// The map clock of the City life layer (moved out of city_life_painter.dart, which still exports it).
library;

import 'package:flutter/foundation.dart' show ChangeNotifier, ValueListenable;

/// How often the map clock tells its listeners the time: about 20 Hz.
const cityLifeMinNotifyGap = Duration(milliseconds: 50);

/// The map clock: elapsed seconds, throttled so a listener hears it at most every [cityLifeMinNotifyGap].
/// The map's ticker feeds it with [tick]; the life painter and, later, the characters repaint from it.
class CityLifeClock extends ChangeNotifier implements ValueListenable<double> {
  Duration? _lastNotified;
  double _seconds = 0;

  /// The elapsed time, in seconds, at the last notification.
  @override
  double get value => _seconds;

  /// Offers the ticker's [elapsed] time. It is kept and announced only when [cityLifeMinNotifyGap] has passed
  /// since the last announcement (the first offer is always announced).
  void tick(Duration elapsed) {
    final last = _lastNotified;
    if (last != null && elapsed - last < cityLifeMinNotifyGap) return;
    _lastNotified = elapsed;
    _seconds = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    notifyListeners();
  }
}
