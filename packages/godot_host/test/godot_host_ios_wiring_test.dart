import 'dart:convert';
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

  // The engine looks the MetalFX classes up by name, so a missing framework gives no build error, only "not
  // supported". A linker can leave out a framework that nothing refers to, so the shim has to refer to one.
  test('MetalFX is linked and the shim refers to one of its classes', () {
    String code(String path) => File(path).readAsStringSync().replaceAll(RegExp(r'//.*'), '');
    expect(code('ios/Package.swift'), contains('.linkedFramework("MetalFX")'));
    final shim = code('ios/Sources/GodotHostShim/GodotHostShim.mm');
    expect(shim, contains('#import <MetalFX/MetalFX.h>'));
    // iOS 16 has the class and the package still starts on 15; the volatile store cannot be optimized away.
    expect(shim, contains('static Class volatile sMetalFxClass'));
    expect(
      shim,
      matches(
        RegExp(r'if \(@available\(iOS 16\.0, \*\)\) \{\s*sMetalFxClass = \[MTLFXSpatialScalerDescriptor class\];\s*\}'),
      ),
    );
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
    expect(const LineSplitter().convert(text).first, 'Godot Engine 4.8-stable and the parts built into it: licenses');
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
    // the log is opened by one idempotent helper, shared by launch and cover (slice E)
    final openStart = swift.indexOf('private func openRunLog(');
    final openEnd = swift.indexOf('private func launch(');
    final openLogBody = openStart < 0 || openEnd < openStart ? '' : swift.substring(openStart, openEnd);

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
      expect(logFlag, greaterThan(launchBody.indexOf('"--rendering-driver"')));
      expect(separator, greaterThan(logFlag));
      expect(look, greaterThan(separator));
      expect(launchBody, contains('godot.log'));
    });

    test('the game makes its own sound: no silent driver, and the session is ready before the engine reads it', () {
      final shim = File('ios/Sources/GodotHostShim/GodotHostShim.mm').readAsStringSync();
      expect(swift, isNot(contains('"Dummy"')));
      expect(swift, isNot(contains('"--audio-driver"')));
      expect(shim, contains('#import <AVFAudio/AVFAudio.h>'));
      final start = shim.substring(shim.indexOf('int godot_shim_start('), shim.indexOf('bool godot_shim_started('));
      final session = start.indexOf('GodotPrepareSound();');
      final engine = start.indexOf('= apple_embedded_main(');
      expect(session, greaterThan(0));
      expect(engine, greaterThan(session));
      // after the start: the observer the engine's own launch step would add
      expect(start.indexOf('GodotWatchSoundBreaks();'), greaterThan(engine));
    });

    test('sound comes back with the app and after a call: the session is woken before the engine is told', () {
      final shim = File('ios/Sources/GodotHostShim/GodotHostShim.mm').readAsStringSync();
      final event = shim.substring(
        shim.indexOf('bool godot_shim_scene_event('),
        shim.indexOf('static void GodotExitHook'),
      );
      final woken = event.indexOf('if (kind == 0 || kind == 2) GodotWakeSound();');
      expect(woken, greaterThan(0));
      expect(event.indexOf('((void (*)(id, SEL, id))imp)'), greaterThan(woken));
      final breaks = shim.substring(
        shim.indexOf('static void GodotSoundBreak('),
        shim.indexOf('static void GodotWatchSoundBreaks('),
      );
      final ended = breaks.indexOf('AVAudioSessionInterruptionTypeEnded) GodotWakeSound();');
      expect(ended, greaterThan(0));
      expect(breaks.indexOf('@selector(onAudioInterruption:)'), greaterThan(ended));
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
        // the loading cover (slice E): an unknown step to the Dart parser, which skips the line
        'cover',
        // the parked view (iOS park): also an unknown step to the Dart parser, which skips the line
        'parked',
      };
      final text =
          swift + logFile.readAsStringSync() + File('ios/Sources/GodotHost/GodotCoverView.swift').readAsStringSync();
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
      expect(openLogBody, contains('if runLog == nil'));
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
      expect(openLogBody, contains('godot_shim_set_log_fd('));
      expect(launchBody.indexOf('openRunLog('), greaterThan(-1));
      expect(launchBody.indexOf('openRunLog('), lessThan(launchBody.indexOf('godot_shim_start(')));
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

  group('the native loading cover (slice E)', () {
    String readOrEmpty(String path) => File(path).existsSync() ? File(path).readAsStringSync() : '';
    final swift = readOrEmpty('ios/Sources/GodotHost/GodotHostController.swift');
    final cover = readOrEmpty('ios/Sources/GodotHost/GodotCoverView.swift');
    // (the methods are named showCover and hideCover: a method named like the `cover` property could confuse the compiler)
    final coverStart = swift.indexOf('private func showCover(');
    final coverEnd = swift.indexOf('private func hideCover(');
    final coverBody = coverStart < 0 || coverEnd < coverStart ? '' : swift.substring(coverStart, coverEnd);
    final uncoverStart = swift.indexOf('private func hideCover(');
    final uncoverEnd = swift.indexOf('private func openRunLog(');
    final uncoverBody = uncoverStart < 0 || uncoverEnd < uncoverStart ? '' : swift.substring(uncoverStart, uncoverEnd);

    test('the picture is a JPEG in the package resources and Package.swift copies it', () {
      final picture = File('ios/Sources/GodotHost/Resources/LoadingMap.jpg');
      expect(picture.existsSync(), isTrue);
      final bytes = picture.readAsBytesSync();
      expect(bytes.length, greaterThan(1000));
      expect(bytes.sublist(0, 3), [0xFF, 0xD8, 0xFF]);
      expect(File('ios/Package.swift').readAsStringSync(), contains('.copy("Resources/LoadingMap.jpg")'));
      expect(cover, contains('Bundle.module'));
      expect(cover, contains('"LoadingMap"'));
      expect(cover, contains('"jpg"'));
    });

    test('the controller has the call names and answers cover and uncover', () {
      expect(swift, contains('public static let cover = "cover"'));
      expect(swift, contains('public static let uncover = "uncover"'));
      expect(swift, contains('public static let words = "words"'));
      expect(swift, contains('case GodotHostNames.cover:'));
      expect(swift, contains('case GodotHostNames.uncover:'));
      expect(coverBody, contains('map?[GodotHostNames.words] as? String'));
      expect(coverBody, contains('map?[GodotHostNames.record] as? String'));
    });

    test('the park call name exists, and the park case calls parkFull', () {
      expect(swift, contains('public static let park = "park"'));
      final at = swift.indexOf('case GodotHostNames.park:');
      expect(at, greaterThan(0));
      expect(swift.substring(at, at + 120), contains('parkFull()'));
    });

    test('cover answers on the next turn of the main run loop, after it is drawn', () {
      expect(swift, contains('reply: @escaping (GodotHostResult) -> Void'));
      final flush = coverBody.indexOf('CATransaction.flush()');
      final answer = coverBody.indexOf('DispatchQueue.main.async');
      expect(coverBody.indexOf('layoutIfNeeded()'), greaterThan(-1));
      expect(cover.indexOf('layoutIfNeeded()'), greaterThan(-1));
      expect(flush, greaterThan(-1));
      expect(answer, greaterThan(flush));
      expect(coverBody.indexOf('reply('), greaterThan(answer));
      // the app glue uses the answering form for every call
      final delegate = File('../../controller_app/ios/Runner/AppDelegate.swift').readAsStringSync();
      expect(delegate, contains('method: call.method, arguments: call.arguments,'));
      expect(delegate, contains('reply:'));
    });

    test('the view goes on the window, never on the root view', () {
      expect(cover, contains('window.addSubview('));
      expect(cover, isNot(contains('rootViewController')));
      expect(cover, contains('UIWindowScene'));
      expect(cover, contains('.foregroundActive'));
      expect(cover, contains('isKeyWindow'));
      expect(cover, contains('autoresizingMask = [.flexibleWidth, .flexibleHeight]'));
      expect(cover, contains('isUserInteractionEnabled = true'));
    });

    test('a second cover while one is up changes nothing', () {
      final guard = coverBody.indexOf('if cover != nil');
      expect(guard, greaterThan(-1));
      expect(guard, lessThan(coverBody.indexOf('GodotCoverView(')));
      expect(guard, lessThan(coverBody.indexOf('.line("cover"')));
    });

    test('uncover removes at once, is safe with none up, and answers', () {
      expect(uncoverBody, contains('cover?.remove()'));
      expect(uncoverBody, contains('cover = nil'));
      expect(uncoverBody, contains('return .ok("ok")'));
      expect(uncoverBody, isNot(contains('animate')));
      expect(cover, isNot(contains('UIView.animate')));
      expect(cover, contains('removeFromSuperview()'));
    });

    test('the log lines: up with size and side, down with the time', () {
      expect(
        coverBody,
        contains('.line("cover", note: "up size \\(width)x\\(height) side \\(godot_shim_screen_side())")'),
      );
      expect(uncoverBody, contains('.line("cover", note: "down after \\(milliseconds) ms")'));
      expect(coverBody, contains('.line("cover", note: "no window")'));
    });

    test('cover opens the run log through the helper and launch does not open it a second time', () {
      expect(coverBody, contains('openRunLog('));
      final launchStart = swift.indexOf('private func launch(');
      final launchEnd = swift.indexOf('private func mapFilePath');
      final launchBody = swift.substring(launchStart, launchEnd);
      expect(launchBody, contains('openRunLog('));
      expect(launchBody, isNot(contains('GodotRunLog(')));
      final openStart = swift.indexOf('private func openRunLog(');
      final helper = swift.substring(openStart, launchStart);
      expect(helper, contains('if runLog == nil'));
      expect(helper, contains('GodotRunLog(folder:'));
      expect(helper, contains('observeLog()'));
      expect(RegExp(r'GodotRunLog\(folder:').allMatches(swift).length, 1);
    });

    test('the words: rounded bold, 28 pt phone and 40 pt iPad, two lines, shrink to 70 percent, centered', () {
      expect(cover, contains('weight: .bold'));
      expect(cover, contains('withDesign(.rounded)'));
      expect(cover, contains('.pad'));
      expect(cover, contains('40'));
      expect(cover, contains('28'));
      expect(cover, contains('numberOfLines = 2'));
      expect(cover, contains('adjustsFontSizeToFitWidth = true'));
      expect(cover, contains('minimumScaleFactor = 0.7'));
      expect(cover, contains('textAlignment = .center'));
      expect(cover, contains('textColor = .white'));
    });

    test('the picture fills and is clipped; the panel sits in the safe area with a large white spinner', () {
      expect(cover, contains('contentMode = .scaleAspectFill'));
      expect(cover, contains('clipsToBounds = true'));
      expect(cover, contains('safeAreaLayoutGuide'));
      expect(cover, contains('UIActivityIndicatorView(style: .large)'));
      expect(cover, contains('color = .white'));
      expect(cover, contains('startAnimating()'));
      expect(cover, contains('cornerRadius'));
    });

    test('the panel is one accessibility element that reads the words', () {
      expect(cover, contains('isAccessibilityElement = true'));
      expect(cover, contains('accessibilityLabel = words'));
    });

    test('no picture means the plain night color, with the same words', () {
      expect(cover, contains('if let image'));
      expect(cover, contains('backgroundColor = '));
    });

    test('no force unwrap in the new Swift', () {
      final forced = RegExp(r'[A-Za-z0-9_\)\]]!(?!=)');
      for (final text in [cover, coverBody, uncoverBody]) {
        for (final line in text.split('\n')) {
          if (line.trimLeft().startsWith('//')) continue;
          expect(forced.hasMatch(line), isFalse, reason: line);
        }
      }
      expect(cover, isNotEmpty);
      expect(coverBody, isNotEmpty);
    });
  });
}
