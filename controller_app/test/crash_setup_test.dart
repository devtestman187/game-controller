import 'dart:io';

import 'package:controller/main.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The phone app's crash start (design sentry-consent.md).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FlutterExceptionHandler? flutterErrorBefore;

  setUp(() {
    flutterErrorBefore = FlutterError.onError;
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    FlutterError.onError = flutterErrorBefore;
    CrashReports.use(const NoopCrashReporter());
  });

  test('the app hands the crash reporter its files folder', () async {
    final prefs = await SharedPreferences.getInstance();
    final started = await consentAtStartup(prefs, opensNewGame: false) as SentryCrashReporter;
    // path_provider's support folder is Android's filesDir, where the library
    // keeps its installation file.
    expect(started.filesFolder, getApplicationSupportDirectory);
  });

  test('the Android library keeps no network breadcrumbs', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, matches(RegExp(r'"io\.sentry\.breadcrumbs\.network-events"\s+android:value="false"')));
  });
}
