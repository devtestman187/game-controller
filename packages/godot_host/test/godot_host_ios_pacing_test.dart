import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Text checks for the iPhone host's frame pacing: the game asks for a rate through the process environment and the
// host sets the display link. Nothing here compiles Swift: Xcode is not available in this environment.
void main() {
  String code(String path) => File(path).readAsStringSync().replaceAll(RegExp(r'//.*'), '');
  final swift = code('ios/Sources/GodotHost/GodotHostController.swift');
  final pacer = File('../../newgame/scripts/pacer.gd').readAsStringSync();
  final flags = File('../../newgame/scripts/flags.gd').readAsStringSync();

  // The text of the function that starts with this head, up to the next function at the same depth.
  String body(String head) {
    final start = swift.indexOf(head);
    if (start < 0) return '';
    final end = swift.indexOf(RegExp(r'\n    (@objc )?(public |private )?func '), start + head.length);
    return swift.substring(start, end < 0 ? swift.length : end);
  }

  test('the host passes the flag the game reads, after the -- separator', () {
    expect(flags, contains('"--host-paces"'));
    final launch = body('private func launch(');
    expect(launch.indexOf('args.append("--host-paces")'), greaterThan(launch.indexOf('args.append("--")')));
    expect(launch.indexOf('args.append("--")'), greaterThan(0));
  });

  test('both sides use the same two environment names', () {
    for (final name in ['THUMB_GAME_RATE_WISH', 'THUMB_GAME_RATE_APPLIED']) {
      expect(pacer, contains('"$name"'), reason: name);
      expect(swift, contains('"$name"'), reason: name);
    }
  });

  test('one function calls the shim setter', () {
    expect(RegExp(r'godot_shim_set_frame_rate\(').allMatches(swift).length, 1);
    expect(body('private func setRate('), contains('godot_shim_set_frame_rate(rate)'));
  });

  test('hidden wins over the wish, and only "60" is taken as a wish', () {
    expect(body('private func setRate('), contains('let rate = hidden ? hiddenRate : wishedRate()'));
    final wished = body('private func wishedRate(');
    expect(wished, contains('getenv(wishName)'));
    expect(wished, contains('String(cString: value) == "60" ? 60 : fullRate'));
  });

  test('the applied rate is kept, written back, and only the poll skips an unchanged one', () {
    final set = body('private func setRate(');
    expect(set, contains('if onlyIfChanged && rate == appliedRate { return }'));
    expect(set, contains('appliedRate = rate'));
    expect(set, contains('setenv(appliedName'));
    expect(RegExp(r'setRate\(onlyIfChanged: true\)').allMatches(swift).length, 1);
    expect(body('private func startRatePoll('), contains('setRate(onlyIfChanged: true)'));
  });

  test('a show, a park, a hide, the first frame and a scene event set the rate again', () {
    for (final head in [
      'private func showFull(',
      'private func parkFull(',
      'private func hideSlow(',
      'private func arm(',
      'private func observeScenes(',
    ]) {
      expect(body(head), contains('setRate(onlyIfChanged: false)'), reason: head);
    }
  });

  test('the poll runs twice a second only while shown and in front', () {
    final poll = body('private func startRatePoll(');
    expect(poll, contains('Timer(timeInterval: 0.5, repeats: true)'));
    expect(poll, contains('[weak self]'));
    expect(poll, contains('forMode: .common'));
    final update = body('private func updateTimer(');
    expect(update, contains('started && !hidden && !inBackground'));
    expect(update, contains('startRatePoll()'));
    expect(update, contains('stopRatePoll()'));
    expect(body('private func stopRatePoll('), contains('invalidate()'));
  });

  test('the background is watched even when the run has no record', () {
    final watch = body('private func observeBackground(');
    expect(watch, contains('didEnterBackgroundNotification'));
    expect(watch, contains('willEnterForegroundNotification'));
    expect(watch, contains('updateTimer()'));
    expect(body('private init('), contains('observeBackground()'));
  });

  // Foundation's Timer has no withTimeInterval initializer; only Timer.scheduledTimer(withTimeInterval:) takes that
  // label. Nothing here compiles Swift, so this text check is the only guard for that line.
  test('no Swift file builds a Timer with the scheduledTimer-only label', () {
    final offenders = <String>[];
    final sources = Directory('ios/Sources').listSync(recursive: true).whereType<File>();
    for (final file in sources.where((f) => f.path.endsWith('.swift'))) {
      final text = file.readAsStringSync().replaceAll(RegExp(r'//.*'), '');
      if (RegExp(r'(?<!scheduledTimer)Timer\(withTimeInterval:').hasMatch(text)) {
        offenders.add(file.path);
      }
    }
    expect(offenders, isEmpty);
  });
}
