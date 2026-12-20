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

  group('the native record and the engine log (batch A3, slice 2)', () {
    final swift = File('ios/Sources/GodotHost/GodotHostController.swift').readAsStringSync();
    final shim = File('ios/Sources/GodotHostShim/GodotHostShim.mm').readAsStringSync();
    final header = File('ios/Sources/GodotHostShim/include/GodotHostShim.h').readAsStringSync();
    final logFile = File('ios/Sources/GodotHost/GodotRunLog.swift');
    final launchStart = swift.indexOf('private func launch(');
    final launchEnd = swift.indexOf('private func mapFilePath');
    final launchBody = launchStart < 0 || launchEnd < launchStart ? '' : swift.substring(launchStart, launchEnd);

    test('the argument names are the Dart ones: record and test', () {
      expect(swift, contains('public static let record = "record"'));
      expect(swift, contains('public static let test = "test"'));
      expect(launchBody, contains('map?[GodotHostNames.record] as? String'));
      expect(launchBody, contains('map?[GodotHostNames.test] as? String'));
    });

    test('--log-file comes before the -- separator, the look arguments after it', () {
      final logFlag = launchBody.indexOf('"--log-file"');
      final separator = launchBody.indexOf('args.append("--")');
      final look = launchBody.indexOf('args.append(contentsOf: look');
      expect(logFlag, greaterThan(launchBody.indexOf('"--audio-driver"')));
      expect(separator, greaterThan(logFlag));
      expect(look, greaterThan(separator));
      expect(launchBody, contains('godot.log'));
    });

    test('argv is built once and reused after "no window"', () {
      expect(launchBody, contains('if keptArgv == nil {'));
      expect(RegExp(r'strdup\(').allMatches(swift).length, 1);
      expect(launchBody, contains('godot_shim_start(Int32(count), keptArgv)'));
    });

    test('the run log file opens native.log, appends and syncs', () {
      expect(logFile.existsSync(), isTrue);
      final text = logFile.readAsStringSync();
      expect(text, contains('native.log'));
      expect(text, contains('O_APPEND'));
      expect(text, contains('fsync('));
      expect(text, contains('thermalState'));
      expect(text, contains('godot_shim_footprint_mb()'));
      expect(text, contains('godot_shim_free_mb()'));
      expect(text, contains('DispatchQueue(label:'));
      expect(text, contains('queue.sync'));
    });

    test('the lines use only the record steps, in the controller and the log', () {
      const allowed = {
        'launch',
        'view',
        'firstFrame',
        'shown',
        'hidden',
        'background',
        'foreground',
        'memory',
        'heat',
        'problem',
      };
      final text = swift + logFile.readAsStringSync();
      final used = RegExp(r'\.line\("(\w+)"').allMatches(text).map((m) => m.group(1)!).toSet();
      final timer = RegExp(r'append\("(\w+)"').allMatches(text).map((m) => m.group(1)!).toSet();
      expect(used.difference(allowed), isEmpty);
      expect(timer.difference(allowed), isEmpty);
      expect(used, containsAll(<String>['launch', 'view', 'firstFrame', 'shown', 'hidden', 'problem']));
      expect(used, containsAll(<String>['background', 'foreground', 'memory', 'heat']));
    });

    test('launch is written before the engine starts and view after it returned 0', () {
      final launch = launchBody.indexOf('.line("launch"');
      final start = launchBody.indexOf('godot_shim_start(');
      final view = launchBody.indexOf('.line("view"');
      expect(launch, greaterThan(-1));
      expect(start, greaterThan(launch));
      expect(view, greaterThan(start));
      expect(launchBody, contains('"start code \\(code)"'));
    });

    test('no record argument means no log: every write goes through the optional log', () {
      expect(launchBody, contains('if runLog == nil'));
      final writes = RegExp(r'^.*\.line\(.*$', multiLine: true).allMatches(swift).map((m) => m.group(0)!);
      for (final line in writes) {
        expect(line, contains('runLog?.'), reason: line);
      }
    });

    test('the token and the argument list are never given to the log', () {
      final text = swift + logFile.readAsStringSync();
      for (final line in text.split('\n')) {
        if (line.contains('runLog') || line.contains('.line(')) {
          expect(RegExp(r'token|secret|args|argv', caseSensitive: false).hasMatch(line), isFalse, reason: line);
        }
      }
    });

    test('the exit hook exists in the shim and writes to the open descriptor only', () {
      expect(shim, contains('atexit('));
      expect(shim, contains('backtrace('));
      expect(shim, contains('backtrace_symbols_fd('));
      final start = shim.indexOf('static void GodotExitHook');
      final end = shim.indexOf('void godot_shim_set_log_fd');
      expect(start, greaterThan(-1));
      expect(end, greaterThan(start));
      final body = shim.substring(start, end);
      expect(body, contains('fsync('));
      expect(body, contains(' exit'));
      for (final banned in ['malloc', 'new ', 'NSString', '@"', 'NSLog', '[[', 'std::']) {
        expect(body, isNot(contains(banned)), reason: banned);
      }
      // registered once, from the function the Swift side calls before the engine starts
      expect(RegExp('atexit\\(').allMatches(shim).length, 1);
      expect(launchBody.indexOf('godot_shim_set_log_fd('), lessThan(launchBody.indexOf('godot_shim_start(')));
    });

    test('the shim and the header agree on the new functions', () {
      for (final name in [
        'void godot_shim_set_log_fd(int fd)',
        'int godot_shim_footprint_mb(void)',
        'int godot_shim_free_mb(void)',
        'void godot_shim_test_fault(int kind)',
      ]) {
        expect(header, contains('$name;'), reason: name);
        expect(shim, contains('$name {'), reason: name);
      }
      expect(shim, contains('phys_footprint'));
      expect(shim, contains('os_proc_available_memory()'));
      expect(shim, contains('#import <os/proc.h>'));
      expect(shim, contains('#import <mach/mach.h>'));
      expect(shim, contains('#import <execinfo.h>'));
    });

    test('the engine cannot turn the screen: its orientation helper is swapped before the start', () {
      // The engine's helper patches our root view controller with its own orientation rules. The shim swaps that
      // helper for an empty method before the engine starts, so Flutter's orientation choice is the one that applies.
      final start = shim.indexOf('int godot_shim_start(');
      final end = shim.indexOf('bool godot_shim_started(void)');
      expect(start, greaterThan(-1));
      expect(end, greaterThan(start));
      final body = shim.substring(start, end);
      expect(shim, contains('#import <objc/runtime.h>'));
      expect(shim, contains('static void GodotPropagateNothing(id self, SEL _cmd) {}'));
      expect(shim, contains('sel_registerName("propagateUIPreferencesToRootViewController")'));
      expect(shim, contains('method_setImplementation('));
      final swap = body.indexOf('GodotKeepAppPreferences();');
      expect(swap, greaterThan(-1));
      expect(swap, lessThan(body.indexOf('[[GDTViewController alloc] init]')));
      expect(swap, lessThan(body.indexOf('apple_embedded_main(argc')));
    });

    test('the run log says which way the screen is turned: the shim keeps the turn guard state', () {
      expect(header, contains('#include <stdint.h>'));
      expect(header, contains('int32_t godot_shim_turn_guard(void);'));
      expect(header, contains('int32_t godot_shim_screen_side(void);'));
      expect(shim, contains('static int sGuardState = -1;'));
      expect(shim, contains('int32_t godot_shim_turn_guard(void) {'));
      expect(shim, contains('int32_t godot_shim_screen_side(void) {'));
      // The swap records both branches: 0 when the method is not found, 1 when it was swapped.
      final guard = shim.indexOf('static void GodotKeepAppPreferences(void)');
      final start = shim.indexOf('int godot_shim_start(');
      expect(guard, greaterThan(-1));
      expect(start, greaterThan(guard));
      final body = shim.substring(guard, start);
      expect(body, contains('sGuardState = 0;'));
      expect(body, contains('sGuardState = 1;'));
    });

    test('the run log says which way the screen is turned: the controller writes the notes', () {
      expect(swift, contains('.line("launch", note: "side \\(godot_shim_screen_side())")'));
      expect(swift, contains('.line("firstFrame", note: "side \\(godot_shim_screen_side())")'));
      expect(swift, contains('.line("shown", note: "side \\(godot_shim_screen_side())")'));
      expect(swift, contains('.line("hidden", note: "side \\(godot_shim_screen_side())")'));
      expect(
        swift,
        contains('.line("view", note: "turn guard \\(godot_shim_turn_guard()) side \\(godot_shim_screen_side())")'),
      );
    });

    test('no signal handler anywhere', () {
      final all = [swift, shim, header, logFile.existsSync() ? logFile.readAsStringSync() : 'missing'];
      for (final text in all) {
        expect(text, isNot(contains('signal(')));
        expect(text, isNot(contains('sigaction')));
        expect(text, isNot(contains('NSSetUncaughtExceptionHandler')));
      }
      expect(logFile.existsSync(), isTrue);
    });

    test('the test kinds are armed for one launch, five seconds after the view is shown', () {
      for (final kind in ['crash', 'exit', 'hang', 'noready']) {
        expect(swift, contains('"$kind"'), reason: kind);
      }
      expect(swift, contains('.now() + 5'));
      expect(swift, contains('"test \\(kind)"'));
      expect(swift, contains('"test noready"'));
      expect(launchBody, contains('armTest('));
      expect(shim, contains('volatile'));
      expect(shim, contains('exit(3)'));
    });

    test('the ten second memory line stops when hidden or in the background', () {
      final show = swift.substring(swift.indexOf('private func showFull()'), swift.indexOf('private func hideSlow()'));
      final hide = swift.substring(swift.indexOf('private func hideSlow()'), swift.indexOf('private func arm()'));
      expect(show, contains('.line("shown"'));
      expect(show, contains('updateTimer()'));
      expect(hide, contains('.line("hidden"'));
      expect(hide, contains('updateTimer()'));
      expect(swift, contains('didReceiveMemoryWarningNotification'));
      expect(swift, contains('thermalStateDidChangeNotification'));
      expect(swift, contains('didEnterBackgroundNotification'));
      expect(swift, contains('willEnterForegroundNotification'));
      expect(logFile.readAsStringSync(), contains('repeating: .seconds(10)'));
    });
  });
}
