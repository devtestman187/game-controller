import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Text checks for the Xcode wiring of the Godot Swift package. Nothing here
// compiles anything: Xcode is not available in this environment.
const _ids = <String>[
  '7A60D01A2F0000010000A001', // local package reference
  '7A60D01A2F0000020000A002', // package product dependency
  '7A60D01A2F0000030000A003', // build file in the Frameworks phase
  '7A60D01A2F0000040000A004', // Godot map file run script
  '7A60D01A2F0000050000A005', // Runner/PrivacyInfo.xcprivacy file reference
  '7A60D01A2F0000060000A006', // its build file in the Resources phase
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

  test('the Runner has a privacy manifest wired into the project (review F5)', () {
    final manifest = File('../../controller_app/ios/Runner/PrivacyInfo.xcprivacy').readAsStringSync();
    for (final code in ['C617.1', 'E174.1', '35F9.1']) {
      expect(manifest, contains('<string>$code</string>'), reason: code);
    }
    expect(manifest, contains('NSPrivacyAccessedAPICategoryFileTimestamp'));
    expect(manifest, contains('NSPrivacyAccessedAPICategoryDiskSpace'));
    expect(manifest, contains('NSPrivacyAccessedAPICategorySystemBootTime'));
    const fileRef = '7A60D01A2F0000050000A005';
    const buildFile = '7A60D01A2F0000060000A006';
    // file reference: path in the Runner group, which has path = Runner
    expect(
      pbx,
      contains(
        '$fileRef /* PrivacyInfo.xcprivacy */ = {isa = PBXFileReference; lastKnownFileType = text.xml; '
        'path = PrivacyInfo.xcprivacy; sourceTree = "<group>"; };',
      ),
    );
    // build file points at the file reference
    expect(
      pbx,
      contains(
        '$buildFile /* PrivacyInfo.xcprivacy in Resources */ = {isa = PBXBuildFile; fileRef = $fileRef '
        '/* PrivacyInfo.xcprivacy */; };',
      ),
    );
    // listed in the Runner group (the group that holds Info.plist) and in the app's Resources phase
    final group = RegExp(r'/\* Runner \*/ = \{\s*isa = PBXGroup;\s*children = \(([^)]*)\)').firstMatch(pbx)!;
    expect(group.group(1), contains(fileRef));
    expect(group.group(1), contains('Info.plist'));
    final phase = RegExp(r'97C146EC1CF9000F007C117D /\* Resources \*/ = \{\s*isa = PBXResourcesBuildPhase;[^)]*\)')
        .firstMatch(pbx)!;
    expect(phase.group(0), contains('$buildFile /* PrivacyInfo.xcprivacy in Resources */'));
    // the package keeps its own copy
    expect(File('ios/Sources/GodotHost/Resources/PrivacyInfo.xcprivacy').existsSync(), isTrue);
  });

  test('AppDelegate registers the Godot channel', () {
    expect(delegate, contains('import GodotHost'));
    expect(delegate, contains('godotHostChannelName'));
    expect(delegate, contains('GodotHostController.shared.handle'));
  });

  test('the package ships the engine license texts (copied into the app)', () {
    final licenses = File('ios/Sources/GodotHost/Resources/GodotLicenses.txt');
    expect(licenses.existsSync(), isTrue);
    final text = licenses.readAsStringSync();
    expect(text.split('\n').first, 'Godot Engine 4.8-stable and the parts built into it: licenses');
    expect(text, contains('Godot Engine'));
    expect(text, contains('Permission is hereby granted'));
    // MoltenVK is not in the engine's own list, so its notice is a section of its own.
    expect(text, contains('AccessKit'));
    expect(text, contains('The Brenwill Workshop Ltd.'));
    final manifest = File('ios/Package.swift').readAsStringSync();
    expect(manifest, contains('.copy("Resources/GodotLicenses.txt")'));
  });
}
