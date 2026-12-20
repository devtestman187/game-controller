import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/godot/feed_codec.dart';
import 'package:party_host/src/godot/godot_map_home.dart';

final class _FakeTimer implements Timer {
  _FakeTimer(this.onFire);
  final void Function() onFire;
  bool cancelled = false;

  @override
  void cancel() => cancelled = true;
  @override
  bool get isActive => !cancelled;
  @override
  int get tick => 0;
}

/// A periodic tick the test fires by hand.
final class _FakeTick implements Timer {
  _FakeTick(this.onTick);
  final void Function() onTick;
  bool cancelled = false;

  void fire() {
    if (!cancelled) onTick();
  }

  @override
  void cancel() => cancelled = true;
  @override
  bool get isActive => !cancelled;
  @override
  int get tick => 0;
}

/// A surface for iOS: the normal calls plus the prepare calls, all recorded in [calls].
final class _PrepSurface implements GodotSurface, GodotPrepareSurface {
  final List<String> calls = [];
  final List<String> coverWords = [];
  final Completer<void> started = Completer<void>();
  int? startPort;
  String? startToken;
  int? launchPort;
  String? launchToken;
  bool startResult = true;
  bool startThrows = false;
  bool coverThrows = false;
  bool backThrows = false;
  bool uncoverThrows = false;

  int count(String call) => calls.where((c) => c == call).length;

  @override
  Future<void> cover(String words) async {
    calls.add('cover');
    coverWords.add(words);
    if (coverThrows) throw StateError('no window');
  }

  @override
  Future<bool> start(int port, String token) async {
    calls.add('start');
    startPort = port;
    startToken = token;
    if (!started.isCompleted) started.complete();
    if (startThrows) throw StateError('engine failed');
    return startResult;
  }

  @override
  Future<void> uncover() async {
    calls.add('uncover');
    if (uncoverThrows) throw StateError('cover stuck');
  }

  @override
  Future<void> launch(int port, String token) async {
    calls.add('launch');
    launchPort = port;
    launchToken = token;
  }

  @override
  Future<void> front() async => calls.add('front');
  @override
  Future<void> back() async {
    calls.add('back');
    if (backThrows) throw StateError('no back');
  }

  @override
  Future<void> finish() async => calls.add('finish');
}

/// A plain surface (Android's kind): it has no prepare calls.
final class _PlainSurface implements GodotSurface {
  @override
  Future<void> launch(int port, String token) async {}
  @override
  Future<void> front() async {}
  @override
  Future<void> back() async {}
  @override
  Future<void> finish() async {}
}

/// A fake Godot that connects to the real feed and waits for frames by event, never by sleeping.
final class _Client {
  final List<String> types = [];
  final Map<String, List<Completer<void>>> _waiting = {};
  final List<Map<String, Object?>> frames = [];
  late WebSocket socket;

  Future<void> connect(int port, String token) async {
    socket = await WebSocket.connect('ws://127.0.0.1:$port/feed');
    socket.listen((Object? data) {
      final m = jsonDecode(data! as String) as Map<String, Object?>;
      final type = m['t']! as String;
      frames.add(m);
      types.add(type);
      for (final c in _waiting.remove(type) ?? <Completer<void>>[]) {
        c.complete();
      }
    }, onError: (Object _) {});
    socket.add(jsonEncode(GodotHello(token: token).toJson()));
  }

  Future<void> got(String type) {
    if (types.contains(type)) return Future<void>.value();
    final c = Completer<void>();
    (_waiting[type] ??= []).add(c);
    return c.future;
  }

  void say(GodotMessage m) => socket.add(jsonEncode(m.toJson()));
}

const _init = FeedInit(
  look: 'night',
  lightsPer: 2,
  headlights: false,
  players: [FeedPlayer(id: 'p0', name: 'Ada', color: 0xFFE53935, seat: 0)],
);

const _city = <String, Object?>{'tiles': 3};
const _words = 'Getting the map ready...';

