import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Text checks for the Xcode wiring of the Godot Swift package. Nothing here
// compiles anything: Xcode is not available in this environment.
const _ids = <String>[
  '7A60D01A2F0000010000A001', // local package reference
  '7A60D01A2F0000020000A002', // package product dependency
  '7A60D01A2F0000030000A003', // build file in the Frameworks phase
  '7A60D01A2F0000040000A004', // Godot map file run script
];

void main() {
  final pbx = File('../../controller_app/ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();
  final delegate = File('../../controller_app/ios/Runner/AppDelegate.swift').readAsStringSync();

  test('project file references the local package and product', () {
    expect(pbx, contains('XCLocalSwiftPackageReference'));
    expect(pbx, contains('relativePath = ../../packages/godot_host/ios;'));
    expect(pbx, contains('productName = GodotHost;'));
    expect(pbx, contains('GodotHost in Frameworks'));
  });

  test('project file has the map file script', () {
    expect(pbx, contains('name = "Godot map file";'));
    expect(pbx, contains('GodotMap/Runner.pck'));
    expect(pbx, contains('exit 0'));
  });

  test('added ids are used at least twice and never defined twice', () {
    for (final id in _ids) {
      expect(RegExp(id).allMatches(pbx).length, greaterThanOrEqualTo(2), reason: id);
    }
    final defined = RegExp(
      r'^\t\t([0-9A-F]{24})\b.* = \{',
      multiLine: true,
    ).allMatches(pbx).map((m) => m.group(1)!).toList();
    expect(defined.toSet().length, defined.length);
    for (final id in _ids) {
      expect(defined, contains(id));
    }
  });

  test('AppDelegate registers the Godot channel', () {
    expect(delegate, contains('import GodotHost'));
    expect(delegate, contains('godotHostChannelName'));
    expect(delegate, contains('GodotHostController.shared.handle'));
  });
}
