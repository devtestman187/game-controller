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

/// The preferences key for the reports stored before the new words: absent (not
/// looked yet), false (still to be thrown away), true (done with).
const _oldReportsGoneKey = 'crashOldReportsGone';

/// The library's own folders for unsent reports, in the app's cache folder:
/// Android's `getCacheDir` (AndroidOptionsInitializer); on iOS the envelopes
/// (SentryFileManagerHelper) and the native crashes (SentryCrash, install).
const _storedReportFolders = {
  TargetPlatform.android: ['sentry'],
  TargetPlatform.iOS: ['io.sentry', 'SentryCrash'],
};

/// Throws away, once, the reports an older version left unsent in [folders]:
/// they would go out as they were stored, with details the words asked about
/// now do not name. A device that has answered those words keeps its own.
Future<void> _dropOldReports(
  SharedPreferences prefs,
  Future<Directory> Function() cacheFolder,
  List<String> folders,
) async {
  final gone = prefs.getBool(_oldReportsGoneKey);
  if (gone == true) return;
  if (gone == false || prefs.getBool(crashConsentKey) == null) {
    await prefs.setBool(_oldReportsGoneKey, false);
    final cache = (await cacheFolder()).path;
    for (final folder in folders) {
      final stored = Directory('$cache/$folder');
      if (await stored.exists()) await stored.delete(recursive: true);
    }
  }
  await prefs.setBool(_oldReportsGoneKey, true);
}

/// Starts crash reporting for this app instance at startup (design
/// sentry-consent.md): makes [reporter] (or a [SentryCrashReporter] for this
/// build) the one [CrashReports] reports through, installs the error handlers,
/// and sends reports only when this instance said yes and [dsn] is not empty.
///
/// [prefs] holds the instance's answer, [release] and [environment] describe
/// the build, [filesFolder] gives the app's files folder (see
/// [SentryCrashReporter.filesFolder]), [cacheFolder] its cache folder
/// (`getTemporaryDirectory`), and the returned reporter is the one now in use.
/// With [start] false it stays off whatever the answer is: the caller decides
/// later. The old stored reports are thrown away either way.
Future<CrashReporter> startCrashReporting({
  required SharedPreferences prefs,
  required String dsn,
  required String release,
  required String environment,
  required Future<Directory> Function() filesFolder,
  required Future<Directory> Function() cacheFolder,
  CrashReporter? reporter,
  bool start = true,
}) async {
  var chosen =
      reporter ?? SentryCrashReporter(dsn: dsn, release: release, environment: environment, filesFolder: filesFolder);
  final folders = _storedReportFolders[defaultTargetPlatform];
  if (dsn.isNotEmpty && folders != null) {
    // Until the old reports are gone the library must not start, not even on a yes given in this run.
    try {
      await _dropOldReports(prefs, cacheFolder, folders);
    } on Object catch (_) {
      chosen = const NoopCrashReporter();
    }
  }
  CrashReports.use(chosen);
  installCrashHandlers();
  if (start && prefs.getBool(crashConsentKey) == true && dsn.isNotEmpty) {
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