void main() {
  late _PrepSurface surface;
  late List<String> steps;
  late List<_FakeTick> ticks;
  late AppLifecycleState? lifecycle;
  late GodotMapHome home;

  GodotMapHome build({GodotSurface? with_, bool keeps = true}) {
    final h = GodotMapHome(
      surface: with_ ?? surface,
      keepsRunning: keeps,
      timer: (after, onFire) => _FakeTimer(onFire),
      tick: (every, onTick) {
        expect(every, const Duration(seconds: 1));
        final t = _FakeTick(onTick);
        ticks.add(t);
        return t;
      },
      lifecycle: () => lifecycle,
      onStep: (step, note) => steps.add(note.isEmpty ? step.name : '${step.name} $note'),
    );
    addTearDown(h.endNight);
    return h;
  }

  setUp(() {
    surface = _PrepSurface();
    steps = [];
    ticks = [];
    lifecycle = AppLifecycleState.resumed;
    home = build();
  });

  void fireLive(int times) {
    for (var i = 0; i < times; i++) {
      for (final t in ticks.reversed) {
        if (t.isActive) {
          t.fire();
          break;
        }
      }
    }
  }

  /// Runs a prepare up to the point where Godot is connected, and returns the fake Godot.
  Future<(Future<void>, _Client)> connected() async {
    final run = home.prepare(words: _words);
    await surface.started.future;
    final client = _Client();
    await client.connect(surface.startPort!, surface.startToken!);
    return (run, client);
  }

  Future<void> succeeded() async {
    final (run, client) = await connected();
    client.say(const GodotReady());
    await client.got('show');
    client.say(const GodotShown(seq: 1, ms: 5));
    await run;
  }

  test('success: the calls and frames come in the slice order, and Godot is never in front', () async {
    var inFront = false;
    home.addListener(() => inFront = inFront || home.godotInFront);
    expect(home.needsPrepare, isTrue);
    final (run, client) = await connected();
    client.say(const GodotReady());
    await client.got('show');
    expect(home.godotInFront, isFalse);
    client.say(const GodotShown(seq: 1, ms: 5));
    await run;
    await client.got('bye');
    expect(surface.calls, ['cover', 'start', 'back', 'uncover']);
    expect(surface.coverWords, [_words]);
    expect(client.types, ['init', 'home', 'show', 'bye']);
    expect(client.frames[2]['seq'], 1);
    expect(steps, ['prepare cover', 'prepare launch', 'connected', 'ready', 'shown', 'prepared']);
    expect(inFront, isFalse);
    expect(home.godotInFront, isFalse);
    expect(home.needsPrepare, isFalse);
  });

  test('success, then the first night joins the same run: same port and token, no second start', () async {
    await succeeded();
    final firstPort = surface.startPort;
    final firstToken = surface.startToken;
    await home.enterHome(init: _init, city: _city, title: 'Pick a road');
    expect(surface.launchPort, firstPort);
    expect(surface.launchToken, firstToken);
    expect(surface.count('start'), 1);
    expect(surface.count('cover'), 1);
    final night = _Client();
    await night.connect(surface.launchPort!, surface.launchToken!);
    night.say(const GodotReady());
    await night.got('show');
    expect(night.types, ['init', 'home', 'show']);
    expect(home.godotInFront, isTrue);
  });

  test('a second prepare does nothing', () async {
    await succeeded();
    final before = List<String>.of(surface.calls);
    await home.prepare(words: _words);
    expect(surface.calls, before);
    expect(home.needsPrepare, isFalse);
  });

  test('start says false: it fails at once, the cover comes down once, the first night still tries 3D', () async {
    surface.startResult = false;
    await home.prepare(words: _words);
    expect(surface.calls, ['cover', 'start', 'back', 'uncover']);
    expect(steps, ['prepare cover', 'prepare launch', 'problem start failed', 'finish']);
    expect(home.godotInFront, isFalse);
    expect(home.needsPrepare, isFalse);
    // Not stalled: the first night still tries 3D.
    await home.enterHome(init: _init, city: _city, title: 'Pick a road');
    expect(surface.count('launch'), 1);
  });

  test('start throws: the same as false', () async {
    surface.startThrows = true;
    await home.prepare(words: _words);
    expect(surface.calls, ['cover', 'start', 'back', 'uncover']);
    expect(steps, ['prepare cover', 'prepare launch', 'problem start failed', 'finish']);
  });

  test('Godot closes before shown: it fails, the cover comes down once', () async {
    final (run, client) = await connected();
    client.say(const GodotReady());
    await client.got('show');
    await client.socket.close();
    await run;
    expect(surface.calls, ['cover', 'start', 'back', 'uncover']);
    expect(steps.last, 'finish');
    expect(steps[steps.length - 2], 'problem closed before shown');
    expect(home.godotInFront, isFalse);
  });

  test('the limit is 20 resumed ticks: paused ticks do not count, over it sets stalled', () async {
    final run = home.prepare(words: _words);
    var done = false;
    unawaited(run.then((_) => done = true));
    await surface.started.future;
    fireLive(10);
    lifecycle = AppLifecycleState.paused;
    fireLive(15);
    lifecycle = AppLifecycleState.resumed;
    fireLive(19);
    await Future<void>.delayed(Duration.zero);
    expect(done, isFalse, reason: '19 resumed ticks after a pause are under the limit');
    fireLive(1);
    await run;
    expect(surface.calls, ['cover', 'start', 'back', 'uncover']);
    expect(steps.last, 'finish');
    expect(steps[steps.length - 2], 'problem not shown in time');
    expect(home.needsPrepare, isFalse);
    // Stalled: the next map home stays 2D and never launches.
    await home.enterHome(init: _init, city: _city, title: 'Pick a road');
    expect(surface.count('launch'), 0);
    expect(home.godotInFront, isFalse);
  });

  test('the cover throws: no start, the cover is still taken down once', () async {
    surface.coverThrows = true;
    await home.prepare(words: _words);
    expect(surface.calls, ['cover', 'back', 'uncover']);
    expect(steps, ['prepare cover', 'problem cover failed', 'finish']);
  });

  test('back and uncover that throw do not stop the rest, and the feed is closed', () async {
    surface.backThrows = true;
    surface.uncoverThrows = true;
    final (run, client) = await connected();
    client.say(const GodotReady());
    await client.got('show');
    client.say(const GodotShown(seq: 1, ms: 5));
    await run;
    expect(surface.calls, ['cover', 'start', 'back', 'uncover']);
    // The feed is gone: a later night binds the same port again.
    await home.enterHome(init: _init, city: _city, title: 'Pick a road');
    expect(surface.launchPort, surface.startPort);
  });

  test('a map home that starts while preparing waits for it and opens no second feed', () async {
    final (run, client) = await connected();
    final entered = home.enterHome(init: _init, city: _city, title: 'Pick a road');
    await Future<void>.delayed(Duration.zero);
    expect(surface.count('launch'), 0);
    client.say(const GodotReady());
    await client.got('show');
    client.say(const GodotShown(seq: 1, ms: 5));
    await run;
    await entered;
    expect(surface.count('launch'), 1);
    expect(surface.launchPort, surface.startPort);
    expect(surface.count('start'), 1);
  });

  test('the night ending while preparing still takes the cover down once', () async {
    final run = home.prepare(words: _words);
    await surface.started.future;
    await home.endNight();
    fireLive(20);
    await run;
    expect(surface.count('uncover'), 1);
    expect(surface.count('back'), 1);
  });

  test('dispose while preparing ends it and takes the cover down once', () async {
    final other = build();
    final run = other.prepare(words: _words);
    await surface.started.future;
    other.dispose();
    await run;
    expect(surface.count('uncover'), 1);
  });

  group('needsPrepare', () {
    test('false on Android (not keepsRunning)', () {
      expect(build(keeps: false).needsPrepare, isFalse);
    });

    test('false for a surface without the prepare calls', () {
      expect(build(with_: _PlainSurface()).needsPrepare, isFalse);
    });

    test('false after a block (the ready limit gave up)', () async {
      await home.enterHome(init: _init, city: _city, title: 'Pick a road');
      fireLive(10);
      expect(home.isFallback, isTrue);
      expect(home.needsPrepare, isFalse);
    });

    test('false once a night has started the run', () async {
      await home.enterHome(init: _init, city: _city, title: 'Pick a road');
      expect(home.needsPrepare, isFalse);
    });

    test('a prepare that does nothing leaves no steps', () async {
      final android = build(keeps: false);
      await android.prepare(words: _words);
      expect(surface.calls, isEmpty);
      expect(steps, isEmpty);
    });
  });
}
