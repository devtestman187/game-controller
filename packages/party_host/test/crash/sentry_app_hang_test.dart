import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// The iOS hang-tracking pause helpers (godot-ios prepare, F1). They must
/// complete without throwing when Sentry is off, on any platform.
void main() {
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
  });

  test('the iOS loading screen names the map being readied', () {
    expect(HostText.preparingMap, 'Getting the map ready...');
  });

  test('pause and resume complete on the test platform when Sentry is off', () async {
    expect(Sentry.isEnabled, isFalse);
    await expectLater(pauseAppHangTracking(), completes);
    await expectLater(resumeAppHangTracking(), completes);
  });

  test('on iOS with Sentry off, pause and resume still complete and never throw', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(Sentry.isEnabled, isFalse);
    await expectLater(pauseAppHangTracking(), completes);
    await expectLater(resumeAppHangTracking(), completes);
  });
}
