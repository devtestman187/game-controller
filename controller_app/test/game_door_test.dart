// The door to the new game: what it asks of the phone, in which order, and what it does when a step fails.
import 'dart:async';

import 'package:controller/src/new_game/game_door.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:godot_host/new_game.dart';

/// The phone's side. It writes down every call; the answers are set by the test.
class _FakeSurface implements NewGameSurface {
  final calls = <String>[];
  bool oldGame = false;

  /// The answers of the next covers and starts; after them a cover is up and the engine starts.
  final covers = <bool>[];
  final starts = <GameStart>[];
  bool startThrows = false;

  /// Null: the engine draws at once. Else it has drawn when this completes.
  Completer<bool>? drawing;

  @override
  String? get record => null;

  @override
  Future<bool> opensOldGame() async {
    calls.add('asks');
    return oldGame;
  }

  @override
  Future<bool> cover() async {
    calls.add('cover');
    return covers.isEmpty || covers.removeAt(0);
  }

  @override
  Future<GameStart> open() async {
    calls.add('open');
    if (startThrows) throw StateError('broken');
    return starts.isEmpty ? GameStart.started : starts.removeAt(0);
  }

  @override
  Future<bool> drawn() {
    calls.add('drawn');
    return drawing?.future ?? Future.value(true);
  }

  @override
  Future<void> front() async => calls.add('front');

  @override
  Future<void> back() async => calls.add('back');

  @override
  Future<void> uncover() async => calls.add('uncover');
}

void main() {
  late _FakeSurface phone;
  late bool inFront;
  DoorEnd? end;

  /// Opens the door and lets it run until it waits for something.
  Future<void> open(WidgetTester tester) async {
    final door = GameDoor(
      phone,
      pauseHangWatch: () async => phone.calls.add('pause'),
      resumeHangWatch: () async => phone.calls.add('resume'),
      inFront: () => inFront,
    );
    unawaited(door.open().then((value) => end = value));
    await tester.pump();
  }

  /// [seconds] pass, one by one.
  Future<void> wait(WidgetTester tester, int seconds) async {
    for (var i = 0; i < seconds; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
  }

  setUp(() {
    phone = _FakeSurface();
    inFront = true;
    end = null;
  });

  testWidgets('cover, hang watch off, start, front once it has drawn, cover off, hang watch on', (tester) async {
    final drawing = phone.drawing = Completer<bool>();
    await open(tester);
    expect(phone.calls, ['asks', 'cover', 'pause', 'open', 'drawn'], reason: 'nothing more before it has drawn');
    expect(end, isNull);
    drawing.complete(true);
    await tester.pump();
    expect(phone.calls.skip(5), ['front', 'uncover', 'resume']);
    expect(end, DoorEnd.newGame);
  });

  testWidgets('asked for the old game, it starts nothing and covers nothing', (tester) async {
    phone.oldGame = true;
    await open(tester);
    expect(phone.calls, ['asks']);
    expect(end, DoorEnd.oldGame);
  });

  testWidgets('the engine is not started before the cover is up', (tester) async {
    phone.covers.addAll([false, false]);
    await open(tester);
    expect(phone.calls, ['asks', 'cover']);
    await wait(tester, 1);
    expect(phone.calls.take(6), ['asks', 'cover', 'cover', 'cover', 'pause', 'open']);
    expect(end, DoorEnd.newGame);
  });

  testWidgets('"no window yet" is tried again by itself', (tester) async {
    phone.starts.addAll([GameStart.noWindow, GameStart.noWindow]);
    await open(tester);
    await wait(tester, 1);
    expect(phone.calls.where((call) => call == 'open'), hasLength(3));
    expect(phone.calls.where((call) => call == 'pause'), hasLength(1));
    expect(end, DoorEnd.newGame);
  });

  testWidgets('a start that fails is final: no second try, the cover off, the hang watch on', (tester) async {
    phone.starts.add(GameStart.failed);
    await open(tester);
    await wait(tester, 2);
    expect(phone.calls, ['asks', 'cover', 'pause', 'open', 'back', 'uncover', 'resume']);
    expect(end, DoorEnd.notStarted);
  });

  testWidgets('a start that throws ends the same way', (tester) async {
    phone.startThrows = true;
    await open(tester);
    expect(phone.calls.skip(3), ['open', 'back', 'uncover', 'resume']);
    expect(end, DoorEnd.notStarted);
  });

  testWidgets('an engine that never draws is given 30 s, then the cover comes off', (tester) async {
    final drawing = phone.drawing = Completer<bool>();
    await open(tester);
    await wait(tester, 29);
    expect(end, isNull);
    await wait(tester, 1);
    expect(phone.calls.skip(4), ['drawn', 'back', 'uncover', 'resume']);
    expect(end, DoorEnd.notStarted);
    // A picture that comes after all does not bring it over the page that says it did not start.
    drawing.complete(true);
    await tester.pump();
    expect(phone.calls, isNot(contains('front')));
  });

  testWidgets('a window that never comes is given up after the same time', (tester) async {
    phone.covers.addAll(List.filled(1000, false));
    await open(tester);
    await wait(tester, 29);
    expect(end, isNull);
    await wait(tester, 2);
    expect(end, DoorEnd.notStarted);
    expect(phone.calls, isNot(contains('open')));
  });

  testWidgets('the time away from the app does not count', (tester) async {
    phone.drawing = Completer<bool>();
    await open(tester);
    await wait(tester, 20);
    inFront = false;
    await wait(tester, 60);
    expect(end, isNull);
    inFront = true;
    await wait(tester, 9);
    expect(end, isNull, reason: '20 + 9 s');
    await wait(tester, 1);
    expect(end, DoorEnd.notStarted);
  });
}
