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

  // The cover calls: Swift now; the Dart and Kotlin sides get them in later slices (the Dart channel side, slice D).
  for (final name in ['cover', 'uncover', 'words']) {
    test('"$name" is a quoted string in the Swift file', () {
      expect(RegExp('["\']$name["\']').hasMatch(read(swiftPath)), isTrue);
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

  group('the shim sets the frame rate with the right type (review F1, F8)', () {
    final shim = read('ios/Sources/GodotHostShim/GodotHostShim.mm');
    // The engine declares `float preferredFrameRate`; a float travels in a float register on arm64, so an
    // NSInteger cast or an objc_msgSend call with an integer type reads and writes the wrong register.
    test('declares the property as float', () {
      expect(RegExp(r'@property\(nonatomic\)\s+float\s+preferredFrameRate;').hasMatch(shim), isTrue);
    });
    test('has no integer or objc_msgSend path for the rate', () {
      expect(shim, isNot(contains('objc_msgSend')));
      expect(shim, isNot(contains('NSInteger')));
      expect(RegExp(r'static\s+float\s+sOwnRate').hasMatch(shim), isTrue);
    });
    test('sets the property directly, without stopping and starting the display link', () {
      final start = shim.indexOf('void godot_shim_set_frame_rate');
      final end = shim.indexOf('bool godot_shim_scene_event');
      final body = shim.substring(start, end);
      expect(body, contains('view.preferredFrameRate ='));
      expect(body, isNot(contains('stopRendering')));
      expect(body, isNot(contains('startRendering')));
    });
  });

  test('Swift forwards one focus-in after arming when the app is active (review F3)', () {
    final swift = read(swiftPath);
    final arm = swift.indexOf('private func arm()');
    final observe = swift.indexOf('private func observeScenes()');
    final body = swift.substring(arm, observe);
    expect(body, contains('observeScenes()'));
    expect(RegExp(r'applicationState\s*==\s*\.active').hasMatch(body), isTrue);
    expect(body.indexOf('godot_shim_scene_event(0)'), greaterThan(body.indexOf('observeScenes()')));
    // a hidden Godot is put back to the slow rate after the focus-in: the rate is set again, and hidden wins there
    expect(
      body.indexOf('self.pacer.setRate(onlyIfChanged: false)'),
      greaterThan(body.indexOf('godot_shim_scene_event(0)')),
    );
    expect(
      read('ios/Sources/GodotHost/GodotRatePacer.swift'),
      contains('let rate = hidden ? hiddenRate : wishedRate()'),
    );
  });

  test('show re-attaches the view when its window changed (review F7)', () {
    final shim = read('ios/Sources/GodotHostShim/GodotHostShim.mm');
    final start = shim.indexOf('void godot_shim_show');
    final end = shim.indexOf('void godot_shim_hide');
    final body = shim.substring(start, end);
    expect(body, contains('view.superview != container'));
    expect(body, contains('GodotContainerView()'));
    expect(body, contains('addSubview:view'));
    expect(body, contains('bringSubviewToFront:view'));
  });

  test('park puts the view in the key window below the root view, and the first attach parks', () {
    final shim = read('ios/Sources/GodotHostShim/GodotHostShim.mm');
    expect(read('ios/Sources/GodotHostShim/include/GodotHostShim.h'), contains('void godot_shim_park(void);'));
    final parkView = shim.substring(
      shim.indexOf('static bool GodotParkView'),
      shim.indexOf('// The engine\'s Apple setup'),
    );
    expect(parkView, contains('insertSubview:view belowSubview:root'));
    expect(parkView, contains('view.frame = window.bounds'));
    expect(parkView, contains('view.hidden = NO'));
    final start = shim.substring(shim.indexOf('int godot_shim_start'), shim.indexOf('bool godot_shim_started'));
    expect(start, contains('GodotParkView(view)'));
    expect(start, isNot(contains('bringSubviewToFront')));
    final controller = read('ios/Sources/GodotHost/GodotHostController.swift');
    final launch = controller.substring(
      controller.indexOf('private func launch('),
      controller.indexOf('private func armTest'),
    );
    expect(launch, isNot(contains('showFull()')));
    expect('parkFull()'.allMatches(launch), hasLength(2));
    final park = controller.substring(
      controller.indexOf('private func parkFull()'),
      controller.indexOf('private func hideSlow()'),
    );
    expect(park, contains('godot_shim_park()'));
    expect(park, contains('.line("parked"'));
  });

  test('Package.swift links IOSurface (review F9)', () {
    expect(read('ios/Package.swift'), contains('.linkedFramework("IOSurface")'));
  });

  test('Package.swift names the three engine zips', () {
    final text = read('ios/Package.swift');
    expect(text, contains('Engine/libgodot.ios.release.xcframework.zip'));
    expect(text, contains('Engine/MoltenVK.xcframework.zip'));
    expect(text, contains('Engine/AccessKit.xcframework.zip'));
  });
}
