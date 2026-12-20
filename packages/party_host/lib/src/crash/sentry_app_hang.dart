import 'package:flutter/foundation.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Pauses Sentry's app-hang watchdog around a long main-thread step on iOS
/// (the 3D map's preparation). Does nothing off iOS, on web, or when Sentry is off.
Future<void> pauseAppHangTracking() async {
  if (!_hangTrackingApplies()) return;
  try {
    await SentryFlutter.pauseAppHangTracking();
  } on Object {
    // Swallowed on purpose: an error in this diagnostics call must never stop hosting.
  }
}

/// Resumes the watchdog paused by [pauseAppHangTracking]. Same guards and same
/// reason for swallowing errors.
Future<void> resumeAppHangTracking() async {
  if (!_hangTrackingApplies()) return;
  try {
    await SentryFlutter.resumeAppHangTracking();
  } on Object {
    // Swallowed on purpose: an error in this diagnostics call must never stop hosting.
  }
}

bool _hangTrackingApplies() => defaultTargetPlatform == TargetPlatform.iOS && !kIsWeb && Sentry.isEnabled;
