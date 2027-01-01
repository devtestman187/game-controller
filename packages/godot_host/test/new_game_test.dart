// The Dart side of opening the new game: each method's call on the channel and how its answers are read.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:godot_host/new_game.dart';

void main() {
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const channel = MethodChannel('thumbparty/godot_host');
  final calls = <MethodCall>[];

  /// Every call gets this answer; an exception is thrown.
  void answer(Object? value) => messenger.setMockMethodCallHandler(channel, (call) async {
    calls.add(call);
    if (value is Exception) throw value;
    return value;
  });

  setUp(calls.clear);
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('the game is opened with the record folder and nothing else', () async {
    answer('ok');
    expect(await NewGameSurface(record: 'run-folder').open(), GameStart.started);
    await NewGameSurface().open();
    expect([for (final call in calls) call.method], ['open', 'open']);
    expect(
      [for (final call in calls) call.arguments],
      [
        {'record': 'run-folder'},
        <String, Object?>{},
      ],
    );
  });

  test('a problem made on purpose goes with the start alone', () async {
    answer('ok');
    final phone = NewGameSurface(record: 'run-folder', test: 'noready');
    await phone.cover();
    await phone.open();
    expect(
      [for (final call in calls) call.arguments],
      [
        {'record': 'run-folder'},
        {'record': 'run-folder', 'test': 'noready'},
      ],
    );
  });

  test('only "no window" may be tried again', () async {
    for (final (code, want) in [
      ('no_window', GameStart.noWindow),
      ('engine_failed', GameStart.failed),
      ('no_map', GameStart.failed),
    ]) {
      answer(PlatformException(code: code));
      expect(await NewGameSurface().open(), want, reason: code);
    }
  });

  test('the cover opens the run record, and is up only when the phone says so', () async {
    answer('ok');
    expect(await NewGameSurface(record: 'run-folder').cover(), isTrue);
    expect(calls.single.method, 'faces');
    expect(calls.single.arguments, {'record': 'run-folder'});
    answer('no window');
    expect(await NewGameSurface().cover(), isFalse);
  });

  test('the old game is opened only on a yes', () async {
    for (final (said, want) in [('yes', true), ('no', false), (null, false)]) {
      answer(said);
      expect(await NewGameSurface().opensOldGame(), want, reason: '$said');
    }
    expect(calls.first.method, 'opensOld');
  });

  test('drawn is true on an ok', () async {
    answer('ok');
    expect(await NewGameSurface().drawn(), isTrue);
    answer(PlatformException(code: 'not_started'));
    expect(await NewGameSurface().drawn(), isFalse);
    expect(calls.first.method, 'drawn');
  });

  test('front, back and uncover are the calls of the old map', () async {
    answer('ok');
    final phone = NewGameSurface();
    await phone.front();
    await phone.back();
    await phone.uncover();
    expect([for (final call in calls) call.method], ['front', 'back', 'uncover']);
  });

  test('a build with no native side throws nothing and starts nothing', () async {
    final phone = NewGameSurface();
    expect(await phone.opensOldGame(), isFalse);
    expect(await phone.cover(), isFalse);
    expect(await phone.open(), GameStart.failed);
    expect(await phone.drawn(), isFalse);
    await phone.front();
    await phone.back();
    await phone.uncover();
  });
}
