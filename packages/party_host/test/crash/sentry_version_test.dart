import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Where the crash library puts ids of its own was read in the code of this one
/// version (Android 8.64.0, Apple 9.34.0), and the reporter relies on it: the
/// name of the Android file, and that a new app block replaces the iPhone's.
///
/// Before you change the version here, read those places again in the new one,
/// and look at a real report from a device.
void main() {
  test('the crash library is the version whose ids were looked for', () {
    final pubspec = File('pubspec.yaml').readAsLinesSync();
    expect(pubspec, contains('  sentry_flutter: 10.4.0'));
  });
}
