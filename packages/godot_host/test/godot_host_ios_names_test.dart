import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Text check: the channel name, call names and argument names agree in the Dart, Kotlin and Swift files.
// Paths are relative to the package root (the test's working directory).
void main() {
  const dartPath = 'lib/godot_host.dart';
  const kotlinPath = 'android/wiring/GodotHostWiring.kt';
  const swiftPath = 'ios/Sources/GodotHost/GodotHostController.swift';
  final files = {'dart': dartPath, 'kotlin': kotlinPath, 'swift': swiftPath};

  String read(String path) => File(path).readAsStringSync();

  test('the channel name is in all three files', () {
    for (final entry in files.entries) {
      expect(read(entry.value), contains('thumbparty/godot_host'), reason: entry.key);
    }
  });

  for (final name in ['launch', 'front', 'back', 'finish', 'port', 'token', 'look']) {
    test('"$name" is a quoted string in all three files', () {
      final quoted = RegExp('["\']$name["\']');
      for (final entry in files.entries) {
        expect(quoted.hasMatch(read(entry.value)), isTrue, reason: '${entry.key} lacks a quoted $name');
      }
    });
  }

  test('the Swift file has the no_window answer, and the shim has the engine-ready flag', () {
    expect(read(swiftPath), contains('no_window'));
    expect(read('ios/Sources/GodotHostShim/GodotHostShim.mm'), contains('sEngineMainOk'));
  });

  test('the Swift file does not import Flutter', () {
    expect(read(swiftPath), isNot(contains('import Flutter')));
  });

  test('the Swift file never gives the token to a logger', () {
    final loggers = RegExp(r'print|NSLog|os_log');
    for (final line in read(swiftPath).split('\n')) {
      expect(line.contains('token') && loggers.hasMatch(line), isFalse, reason: line);
    }
  });

  test('Package.swift names the three engine zips', () {
    final text = read('ios/Package.swift');
    expect(text, contains('Engine/libgodot.ios.release.xcframework.zip'));
    expect(text, contains('Engine/MoltenVK.xcframework.zip'));
    expect(text, contains('Engine/AccessKit.xcframework.zip'));
  });
}
