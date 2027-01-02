import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

import 'crash_reporter.dart';
import 'scrub.dart';

/// The user every report names: the same on every device.
const _everybody = 'player';

/// The real reporter (design sentry-consent.md): Sentry, started only when the
/// instance answered yes to crash reports and its build has a DSN.
///
/// Reports carry the release and the environment, never a person or an IP, and
/// those made in Dart pass through [scrubEvent] on the way out so no player
/// name is sent.
class SentryCrashReporter implements CrashReporter {
  /// [dsn] comes from the app's build (`--dart-define`); an empty one means
  /// the build has no Sentry project and [enable] does nothing.
  SentryCrashReporter({
    required this.dsn,
    required this.release,
    required this.environment,
    this.filesFolder,
    @visibleForTesting this._crashFilter = _installCrashFilter,
    @visibleForTesting this._armFilter = _armCrashFilter,
    @visibleForTesting this._nativeContexts = _loadNativeContexts,
    @visibleForTesting this._start = _startSentry,
    @visibleForTesting this._scope = sentryScope,
    @visibleForTesting this._close = Sentry.close,
  });

  /// Puts CrashFilter.java in front of the Android library's own reports.
  final Future<void> Function() _crashFilter;

  final Future<void> Function() _armFilter;
  final Future<Map<String, Object?>?> Function() _nativeContexts;

  /// The app's files folder (`getApplicationSupportDirectory`), which the app
  /// hands in; an Android build without it does not start.
  final Future<Directory> Function()? filesFolder;

  final Future<void> Function() _close;

  final Future<void> Function(FlutterOptionsConfiguration) _start;
  final Future<void> Function(ScopeCallback) _scope;

  /// The Sentry project's address; never a secret in the repo.
  final String dsn;

  /// The app version the report belongs to.
  final String release;

  /// `debug` or `production`, as the app's build decides.
  final String environment;

  bool _isEnabled = false;

  @override
  bool get enabled => _isEnabled;

  @override
  Future<void> enable() async {
    if (dsn.isEmpty || _isEnabled) return;
    if (defaultTargetPlatform == TargetPlatform.android) {
      await _nameTheInstallation();
      // Without the filter the library's reports would carry the time zone and
      // more, so a failure here means no start.
      await _crashFilter();
    }
    await _start((options) {
      options
        ..dsn = dsn
        ..release = release
        ..environment = environment
        // No personal data, no pictures of the screen, no tracing: a report
        // says what went wrong, not who was playing (design sentry-consent.md).
        ..sendDefaultPii = false
        ..attachScreenshot = false
        ..attachViewHierarchy = false
        ..enableUserInteractionBreadcrumbs = false
        ..tracesSampleRate = null
        ..enableAutoPerformanceTracing = false
        // A session and a client report are sent without an error, and the
        // library's own sessions name the installation.
        ..enableAutoSessionTracking = false
        ..sendClientReports = false
        ..beforeSend = _scrubBeforeSend
        ..beforeBreadcrumb = _scrubBeforeBreadcrumb;
      // The iPhone library adds the time zone and language to a hang report as it captures it, which
      // nothing on the Dart side can take out again.
      if (defaultTargetPlatform == TargetPlatform.iOS) options.enableAppHangTracking = false;
    });
    // Without a user id, the library puts its own installation id on the
    // events its native code makes, which the scrubber never sees. One id for
    // everybody gives it no reason to.
    try {
      if (defaultTargetPlatform == TargetPlatform.android) await _armFilter();
      await _scope((scope) => scope.setUser(SentryUser(id: _everybody)));
      // The iPhone library's app block carries a hash of the vendor id, native
      // crashes included. A new block with only the version replaces it.
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await _scope((scope) => scope.setContexts(SentryApp.type, SentryApp(version: release)));
        await _keepOfTheDevice();
      }
    } on Object {
      // Not left running without it, where disable() would not reach it.
      await _close();
      rethrow;
    }
    _isEnabled = true;
  }

  /// The Android library reads its installation id from this file and puts it
  /// on reports. The same word on every device names no installation.
  Future<void> _nameTheInstallation() async {
    final folder = filesFolder;
    if (folder == null) throw StateError('No files folder, so no crash reports.');
    await File('${(await folder()).path}/INSTALLATION').writeAsString(_everybody, flush: true);
  }

  /// The iPhone library's native reports carry its own device block, the language included. One set
  /// here replaces it as a whole, so it is read first and its listed details are set back. With none
  /// to set back there is no start: an empty block would lose the model, no block keeps the language.
  Future<void> _keepOfTheDevice() async {
    final answer = await _nativeContexts();
    final device = switch (answer?['contexts']) {
      {'device': final Map<Object?, Object?> block} => keptDevice(Map<String, Object?>.from(block)),
      _ => const <String, Object?>{},
    };
    if (device.isEmpty) throw StateError('No device details from the library, so no crash reports.');
    await _scope((scope) => scope.setContexts(SentryDevice.type, SentryDevice.fromJson(device)));
  }

  @override
  Future<void> disable() async {
    if (!_isEnabled) return;
    await _close();
    _isEnabled = false;
  }

  @override
  void capture(Object error, StackTrace? stack, {String? where}) {
    if (!_isEnabled) return;
    unawaited(
      Sentry.captureException(
        error,
        stackTrace: stack,
        withScope: (scope) async {
          if (where case final tag?) await scope.setTag('where', tag);
        },
      ),
    );
  }
}

Future<void> _startSentry(FlutterOptionsConfiguration configure) => SentryFlutter.init(configure);

/// Answered by each app's MainActivity.
Future<void> _installCrashFilter() => const MethodChannel('com.thumbparty/crash_filter').invokeMethod<void>('install');

/// Answered by each app's MainActivity.
Future<void> _armCrashFilter() => const MethodChannel('com.thumbparty/crash_filter').invokeMethod<void>('arm');

/// The plugin's own channel and method, as its Dart side calls them on iPhone and iPad. The library
/// keeps the call internal, so it is made here by name.
Future<Map<String, Object?>?> _loadNativeContexts() =>
    const MethodChannel('sentry_flutter').invokeMapMethod<String, Object?>('loadContexts');

/// The library only logs what [callback] throws, and does nothing at all when
/// it is not running. Both are errors here, so the reporter closes it.
@visibleForTesting
Future<void> sentryScope(ScopeCallback callback) async {
  var ran = false;
  Object? failure;
  StackTrace? at;
  await Sentry.configureScope((scope) async {
    ran = true;
    try {
      await callback(scope);
    } on Object catch (error, stack) {
      failure = error;
      at = stack;
    }
  });
  if (!ran) throw StateError('The library is not running, so no crash reports.');
  if (failure case final error?) Error.throwWithStackTrace(error, at!);
}

/// Scrubs a report just before it leaves the device. A report that cannot be
/// scrubbed is dropped rather than sent as it is.
SentryEvent? _scrubBeforeSend(SentryEvent event, Hint hint) {
  try {
    return SentryEvent.fromJson(scrubEvent(event.toJson(), CrashReports.playerNames));
  } on Object {
    return null;
  }
}

/// Scrubs one breadcrumb just before it is kept, and drops it when that fails.
Breadcrumb? _scrubBeforeBreadcrumb(Breadcrumb? breadcrumb, Hint hint) {
  if (breadcrumb == null) return null;
  try {
    final kept = scrubBreadcrumb(breadcrumb.toJson(), CrashReports.playerNames);
    return kept == null ? null : Breadcrumb.fromJson(kept);
  } on Object {
    return null;
  }
}
