import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/godot/feed_codec.dart';
import 'package:party_host/src/godot/godot_map_home.dart';
import 'package:party_host/src/night/map_home_sounds.dart';

final class _FakeTimer implements Timer {
  _FakeTimer(this.onFire);
  final void Function() onFire;
  bool cancelled = false;
  bool fired = false;

  void fire() {
    if (cancelled || fired) return;
    fired = true;
    onFire();
  }

  @override
  void cancel() => cancelled = true;
  @override
  bool get isActive => !cancelled && !fired;
  @override
  int get tick => fired ? 1 : 0;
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

final class _FakeSurface implements GodotSurface {
  _FakeSurface(this.log);
  final List<String> log;
  int? port;
  String? token;
  int launches = 0;

  /// When set, `launch` returns only once this completes (an engine that is slow to answer the app).
  Completer<void>? launchGate;

  @override
  Future<void> launch(int port, String token) async {
    this.port = port;
    this.token = token;
    launches++;
    log.add('launch');
    await launchGate?.future;
  }

  /// When set, `front` returns only once this completes (an engine that is slow to bring Godot forward).
  Completer<void>? frontGate;

  @override
  Future<void> front() async {
    log.add('front');
    await frontGate?.future;
  }

  /// When set, `park` returns only once this completes (an engine that is slow to park Godot behind the app).
  Completer<void>? parkGate;

  @override
  Future<void> park() async {
    log.add('park');
    await parkGate?.future;
  }

  @override
  Future<void> back() async => log.add('back');
  @override
  Future<void> finish() async => log.add('finish');
}

/// A fake Godot: connects to the real FeedServer, records the frames the host sends (as their type, in the shared log).
final class _Client {
  _Client(this.log);
  final List<String> log;
  final List<Map<String, Object?>> frames = [];
  late WebSocket socket;

  Future<void> connect(_FakeSurface surface) async {
    socket = await WebSocket.connect('ws://127.0.0.1:${surface.port}/feed');
    socket.listen((Object? data) {
      final m = jsonDecode(data! as String) as Map<String, Object?>;
      frames.add(m);
      log.add(m['t']! as String);
    }, onError: (Object _) {});
    socket.add(jsonEncode(GodotHello(token: surface.token!).toJson()));
  }

  void say(GodotMessage m) => socket.add(jsonEncode(m.toJson()));

