/// The title scene's clock (startseq): one origin for the whole app run, so the splash copy and the home copy of the
/// scene show the same phase of the clouds, the camera drift and the title's bob.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The device's time, for the title scene only. Tests override it with a fixed time.
final titleClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// When the title clock started: set once, at the first read. A scene's phase is the time since this.
final titleClockOriginProvider = Provider<DateTime>((ref) => ref.read(titleClockProvider)());
