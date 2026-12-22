import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Text checks for the iPhone host's frame pacing: the game asks for a rate through the process environment and the
// host sets the display link. Nothing here compiles Swift: Xcode is not available in this environment.
void main() {
  String code(String path) {
    final file = File(path);
    return file.existsSync() ? file.readAsStringSync().replaceAll(RegExp(r'//.*'), '') : '';
  }

  Iterable<File> swiftSources() =>
      Directory('ios/Sources').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.swift'));

  final swift = code('ios/Sources/GodotHost/GodotHostController.swift');
  final rates = code('ios/Sources/GodotHost/GodotRatePacer.swift');
  final pacer = File('../../newgame/scripts/pacer.gd').readAsStringSync();
  final flags = File('../../newgame/scripts/flags.gd').readAsStringSync();

  // The text of the function of `source` that starts with this head, up to the next function at the same depth.
  String body(String source, String head) {
    final start = source.indexOf(head);
    if (start < 0) return '';
    final end = source.indexOf(RegExp(r'\n    (@objc )?(public |private )?func '), start + head.length);
    return source.substring(start, end < 0 ? source.length : end);
  }

  int count(String source, String text) => text.allMatches(source).length;

  test('the host passes the flag the game reads, after the -- separator', () {
    expect(flags, contains('"--host-paces"'));
    final launch = body(swift, 'private func launch(');
    expect(launch.indexOf('args.append("--host-paces")'), greaterThan(launch.indexOf('args.append("--")')));
    expect(launch.indexOf('args.append("--")'), greaterThan(0));
  });

  test('both sides use the same two environment names', () {
    for (final name in ['THUMB_GAME_RATE_WISH', 'THUMB_GAME_RATE_APPLIED']) {
      expect(pacer, contains('"$name"'), reason: name);
      expect(rates, contains('"$name"'), reason: name);
    }
  });

  test('one function calls the shim setter, and the controller reaches the rate only through the pacer', () {
    final all = swiftSources().map((f) => code(f.path)).join('\n');
    expect(RegExp(r'godot_shim_set_frame_rate\(').allMatches(all).length, 1);
    expect(body(rates, 'func setRate('), contains('godot_shim_set_frame_rate(rate)'));
    expect(swift, contains('private let pacer = GodotRatePacer()'));
    for (final other in ['godot_shim_set_frame_rate', 'getenv', 'setenv', 'appliedRate']) {
      expect(swift, isNot(contains(other)), reason: other);
    }
  });

  test('hidden wins over the wish, and only "60" is taken as a wish', () {
    expect(rates, contains('var hidden = false'));
    expect(rates, contains('private let hiddenRate: Int32 = 4'));
    expect(rates, contains('private let fullRate: Int32 = 0'));
    expect(body(rates, 'func setRate('), contains('let rate = hidden ? hiddenRate : wishedRate()'));
    final wished = body(rates, 'private func wishedRate(');
    expect(wished, contains('getenv(wishName)'));
    expect(wished, contains('String(cString: value) == "60" ? 60 : fullRate'));
  });

  test('the applied rate is kept, written back, and only the poll skips an unchanged one', () {
    final set = body(rates, 'func setRate(');
    expect(set, contains('if onlyIfChanged && rate == appliedRate { return }'));
    expect(set, contains('appliedRate = rate'));
    expect(set, contains('setenv(appliedName'));
    expect(count(rates, 'setRate(onlyIfChanged: true)'), 1);
    expect(count(swift, 'setRate(onlyIfChanged: true)'), 0);
    expect(body(rates, 'func startRatePoll('), contains('self?.setRate(onlyIfChanged: true)'));
  });

  test('a show, a park, a hide, the first frame and a scene event set the rate again', () {
    for (final head in [
      'private func showFull(',
      'private func parkFull(',
      'private func hideSlow(',
      'private func arm(',
      'private func observeScenes(',
    ]) {
      expect(body(swift, head), contains('pacer.setRate(onlyIfChanged: false)'), reason: head);
    }
    expect(count(swift, 'pacer.setRate(onlyIfChanged: false)'), 5);
  });

  test('the controller tells the pacer about hidden before it sets the rate', () {
    for (final (head, value) in [
      ('private func showFull(', 'false'),
      ('private func parkFull(', 'false'),
      ('private func hideSlow(', 'true'),
    ]) {
      final text = body(swift, head);
      final told = text.indexOf('pacer.hidden = $value');
      expect(told, greaterThanOrEqualTo(0), reason: head);
      expect(text.indexOf('pacer.setRate('), greaterThan(told), reason: head);
    }
  });

  test('the poll runs twice a second only while shown and in front', () {
    final poll = body(rates, 'func startRatePoll(');
    expect(poll, contains('if rateTimer != nil { return }'));
    expect(poll, contains('Timer(timeInterval: 0.5, repeats: true)'));
    expect(poll, contains('[weak self]'));
    expect(poll, contains('forMode: .common'));
    expect(poll, contains('rateTimer = timer'));
    final update = body(swift, 'private func updateTimer(');
    expect(update, contains('started && !pacer.hidden && !inBackground'));
    expect(update, contains('pacer.startRatePoll()'));
    expect(update, contains('pacer.stopRatePoll()'));
    expect(count(swift, 'startRatePoll('), 1);
    final stop = body(rates, 'func stopRatePoll(');
    expect(stop, contains('rateTimer?.invalidate()'));
    expect(stop, contains('rateTimer = nil'));
  });

  test('the background is watched even when the run has no record', () {
    final watch = body(swift, 'private func observeBackground(');
    expect(watch, contains('didEnterBackgroundNotification'));
    expect(watch, contains('willEnterForegroundNotification'));
    expect(watch, contains('updateTimer()'));
    expect(body(swift, 'private init('), contains('observeBackground()'));
  });

  // Foundation's Timer has no withTimeInterval initializer; only Timer.scheduledTimer(withTimeInterval:) takes that
  // label. Nothing here compiles Swift, so this text check is the only guard for that line.
  final wrongTimer = RegExp(r'(?<!scheduled)Timer\(withTimeInterval:');

  test('the Timer pattern reports the initializer and accepts scheduledTimer', () {
    expect(wrongTimer.hasMatch('let t = Timer(withTimeInterval: 0.5, repeats: true)'), isTrue);
    expect(wrongTimer.hasMatch('let t = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true)'), isFalse);
  });

  test('no Swift file builds a Timer with the scheduledTimer-only label', () {
    final offenders = <String>[];
    for (final file in swiftSources()) {
      if (wrongTimer.hasMatch(code(file.path))) {
        offenders.add(file.path);
      }
    }
    expect(offenders, isEmpty);
  });
}