  List<Map<String, Object?>> ofType(String t) => [
    for (final f in frames)
      if (f['t'] == t) f,
  ];
}

Future<void> _until(bool Function() test) async {
  for (var i = 0; i < 400 && !test(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  expect(test(), isTrue, reason: 'timed out waiting');
}

const _init = FeedInit(
  look: 'night',
  lightsPer: 2,
  headlights: false,
  players: [FeedPlayer(id: 'p0', name: 'Ada', color: 0xFFE53935, seat: 0)],
);

const _city = <String, Object?>{'tiles': 3};

void main() {
  late List<String> log;
  late _FakeSurface surface;
  late _FakeTimer? timer;
  late GodotMapHome home;

  setUp(() {
    log = [];
    surface = _FakeSurface(log);
    timer = null;
    home = GodotMapHome(
      surface: surface,
      timer: (after, onFire) {
        expect(after, const Duration(seconds: 10));
        return timer = _FakeTimer(onFire);
      },
    );
    addTearDown(() => home.endNight());
  });

  Future<_Client> readyClient() async {
    await home.enterHome(init: _init, city: _city, title: 'Pick a road');
    final client = _Client([]);
    await client.connect(surface);
    client.say(const GodotReady());
    await _until(() => client.ofType('show').isNotEmpty);
    return client;
  }

  test('ready, shown and stats from Godot reach a listener, in order, with their numbers', () async {
    final seen = <GodotMessage>[];
    final sub = home.reports.listen(seen.add);
    addTearDown(sub.cancel);
    await home.enterHome(init: _init, city: _city, title: 'Pick a road');
    final client = _Client([]);
    await client.connect(surface);
    client.say(const GodotReady());
    await _until(() => client.ofType('show').isNotEmpty);
    client.say(const GodotShown(seq: 1, ms: 120));
    client.say(const GodotStats(fps: 58, p95Ms: 21.5, draws: 412));
    await _until(() => seen.length == 3);
    expect([for (final m in seen) m.type], ['ready', 'shown', 'stats']);
    final shown = seen[1] as GodotShown;
    expect((shown.seq, shown.ms), (1, 120));
    final stats = seen[2] as GodotStats;
    expect((stats.fps, stats.p95Ms, stats.draws), (58, 21.5, 412));
    // Reading the reports changes nothing: the night still shows the one home and no fallback.
    expect(home.isFallback, isFalse);
    expect(home.godotInFront, isTrue);
  });

  test('init, home, show arrive in order and front() follows; hide calls back()', () async {
    final client = await readyClient();
    expect(surface.launches, 1);
    expect([for (final f in client.frames) f['t']], ['init', 'home', 'show']);
    expect(log, ['launch', 'front']);
    expect(client.ofType('init').single['look'], 'night');
    expect(client.ofType('init').single['lightsPer'], 2);
    expect(client.ofType('init').single['headlights'], false);
    expect((client.ofType('init').single['players']! as List).length, 1);
    expect(client.ofType('home').single['title'], 'Pick a road');
    expect(client.ofType('show').single['seq'], client.ofType('home').single['seq']);
    expect(home.godotInFront, isTrue);
    expect(home.isFallback, isFalse);

    home.leaveHome();
    await _until(() => client.ofType('hide').isNotEmpty);
    await _until(() => log.contains('back'));
    expect(client.frames.last['t'], 'hide');
    expect(log, ['launch', 'front', 'back']);
    expect(home.godotInFront, isFalse);
  });

  test('a later visit reuses the running Godot: no second launch, no second init', () async {
    final client = await readyClient();
    home.leaveHome();
    await _until(() => client.ofType('hide').isNotEmpty);
    await home.enterHome(init: _init, city: _city, title: 'Again');
    await _until(() => client.ofType('show').length == 2);
    expect(surface.launches, 1);
    expect(client.ofType('init').length, 1);
    expect(client.ofType('home').last['title'], 'Again');
    expect(client.ofType('show').last['seq'], client.ofType('home').last['seq']);
    expect(log.last, 'front');
  });

  test('Godot counts as in front from the launch; ready then shows it as before', () async {
    await home.enterHome(init: _init, city: _city, title: 'Pick a road');
    expect(home.godotInFront, isTrue, reason: 'the launch brings the Godot activity to the front');
    final client = _Client([]);
    await client.connect(surface);
    client.say(const GodotReady());
    await _until(() => client.ofType('show').isNotEmpty);
    expect(home.godotInFront, isTrue);
    expect(log, ['launch', 'front']);
  });

  test('leaving the home before ready brings Flutter back; a late ready sends no show; a new visit shows', () async {
    await home.enterHome(init: _init, city: _city, title: 'Pick a road');
    home.leaveHome();
    await _until(() => log.contains('back'));
    expect(log, ['launch', 'back']);
    expect(home.godotInFront, isFalse);

    final client = _Client([]);
    await client.connect(surface);
    client.say(const GodotReady());
    await _until(() => client.ofType('home').isNotEmpty);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect([for (final f in client.frames) f['t']], ['init', 'home']);
    expect(log, ['launch', 'back'], reason: 'no front() and no second back()');
    expect(home.godotInFront, isFalse);
    expect(home.isFallback, isFalse);

    await home.enterHome(init: _init, city: _city, title: 'Again');
    await _until(() => client.ofType('show').isNotEmpty);
    await _until(() => log.length == 3);
    expect(log, ['launch', 'back', 'front']);
    expect(client.ofType('home').last['title'], 'Again');
    expect(home.godotInFront, isTrue);
  });

  test('vote counts and the wait bar stream live', () async {
    final client = await readyClient();
    home.update(
      city: _city,
      vote: const FeedVote(options: ['A', 'B'], counts: [1, 0], leftMs: 9000),
      wait: const FeedWait(totalMs: 30000, leftMs: 12000),
      title: 'Pick a road',
    );
    home.update(
      city: _city,
      vote: const FeedVote(options: ['A', 'B'], counts: [1, 2], leftMs: 8000),
      wait: const FeedWait(totalMs: 30000, leftMs: 11000),
      title: 'Pick a road',
    );
    await _until(() => client.ofType('home').length == 3);
    final last = client.ofType('home').last;
    expect((last['vote']! as Map)['counts'], [1, 2]);
    expect((last['vote']! as Map)['leftMs'], 8000);
    expect((last['wait']! as Map)['leftMs'], 11000);
    final seqs = [for (final h in client.ofType('home')) h['seq']! as int];
    expect(seqs, [seqs[0], seqs[0] + 1, seqs[0] + 2]);
  });

  test('a killed client falls back to 2D at once, and nothing stalls', () async {
    final client = await readyClient();
    await client.socket.close();
    await _until(() => home.isFallback);
    expect(home.godotInFront, isFalse);
    expect(log.last, anyOf('back', 'finish'));
    expect(log, contains('back'));
    final before = log.length;
    home.update(city: _city, title: 'x');
    home.leaveHome();
    await home.enterHome(init: _init, city: _city, title: 'y');
    expect(log.length, before, reason: 'no more calls to Godot for the rest of the night');
    expect(surface.launches, 1);
  });

  test('Godot dies while in front (the socket closes): not in front, fallback, and the listeners are told', () async {
    final client = await readyClient();
    expect(home.godotInFront, isTrue);
    expect(home.isFallback, isFalse);
    var told = 0;
    home.addListener(() => told++);
    await client.socket.close();
    await _until(() => home.isFallback);
    expect(home.godotInFront, isFalse, reason: 'nothing is in front once the feed is gone');
    expect(told, greaterThan(0));
    expect(log, containsAllInOrder(['front', 'back', 'finish']));
  });

  test('no ready in 10 s falls back; a late ready is ignored', () async {
    await home.enterHome(init: _init, city: _city, title: 'Pick a road');
    final client = _Client([]);
    await client.connect(surface);
    expect(home.isFallback, isFalse);
    timer!.fire();
    expect(home.isFallback, isTrue);
    expect(home.godotInFront, isFalse);
    expect(log, isNot(contains('front')));
    client.say(const GodotReady());
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(client.ofType('show'), isEmpty);
    expect(home.godotInFront, isFalse);
    expect(home.isFallback, isTrue);
  });

  test('ready in time cancels the timeout', () async {
    await readyClient();
    expect(timer!.cancelled, isTrue);
    timer!.fire();
    expect(home.isFallback, isFalse);
  });

  test('an extra hello from the client is ignored', () async {
    final client = await readyClient();
    client.say(GodotHello(token: surface.token!));
    client.say(const GodotHello(token: 'other'));
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(home.isFallback, isFalse);
    expect(home.godotInFront, isTrue);
    expect(client.ofType('init').length, 1);
  });

  test('switching back during an open vote leaves the vote running', () async {
    final client = await readyClient();
    home.update(
      city: _city,
      vote: const FeedVote(options: ['A', 'B'], counts: [0, 0], leftMs: 9000),
      title: 'Pick a road',
    );
    home.leaveHome();
    await _until(() => log.contains('back'));
    // The vote goes on in Dart: counts keep coming and the next show carries the latest.
    home.update(
      city: _city,
      vote: const FeedVote(options: ['A', 'B'], counts: [2, 1], leftMs: 4000),
      title: 'Pick a road',
    );
    await home.enterHome(init: _init, city: _city, title: 'Pick a road');
    await _until(() => client.ofType('show').length == 2);
    final homes = client.ofType('home');
    expect((homes[homes.length - 2]['vote']! as Map)['counts'], [2, 1]);
    expect(home.isFallback, isFalse);
    expect(client.ofType('hide').length, 1);
  });

  test('bye at night end, and the next night starts clean', () async {
    final client = await readyClient();
    await home.endNight();
    await _until(() => client.ofType('bye').isNotEmpty);
    expect(home.godotInFront, isFalse);
    await home.endNight(); // twice is harmless
    await home.enterHome(init: _init, city: _city, title: 'Next night');
    expect(surface.launches, 2);
    // The new night's Godot gets its own init before its first home, even though the last night sent the same one.
    final second = _Client([]);
    await second.connect(surface);
    second.say(const GodotReady());
    await _until(() => second.ofType('show').isNotEmpty);
    expect(second.frames.first['t'], 'init');
    expect(second.ofType('init'), hasLength(1));
    expect(second.ofType('init').single['look'], 'night');
    expect((second.ofType('init').single['players']! as List).length, 1);
  });

  test('the sounds listener is held while Godot is in front, and released on hide and on fallback', () async {
    var built = 0;
    var disposed = 0;
    final container = ProviderContainer(
      overrides: [
        mapHomeSoundsProvider.overrideWith((ref) {
          built++;
          ref.onDispose(() => disposed++);
        }),
      ],
    );
    addTearDown(container.dispose);
    final h = GodotMapHome(surface: surface, timer: (a, f) => _FakeTimer(f), container: container);
    addTearDown(h.endNight);
    await h.enterHome(init: _init, city: _city, title: 't');
    final client = _Client([]);
    await client.connect(surface);
    expect(built, 0, reason: 'not in front yet');
    client.say(const GodotReady());
    await _until(() => client.ofType('show').isNotEmpty);
    expect((built, disposed), (1, 0));

    h.leaveHome();
    await _until(() => disposed == 1);
    await h.enterHome(init: _init, city: _city, title: 't');
    await _until(() => built == 2);
    expect(disposed, 1);

    await client.socket.close();
    await _until(() => h.isFallback);
    await _until(() => disposed == 2);
  });

  group('the init follows the night', () {
    const joined = FeedInit(
      look: 'night',
      lightsPer: 2,
      headlights: false,
      players: [
        FeedPlayer(id: 'p0', name: 'Ada', color: 0xFFE53935, seat: 0),
        FeedPlayer(id: 'p1', name: 'Bo', color: 0xFF1E88E5, seat: 1),
      ],
    );

    test('a changed init at enterHome goes out before the home and the show', () async {
      final client = await readyClient();
      home.leaveHome();
      await _until(() => client.ofType('hide').isNotEmpty);
      await home.enterHome(init: joined, city: _city, title: 'Again');
      await _until(() => client.ofType('show').length == 2);
      expect([for (final f in client.frames) f['t']], ['init', 'home', 'show', 'hide', 'init', 'home', 'show']);
      final players = client.ofType('init').last['players']! as List;
      expect([for (final p in players) (p as Map)['name']], ['Ada', 'Bo']);
      expect([for (final p in players) (p as Map)['seat']], [0, 1]);
      expect((players.last as Map)['color'], 0xFF1E88E5);
    });

    test('an unchanged init is never sent twice', () async {
      final client = await readyClient();
      home.leaveHome();
      await _until(() => client.ofType('hide').isNotEmpty);
      await home.enterHome(init: _init, city: _city, title: 'Again');
      await _until(() => client.ofType('show').length == 2);
      expect(client.ofType('init'), hasLength(1));
    });

    test('an init that changes while the map shows goes out before the next home', () async {
      final client = await readyClient();
      home.update(init: joined, city: _city, title: 'Pick a road');
      home.update(init: joined, city: _city, title: 'Pick a road again');
      await _until(() => client.ofType('home').length == 3);
      expect([for (final f in client.frames) f['t']], ['init', 'home', 'show', 'init', 'home', 'home']);
      expect(((client.ofType('init').last['players']! as List).last as Map)['name'], 'Bo');
    });
  });

  group('keepsRunning: one feed for the whole app run', () {
    GodotMapHome keepingHome() {
      final keep = GodotMapHome(surface: surface, keepsRunning: true, timer: (after, onFire) => _FakeTimer(onFire));
      addTearDown(keep.endNight);
      return keep;
    }

    test(
      'three nights reuse the same port and token, and a reconnecting client gets init and home each night',
      () async {
        final keep = keepingHome();
        final ports = <int>{};
        final tokens = <String>{};
        for (final title in ['Night one', 'Night two', 'Night three']) {
          await keep.enterHome(init: _init, city: _city, title: title);
          ports.add(surface.port!);
          tokens.add(surface.token!);
          final client = _Client([]);
          await client.connect(surface);
          client.say(const GodotReady());
          await _until(() => client.ofType('show').isNotEmpty);
          expect([for (final f in client.frames) f['t']], ['init', 'home', 'show'], reason: title);
          expect(client.ofType('home').single['title'], title);
          await keep.endNight();
        }
        expect(ports, hasLength(1));
        expect(tokens, hasLength(1));
        expect(surface.launches, 3);
      },
    );

    test('without keepsRunning each night gets a new token, as today', () async {
      final tokens = <String>[];
      for (var night = 0; night < 2; night++) {
        await home.enterHome(init: _init, city: _city, title: 'Night');
        tokens.add(surface.token!);
        await home.endNight();
      }
      expect(tokens[0], isNot(tokens[1]));
    });

    test('a port taken on a later night gives 2D for that night, and the night after works', () async {
      final keep = keepingHome();
      await keep.enterHome(init: _init, city: _city, title: 'Night one');
      final first = _Client([]);
      await first.connect(surface);
      first.say(const GodotReady());
      await _until(() => first.ofType('show').isNotEmpty);
      final port = surface.port!;
      await keep.endNight();

      final blocker = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
      var notified = 0;
      keep.addListener(() => notified++);
      final launchesBefore = surface.launches;
      try {
        await keep.enterHome(init: _init, city: _city, title: 'Night two');
        expect(keep.isFallback, isTrue);
        expect(keep.godotInFront, isFalse);
        expect(surface.launches, launchesBefore, reason: 'no launch when the port is taken');
        expect(notified, greaterThan(0), reason: 'listeners are told');
      } finally {
        await blocker.close(force: true);
      }

      await keep.endNight();
      await keep.enterHome(init: _init, city: _city, title: 'Night three');
      expect(keep.isFallback, isFalse);
      expect(surface.port, port);
      expect(surface.launches, launchesBefore + 1);
      final client = _Client([]);
      await client.connect(surface);
      client.say(const GodotReady());
      await _until(() => client.ofType('show').isNotEmpty);
      expect([for (final f in client.frames) f['t']], ['init', 'home', 'show']);
      expect(client.ofType('home').single['title'], 'Night three');
    });

    Future<_Client> playNight(GodotMapHome keep, String title) async {
      await keep.enterHome(init: _init, city: _city, title: title);
      final client = _Client([]);
      await client.connect(surface);
      client.say(const GodotReady());
      await _until(() => client.ofType('show').isNotEmpty);
      expect(client.ofType('home').first['title'], title);
      // Godot is parked until it has drawn: its shown brings it to the front.
      client.say(GodotShown(seq: client.ofType('show').last['seq']! as int, ms: 10));
      await _until(() => keep.godotInFront);
      return client;
    }

    test(
      'a running Godot that is ready before launch returns keeps its night: the ready timer never ends it',
      () async {
        final timers = <_FakeTimer>[];
        final keep = GodotMapHome(
          surface: surface,
          keepsRunning: true,
          timer: (after, onFire) {
            final t = _FakeTimer(onFire);
            timers.add(t);
            return t;
          },
        );
        addTearDown(keep.endNight);
        await playNight(keep, 'Night one');
        await keep.endNight();

        final gate = surface.launchGate = Completer<void>();
        final entering = keep.enterHome(init: _init, city: _city, title: 'Night two');
        await _until(() => surface.launches == 2);
        final client = _Client([]);
        await client.connect(surface);
        client.say(const GodotReady());
        await _until(() => client.ofType('show').isNotEmpty);
        gate.complete();
        await entering;
        client.say(GodotShown(seq: client.ofType('show').last['seq']! as int, ms: 10));
        await _until(() => keep.godotInFront);
        for (final t in timers) {
          t.fire();
        }
        expect(keep.isFallback, isFalse);
        expect(keep.godotInFront, isTrue);
      },
    );

    test('a night that ends while its feed is still starting never launches Godot', () async {
      for (final h in [home, keepingHome()]) {
        final before = surface.launches;
        final entering = h.enterHome(init: _init, city: _city, title: 'Too short');
        await h.endNight();
        await entering;
        expect(surface.launches, before);
        expect(h.godotInFront, isFalse);
        expect(h.isFallback, isFalse);
      }
    });

    test('a new night right after one that ended while its feed was starting still gets Godot', () async {
      final keep = keepingHome();
      await playNight(keep, 'Night one');
      await keep.endNight();
      final entering = keep.enterHome(init: _init, city: _city, title: 'Too short');
      final ending = keep.endNight();
      await playNight(keep, 'Night three');
      await Future.wait([entering, ending]);
      expect(keep.isFallback, isFalse);
      expect(keep.godotInFront, isTrue);
      expect(surface.launches, 2, reason: 'nights one and three');
    });

    test('a new night that starts while the last one is still closing is not wiped by it', () async {
      final keep = keepingHome();
      await playNight(keep, 'Night one');
      final ending = keep.endNight();
      await playNight(keep, 'Night two');
      await ending;
      expect(keep.isFallback, isFalse);
      expect(keep.godotInFront, isTrue);
    });

    for (final readyFirst in [true, false]) {
      final order = readyFirst ? 'ready comes before' : 'ready comes after';
      test('leaving the home while launch still runs brings Flutter back; $order launch returns', () async {
        for (final h in [home, keepingHome()]) {
          log.clear();
          final launched = surface.launches;
          final gate = surface.launchGate = Completer<void>();
          final entering = h.enterHome(init: _init, city: _city, title: 'Short visit');
          await _until(() => surface.launches == launched + 1);
          final client = _Client([]);
          await client.connect(surface);
          h.leaveHome();
          if (readyFirst) {
            client.say(const GodotReady());
            await _until(() => client.ofType('home').isNotEmpty);
          }
          gate.complete();
          await entering;
          expect(log, ['launch', 'back'], reason: 'the launch brought Godot to the front, nobody wants it there');
          expect(h.godotInFront, isFalse);
          if (!readyFirst) {
            client.say(const GodotReady());
            await _until(() => client.ofType('home').isNotEmpty);
            expect(h.godotInFront, isFalse);
          }

          await h.enterHome(init: _init, city: _city, title: 'Again');
          await _until(() => client.ofType('show').isNotEmpty);
          if (h.keepsRunning) {
            // iOS: the show parks Godot behind Flutter; its shown for this show brings it to the front.
            await _until(() => log.contains('park'));
            expect(log, ['launch', 'back', 'park']);
            expect(h.godotInFront, isFalse);
            client.say(GodotShown(seq: client.ofType('show').last['seq']! as int, ms: 12));
            await _until(() => h.godotInFront);
            expect(log, ['launch', 'back', 'park', 'front']);
          } else {
            await _until(() => log.length == 3);
            expect(log, ['launch', 'back', 'front']);
          }
          expect(h.godotInFront, isTrue);
          expect(h.isFallback, isFalse);
          await h.endNight();
        }
      });
    }

    group('end of night and stall watch', () {
      late List<_FakeTick> ticks;
      late AppLifecycleState? lifecycle;

      _FakeTick? live() {
        for (final t in ticks.reversed) {
          if (t.isActive) return t;
        }
        return null;
      }

      GodotMapHome watched({bool keeps = true}) {
        ticks = [];
        lifecycle = AppLifecycleState.resumed;
        final h = GodotMapHome(
          surface: surface,
          keepsRunning: keeps,
          timer: (after, onFire) => _FakeTimer(onFire),
          tick: (every, onTick) {
            expect(every, const Duration(seconds: 1));
            final t = _FakeTick(onTick);
            ticks.add(t);
            return t;
          },
          lifecycle: () => lifecycle,
        );
        addTearDown(h.endNight);
        return h;
      }

      int backs() => log.where((e) => e == 'back').length;

      test('keepsRunning: a night that ends with Godot in front sends back once', () async {
        final keep = watched();
        await playNight(keep, 'Night one');
        log.clear();
        await keep.endNight();
        expect(backs(), 1);
      });

      test('keepsRunning: a night that ends while Godot still loads sends back once', () async {
        final keep = watched();
        await keep.enterHome(init: _init, city: _city, title: 'Loading');
        expect(keep.godotInFront, isFalse, reason: 'parked behind Flutter');
        log.clear();
        await keep.endNight();
        expect(backs(), 1);
      });

      test('Android: the end of a night sends no back', () async {
        final android = watched(keeps: false);
        await playNight(android, 'Night one');
        log.clear();
        await android.endNight();
        expect(backs(), 0);
      });

      test('keepsRunning: a night that ends while Godot is not in front sends no back', () async {
        final keep = watched();
        await playNight(keep, 'Night one');
        keep.leaveHome();
        log.clear();
        await keep.endNight();
        expect(backs(), 0);
      });

      test('keepsRunning: a night that ended during launch sends back when launch returns', () async {
        final keep = watched();
        final gate = surface.launchGate = Completer<void>();
        final entering = keep.enterHome(init: _init, city: _city, title: 'Short');
        await _until(() => surface.launches == 1);
        await keep.endNight();
        log.clear();
        gate.complete();
        await entering;
        expect(backs(), 1);
        expect(keep.godotInFront, isFalse);
      });

      test('keepsRunning: a night that ended during launch sends no back when a newer night wants the map', () async {
        final keep = watched();
        final gate = surface.launchGate = Completer<void>();
        final entering = keep.enterHome(init: _init, city: _city, title: 'Short');
        await _until(() => surface.launches == 1);
        await keep.endNight();
        final newer = keep.enterHome(init: _init, city: _city, title: 'Newer');
        log.clear();
        gate.complete();
        await Future.wait([entering, newer]);
        expect(backs(), 0);
      });

      test('keepsRunning: a newer night whose port is taken brings Flutter back over an older launch', () async {
        final keep = watched();
        final gate = surface.launchGate = Completer<void>();
        final entering = keep.enterHome(init: _init, city: _city, title: 'Short');
        await _until(() => surface.launches == 1);
        final port = surface.port!;
        await keep.endNight();
        final taken = await ServerSocket.bind(InternetAddress.loopbackIPv4, port);
        addTearDown(taken.close);
        final newer = keep.enterHome(init: _init, city: _city, title: 'Newer');
        log.clear();
        gate.complete(); // the older launch returns while the newer night still wants the map
        await Future.wait([entering, newer]);
        expect(surface.launches, 1);
        expect(backs(), 1);
      });

      test('keepsRunning: 9 quiet ticks and then stats keep 3D; the count starts over', () async {
        final keep = watched();
        final client = await playNight(keep, 'Night one');
        for (var i = 0; i < 9; i++) {
          live()!.fire();
        }
        client.say(const GodotStats(fps: 58, p95Ms: 21.5, draws: 400));
        await Future<void>.delayed(const Duration(milliseconds: 50));
        for (var i = 0; i < 9; i++) {
          live()!.fire();
        }
        expect(keep.godotInFront, isTrue);
        expect(keep.isFallback, isFalse);
      });

      test('keepsRunning: 10 quiet ticks give up on 3D and bring Flutter back', () async {
        final keep = watched();
        await playNight(keep, 'Night one');
        log.clear();
        for (var i = 0; i < 10; i++) {
          live()?.fire();
        }
        expect(keep.isFallback, isTrue);
        expect(keep.godotInFront, isFalse);
        expect(backs(), 1);
      });

      test('keepsRunning: quiet ticks while the app is inactive never give up', () async {
        final keep = watched();
        await playNight(keep, 'Night one');
        lifecycle = AppLifecycleState.inactive;
        for (var i = 0; i < 30; i++) {
          live()!.fire();
        }
        lifecycle = AppLifecycleState.resumed;
        for (var i = 0; i < 9; i++) {
          live()!.fire();
        }
        expect(keep.godotInFront, isTrue);
        expect(keep.isFallback, isFalse);
      });

      test('keepsRunning: a null lifecycle counts as resumed', () async {
        final keep = watched();
        await playNight(keep, 'Night one');
        lifecycle = null;
        for (var i = 0; i < 10; i++) {
          live()?.fire();
        }
        expect(keep.isFallback, isTrue);
      });

      test('keepsRunning: no watch while hidden, and none on Android', () async {
        final keep = watched();
        expect(live(), isNull, reason: 'nothing in front yet');
        await playNight(keep, 'Night one');
        expect(live(), isNotNull);
        keep.leaveHome();
        expect(live(), isNull, reason: 'hidden');
        await keep.endNight();
        expect(live(), isNull);

        final android = watched(keeps: false);
        await playNight(android, 'Night one');
        expect(ticks, isEmpty, reason: 'Android never starts the watch');
      });

      test('keepsRunning: after a stall the next night stays 2D and never launches Godot', () async {
        final keep = watched();
        await playNight(keep, 'Night one');
        for (var i = 0; i < 10; i++) {
          live()?.fire();
        }
        expect(keep.isFallback, isTrue);
        await keep.endNight();
        final launches = surface.launches;
        log.clear();
        await keep.enterHome(init: _init, city: _city, title: 'Night two');
        expect(surface.launches, launches);
        expect(keep.godotInFront, isFalse);
        expect(log, isNot(contains('front')));
      });
    });
  });

  group('keepsRunning: the ready limit counts 1 s ticks while resumed', () {
    late List<_FakeTick> readyTicks;
    late List<String> steps;
    late AppLifecycleState? state;
    _FakeTimer? oneShot;

    setUp(() {
      readyTicks = [];
      steps = [];
      state = AppLifecycleState.resumed;
      oneShot = null;
    });

    GodotMapHome limited({bool keeps = true}) {
      final h = GodotMapHome(
        surface: surface,
        keepsRunning: keeps,
        timer: (after, onFire) => oneShot = _FakeTimer(onFire),
        tick: (every, onTick) {
          expect(every, const Duration(seconds: 1));
          final t = _FakeTick(onTick);
          readyTicks.add(t);
          return t;
        },
        lifecycle: () => state,
        onStep: (step, note) => steps.add('${step.name}${note.isEmpty ? '' : ' $note'}'),
      );
      addTearDown(h.endNight);
      return h;
    }

    // Launches and connects a fake Godot that is not ready yet: returns that client.
    Future<_Client> launched(GodotMapHome h) async {
      await h.enterHome(init: _init, city: _city, title: 'Pick a road');
      final client = _Client([]);
      await client.connect(surface);
      await _until(() => steps.contains('connected'));
      return client;
    }

    // The ready limit is the first tick (the stall watch only starts once Godot is in front).
    void fire(int times) {
      for (var i = 0; i < times; i++) {
        readyTicks.first.fire();
      }
    }

    bool gaveUp() => steps.any((s) => s.startsWith('problem'));

    test('ten resumed ticks without ready give up with not ready in time', () async {
      final h = limited();
      await launched(h);
      fire(9);
      expect(gaveUp(), isFalse);
      fire(1);
      await h.endNight();
      expect(steps, ['launch', 'connected', 'problem not ready in time', 'finish']);
    });

    test('ticks while paused do not count, and a pause starts the count again', () async {
      final h = limited();
      await launched(h);
      fire(9);
      state = AppLifecycleState.paused;
      fire(5);
      state = AppLifecycleState.resumed;
      fire(1);
      expect(gaveUp(), isFalse);
      fire(8);
      expect(gaveUp(), isFalse);
      fire(1);
      expect(gaveUp(), isTrue);
    });

    test('Android: the one-shot ready timer gives up and no ready tick exists', () async {
      final h = limited(keeps: false);
      await launched(h);
      expect(readyTicks, isEmpty);
      oneShot!.fire();
      await h.endNight();
      expect(steps, ['launch', 'connected', 'problem not ready in time', 'finish']);
      expect(readyTicks, isEmpty);
    });

    test('a ready after nine ticks stops the count: later ticks do nothing', () async {
      final h = limited();
      final client = await launched(h);
      fire(9);
      client.say(const GodotReady());
      await _until(() => steps.contains('ready'));
      expect(readyTicks.first.cancelled, isTrue);
      fire(10);
      expect(gaveUp(), isFalse);
    });
  });

  group('keepsRunning: Godot stays parked behind Flutter until its first drawn frame', () {
    late List<_FakeTick> parkTicks;
    late List<String> steps;

    GodotMapHome parking({bool keeps = true}) {
      final h = GodotMapHome(
        surface: surface,
        keepsRunning: keeps,
        timer: (after, onFire) => _FakeTimer(onFire),
        tick: (every, onTick) {
          final t = _FakeTick(onTick);
          parkTicks.add(t);
          return t;
        },
        lifecycle: () => AppLifecycleState.resumed,
        onStep: (step, note) => steps.add('${step.name}${note.isEmpty ? '' : ' $note'}'),
      );
      addTearDown(h.endNight);
      return h;
    }

    // Launches, connects and says ready: the host has sent home and show, Godot has not drawn yet.
    Future<_Client> readyParked(GodotMapHome h) async {
      await h.enterHome(init: _init, city: _city, title: 'Pick a road');
      final client = _Client([]);
      await client.connect(surface);
      client.say(const GodotReady());
      await _until(() => client.ofType('show').isNotEmpty);
      return client;
    }

    int showSeq(_Client c) => c.ofType('show').last['seq']! as int;

    setUp(() {
      parkTicks = [];
      steps = [];
    });

    test('front waits for the shown of the show seq, then is called once', () async {
      final h = parking();
      expect(h.godotInFront, isFalse);
      final client = await readyParked(h);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(log, ['launch', 'park'], reason: 'parked: nothing fronts before Godot has drawn');
      expect(h.godotInFront, isFalse);
      client.say(GodotShown(seq: showSeq(client), ms: 12));
      await _until(() => h.godotInFront);
      expect(log, ['launch', 'park', 'front']);
      expect(steps, ['launch', 'connected', 'ready', 'shown']);
    });

    test('a shown with an older seq does not front', () async {
      final h = parking();
      final client = await readyParked(h);
      final seen = <GodotMessage>[];
      final sub = h.reports.listen(seen.add);
      addTearDown(sub.cancel);
      client.say(GodotShown(seq: showSeq(client) - 1, ms: 12));
      await _until(() => seen.any((m) => m is GodotShown));
      expect(h.godotInFront, isFalse);
      expect(log, ['launch', 'park']);
      expect(steps, isNot(contains('shown')));
      client.say(GodotShown(seq: showSeq(client), ms: 12));
      await _until(() => h.godotInFront);
      expect(log, ['launch', 'park', 'front']);
    });

    test('leaveHome while parked brings Flutter back and records hidden', () async {
      final h = parking();
      await readyParked(h);
      log.clear();
      h.leaveHome();
      expect(log, ['back']);
      expect(steps.last, 'hidden');
      expect(h.godotInFront, isFalse);
    });

    test('no shown within the ready watch gives up: not shown in time, back, 2D', () async {
      final h = parking();
      await readyParked(h);
      log.clear();
      for (var i = 0; i < 9; i++) {
        parkTicks.last.fire();
      }
      expect(h.isFallback, isFalse, reason: '9 quiet ticks are still within the limit');
      parkTicks.last.fire();
      expect(h.isFallback, isTrue);
      expect(steps, contains('problem not shown in time'));
      expect(log, contains('back'));
      expect(h.godotInFront, isFalse);
    });

    test('endNight while parked brings Flutter back', () async {
      final h = parking();
      await readyParked(h);
      log.clear();
      await h.endNight();
      expect(log.where((e) => e == 'back'), hasLength(1));
    });

    test('Android: front follows the show at once, as before', () async {
      final h = parking(keeps: false);
      await readyParked(h);
      await _until(() => h.godotInFront);
      expect(log, ['launch', 'front']);
    });

    test('a second enterHome while parked does not front; only the second show fronts', () async {
      final h = parking();
      final client = await readyParked(h);
      final firstSeq = showSeq(client);
      final seen = <GodotMessage>[];
      final sub = h.reports.listen(seen.add);
      addTearDown(sub.cancel);
      await h.enterHome(init: _init, city: _city, title: 'Pick a road');
      await _until(() => client.ofType('show').length == 2);
      expect(log, ['launch', 'park', 'park'], reason: 'still parked: the new show does not bring Godot forward');
      expect(h.godotInFront, isFalse);
      final secondSeq = showSeq(client);
      expect(secondSeq, isNot(firstSeq));
      client.say(GodotShown(seq: firstSeq, ms: 12));
      await _until(() => seen.whereType<GodotShown>().length == 1);
      expect(h.godotInFront, isFalse);
      expect(log, ['launch', 'park', 'park']);
      expect(steps, isNot(contains('shown')));
      client.say(GodotShown(seq: secondSeq, ms: 12));
      await _until(() => h.godotInFront);
      expect(log, ['launch', 'park', 'park', 'front']);
    });

    test('a second enterHome while parked, then leaveHome: back, not in front, and no stall', () async {
      final h = parking();
      final client = await readyParked(h);
      await h.enterHome(init: _init, city: _city, title: 'Pick a road');
      await _until(() => client.ofType('show').length == 2);
      log.clear();
      h.leaveHome();
      expect(log, ['back']);
      expect(h.godotInFront, isFalse);
      for (var i = 0; i < 12; i++) {
        for (final t in parkTicks) {
          t.fire();
        }
      }
      expect(steps.where((s) => s.contains('stopped drawing')), isEmpty);
      expect(h.isFallback, isFalse);
    });

    test('leaveHome during the front await records no shown after hidden', () async {
      final h = parking();
      final client = await readyParked(h);
      final gate = Completer<void>();
      surface.frontGate = gate;
      client.say(GodotShown(seq: showSeq(client), ms: 12));
      await _until(() => h.godotInFront);
      expect(log, ['launch', 'park', 'front'], reason: 'front is still awaiting its completion');
      h.leaveHome();
      expect(steps.last, 'hidden');
      gate.complete();
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(steps.last, 'hidden', reason: 'a shown after hidden is not a position');
      expect(steps, isNot(contains('shown')));
    });

    test('a later visit on iOS parks again: no front until the shown of its own seq', () async {
      final h = parking();
      final client = await readyParked(h);
      client.say(GodotShown(seq: showSeq(client), ms: 12));
      await _until(() => h.godotInFront);
      h.leaveHome();
      expect(h.godotInFront, isFalse);
      log.clear();
      await h.enterHome(init: _init, city: _city, title: 'Pick a road');
      await _until(() => client.ofType('show').length == 2);
      expect(log, ['park'], reason: 'the feed-kept show parks: Godot draws behind Flutter first');
      expect(h.godotInFront, isFalse);
      final secondSeq = showSeq(client);
      final seen = <GodotMessage>[];
      final sub = h.reports.listen(seen.add);
      addTearDown(sub.cancel);
      client.say(GodotShown(seq: secondSeq - 1, ms: 12));
      await _until(() => seen.whereType<GodotShown>().length == 1);
      expect(h.godotInFront, isFalse, reason: 'an older seq does not front');
      expect(log, ['park']);
      client.say(GodotShown(seq: secondSeq, ms: 12));
      await _until(() => h.godotInFront);
      expect(log, ['park', 'front']);
      await _until(() => steps.last == 'shown');
    });

    test('leaveHome while the re-park waits: back once, and no later shown fronts', () async {
      final h = parking();
      final client = await readyParked(h);
      client.say(GodotShown(seq: showSeq(client), ms: 12));
      await _until(() => h.godotInFront);
      h.leaveHome();
      final gate = Completer<void>();
      surface.parkGate = gate;
      log.clear();
      unawaited(h.enterHome(init: _init, city: _city, title: 'Pick a road'));
      await _until(() => log.contains('park'));
      h.leaveHome();
      expect(log, ['park', 'back']);
      gate.complete();
      await Future<void>.delayed(const Duration(milliseconds: 30));
      client.say(GodotShown(seq: showSeq(client) + 1, ms: 12));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(h.godotInFront, isFalse);
      expect(log, ['park', 'back'], reason: 'the parked wait ended hidden: nothing fronts');
      expect(steps.last, 'hidden');
    });

    test('a re-park with no shown gives up: not shown in time, back, 2D', () async {
      final h = parking();
      final client = await readyParked(h);
      client.say(GodotShown(seq: showSeq(client), ms: 12));
      await _until(() => h.godotInFront);
      h.leaveHome();
      log.clear();
      await h.enterHome(init: _init, city: _city, title: 'Pick a road');
      await _until(() => client.ofType('show').length == 2);
      expect(log, ['park']);
      for (var i = 0; i < 9; i++) {
        parkTicks.last.fire();
      }
      expect(h.isFallback, isFalse, reason: '9 quiet ticks are still within the limit');
      parkTicks.last.fire();
      expect(h.isFallback, isTrue);
      expect(steps, contains('problem not shown in time'));
      expect(log, contains('back'));
      expect(h.godotInFront, isFalse);
    });

    test('Android: a later visit fronts at once and never parks', () async {
      final h = parking(keeps: false);
      final client = await readyParked(h);
      await _until(() => h.godotInFront);
      h.leaveHome();
      log.clear();
      await h.enterHome(init: _init, city: _city, title: 'Pick a road');
      await _until(() => h.godotInFront);
      expect(log, ['front']);
      await _until(() => client.ofType('show').length == 2);
    });
  });

  group('onStep: the steps a night records for the run record', () {
    late List<String> steps;
    late List<_FakeTick> stepTicks;
    _FakeTimer? readyTimer;

    setUp(() {
      steps = [];
      stepTicks = [];
      readyTimer = null;
    });

    GodotMapHome recorded({bool keeps = false}) {
      final h = GodotMapHome(
        surface: surface,
        keepsRunning: keeps,
        timer: (after, onFire) => readyTimer = _FakeTimer(onFire),
        tick: (every, onTick) {
          final t = _FakeTick(onTick);
          stepTicks.add(t);
          return t;
        },
        lifecycle: () => AppLifecycleState.resumed,
        onStep: (step, note) => steps.add('${step.name}${note.isEmpty ? '' : ' $note'}'),
      );
      addTearDown(h.endNight);
      return h;
    }

    // Launches, connects, is ready and shows the map: returns the fake Godot client.
    Future<_Client> shownNight(GodotMapHome h, String title) async {
      await h.enterHome(init: _init, city: _city, title: title);
      final client = _Client([]);
      await client.connect(surface);
      client.say(const GodotReady());
      await _until(() => client.ofType('show').isNotEmpty);
      final before = steps.length;
      client.say(const GodotShown(seq: 1, ms: 0));
      await _until(() => steps.length > before);
      return client;
    }

    test('a normal night records launch, connected, ready, shown, hidden and finish, in that order', () async {
      final h = recorded();
      await shownNight(h, 'Night one');
      h.leaveHome();
      await h.endNight();
      expect(steps, ['launch', 'connected', 'ready', 'shown', 'hidden', 'finish']);
    });

    test('two nights on keepsRunning each record launch to finish', () async {
      final h = recorded(keeps: true);
      await shownNight(h, 'Night one');
      h.leaveHome();
      await h.endNight();
      await shownNight(h, 'Night two');
      h.leaveHome();
      await h.endNight();
      const night = ['launch', 'connected', 'ready', 'shown', 'hidden', 'finish'];
      expect(steps, [...night, ...night]);
    });

    test('a ready timeout records the problem and one finish; the night end adds no second finish', () async {
      final h = recorded();
      await h.enterHome(init: _init, city: _city, title: 'Pick a road');
      final client = _Client([]);
      await client.connect(surface);
      await _until(() => steps.contains('connected'));
      readyTimer!.fire();
      await h.endNight();
      expect(steps, ['launch', 'connected', 'problem not ready in time', 'finish']);
    });

    test('a disconnect while shown records problem disconnected and one finish', () async {
      final h = recorded();
      final client = await shownNight(h, 'Night one');
      await client.socket.close();
      await _until(() => h.isFallback);
      await h.endNight();
      expect(steps, ['launch', 'connected', 'ready', 'shown', 'problem disconnected', 'finish']);
    });

    test('a port taken on a later night records problem port taken and finish, then nothing more', () async {
      final h = recorded(keeps: true);
      await shownNight(h, 'Night one');
      final port = surface.port!;
      await h.endNight();
      final blocker = await HttpServer.bind(InternetAddress.loopbackIPv4, port);
      try {
        await h.enterHome(init: _init, city: _city, title: 'Night two');
      } finally {
        await blocker.close(force: true);
      }
      await h.endNight();
      expect(steps, ['launch', 'connected', 'ready', 'shown', 'finish', 'problem port taken', 'finish']);
    });

    test('a stall records problem stopped drawing and one finish; later nights add no steps', () async {
      final h = recorded(keeps: true);
      await h.enterHome(init: _init, city: _city, title: 'Night one');
      final client = _Client([]);
      await client.connect(surface);
      client.say(const GodotReady());
      await _until(() => client.ofType('show').isNotEmpty);
      client.say(GodotShown(seq: client.ofType('show').last['seq']! as int, ms: 10));
      await _until(() => h.godotInFront);
      // The first tick was the ready limit, cancelled by `ready`; the stall watch is the last one.
      for (var i = 0; i < 10; i++) {
        stepTicks.last.fire();
      }
      expect(h.isFallback, isTrue);
      await h.endNight();
      await h.enterHome(init: _init, city: _city, title: 'Night two');
      await h.endNight();
      expect(steps, ['launch', 'connected', 'ready', 'shown', 'problem stopped drawing', 'finish']);
    });

    test('a throwing onStep does not stop the night', () async {
      final h = GodotMapHome(
        surface: surface,
        timer: (after, onFire) => _FakeTimer(onFire),
        onStep: (step, note) => throw StateError('callback fails'),
      );
      addTearDown(h.endNight);
      await h.enterHome(init: _init, city: _city, title: 'Night one');
      final client = _Client([]);
      await client.connect(surface);
      client.say(const GodotReady());
      await _until(() => client.ofType('show').isNotEmpty);
      expect(h.godotInFront, isTrue);
      expect(h.isFallback, isFalse);
    });

    test('a shown that arrives after the home was left is not recorded: the last step stays hidden', () async {
      final h = recorded();
      final client = await shownNight(h, 'Night one');
      final seen = <GodotMessage>[];
      final sub = h.reports.listen(seen.add);
      addTearDown(sub.cancel);
      h.leaveHome();
      client.say(const GodotShown(seq: 2, ms: 0));
      client.say(const GodotStats(fps: 60, p95Ms: 10, draws: 1));
      await _until(() => seen.any((m) => m is GodotStats));
      expect(steps, ['launch', 'connected', 'ready', 'shown', 'hidden']);
    });

    test('a ready after the player left during loading records hidden right after ready', () async {
      final h = recorded();
      await h.enterHome(init: _init, city: _city, title: 'Night one');
      h.leaveHome();
      final client = _Client([]);
      await client.connect(surface);
      await _until(() => steps.contains('connected'));
      client.say(const GodotReady());
      await _until(() => steps.contains('ready'));
      expect(steps, ['launch', 'hidden', 'connected', 'ready', 'hidden']);
    });

    test('two stats in one visit give one hidden note with the lowest fps, the worst p95 and the most draws', () async {
      final h = recorded();
      final client = await shownNight(h, 'Night one');
      final seen = <GodotMessage>[];
      final sub = h.reports.listen(seen.add);
      addTearDown(sub.cancel);
      client.say(const GodotStats(fps: 59, p95Ms: 12.0, draws: 200));
      client.say(const GodotStats(fps: 61, p95Ms: 17.24, draws: 231));
      await _until(() => seen.whereType<GodotStats>().length == 2);
      h.leaveHome();
      expect(steps.last, 'hidden stats 2 fps 59 p95 17.2 draws 231');
    });

    test('the next visit starts clean: its note holds only its own stats', () async {
      final h = recorded();
      final client = await shownNight(h, 'Night one');
      final seen = <GodotMessage>[];
      final sub = h.reports.listen(seen.add);
      addTearDown(sub.cancel);
      client.say(const GodotStats(fps: 59, p95Ms: 12.0, draws: 200));
      client.say(const GodotStats(fps: 61, p95Ms: 17.24, draws: 231));
      await _until(() => seen.whereType<GodotStats>().length == 2);
      h.leaveHome();
      await h.enterHome(init: _init, city: _city, title: 'Night one again');
      await _until(() => client.ofType('show').length == 2);
      client.say(const GodotStats(fps: 40, p95Ms: 30.0, draws: 150));
      await _until(() => seen.whereType<GodotStats>().length == 3);
      h.leaveHome();
      expect(steps.last, 'hidden stats 1 fps 40 p95 30.0 draws 150');
    });

    test('a visit with no stats keeps the empty hidden note', () async {
      final h = recorded();
      await shownNight(h, 'Night one');
      h.leaveHome();
      expect(steps.last, 'hidden');
    });

    test('stats that arrive after the map was left do not count in the next visit', () async {
      final h = recorded();
      final client = await shownNight(h, 'Night one');
      final seen = <GodotMessage>[];
      final sub = h.reports.listen(seen.add);
      addTearDown(sub.cancel);
      h.leaveHome();
      client.say(const GodotStats(fps: 10, p95Ms: 90.0, draws: 999));
      await _until(() => seen.whereType<GodotStats>().length == 1);
      await h.enterHome(init: _init, city: _city, title: 'Night one again');
      await _until(() => client.ofType('show').length == 2);
      h.leaveHome();
      expect(steps.last, 'hidden');
    });

    test('without onStep the surface calls are launch, front, back', () async {
      await readyClient();
      home.leaveHome();
      await home.endNight();
      expect(log, ['launch', 'front', 'back']);
    });
  });
}
