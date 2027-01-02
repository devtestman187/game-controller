import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'crash_reporter.dart';
import 'sentry_reporter.dart';

/// The preferences key that holds this instance's answer to the crash
/// question: true (yes), false (no), or absent (not asked yet). The consent
/// notifier is the only writer (design sentry-consent.md).
///
/// The number is the version of the question's words: words that name anything
/// new get a new key, so that an answer to the old ones is asked again.
const crashConsentKey = 'crashConsent2';

/// The tag a Flutter framework error is reported with.
const _whereFlutterError = 'flutterError';

/// The tag an uncaught platform error is reported with.
const _wherePlatformError = 'platformError';

/// Makes Flutter's two global error handlers report through [CrashReports]
/// before they do what they did before (design sentry-consent.md): everything
/// that went wrong while nobody caught it then reaches Sentry exactly when
/// reports are on, and the app's old behaviour stays.
void installCrashHandlers() {
  final previousFlutterError = FlutterError.onError;
  final previousPlatformError = PlatformDispatcher.instance.onError;

  FlutterError.onError = (details) {
    CrashReports.capture(details.exception, details.stack, where: _whereFlutterError);
    (previousFlutterError ?? FlutterError.presentError)(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    CrashReports.capture(error, stack, where: _wherePlatformError);
    return previousPlatformError?.call(error, stack) ?? false;
  };
}

/// Starts crash reporting for this app instance at startup (design
/// sentry-consent.md): makes [reporter] (or a [SentryCrashReporter] for this
/// build) the one [CrashReports] reports through, installs the error handlers,
/// and sends reports only when this instance said yes and [dsn] is not empty.
///
/// [prefs] holds the instance's answer, [release] and [environment] describe
/// the build, [filesFolder] gives the app's files folder (see
/// [SentryCrashReporter.filesFolder]), and the returned reporter is the one now
/// in use.
Future<CrashReporter> startCrashReporting({
  required SharedPreferences prefs,
  required String dsn,
  required String release,
  required String environment,
  required Future<Directory> Function() filesFolder,
  CrashReporter? reporter,
}) async {
  final chosen =
      reporter ?? SentryCrashReporter(dsn: dsn, release: release, environment: environment, filesFolder: filesFolder);
  CrashReports.use(chosen);
  installCrashHandlers();
  if (prefs.getBool(crashConsentKey) == true && dsn.isNotEmpty) {
    // A reporter that cannot start leaves reports off, never the app (review: an
    // unguarded enable could abort main before runApp).
    try {
      await chosen.enable();
    } on Object catch (_) {
      // Reports stay off; nothing to do.
    }
  }
  return chosen;
}
