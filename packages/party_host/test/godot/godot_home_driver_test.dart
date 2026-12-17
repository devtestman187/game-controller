import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:connection/connection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/stop_controller.dart';
import 'package:party_host/src/godot/feed_codec.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_pick_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/night_vote.dart';

import '../support/fake_prefs.dart';
import '../support/host_harness.dart';
import '../support/night_harness.dart';

final class _FakeTimer implements Timer {
  @override
  void cancel() {}
  @override
  bool get isActive => true;
  @override
  int get tick => 0;
}

final class _FakeSurface implements GodotSurface {
  final calls = <String>[];
  int? port;
  String? token;
  @override
  Future<void> launch(int port, String token) async {
    this.port = port;
    this.token = token;
    calls.add('launch');
  }

  @override
  Future<void> front() async => calls.add('front');
  @override
  Future<void> back() async => calls.add('back');
  @override
  Future<void> finish() async => calls.add('finish');
}

/// A vote round whose live counts the test sets by hand.
final class _LiveHandle implements LiveVoteHandle {
  final _done = Completer<Map<String, ChoiceOutcome>>();
  final _picks = StreamController<void>.broadcast();
  @override
  Map<String, int> counts = {};

  void setCounts(Map<String, int> next) {
    counts = next;
    _picks.add(null);
  }

  @override
  Stream<void> get picks => _picks.stream;
  @override
  Future<Map<String, ChoiceOutcome>> get done => _done.future;
  @override
  Map<String, ChoiceOutcome> closeNow() {
    if (!_done.isCompleted) _done.complete(const {});
    return const {};
  }

  @override
  void dispose() {
    unawaited(_picks.close());
  }
}

final class _FixedSettings extends NightSettingsNotifier {
  @override
  NightSettings build() => const NightSettings(length: NightLength.five, cityRush: true, picker: NightPicker.vote);
}

/// A stop the test ends by hand: it only holds the stop state, as the real stop does while the panel shows.
final class _HeldStop extends CityStopNotifier {
  Completer<void>? gate;

  @override
  Future<void> run(int round, NightFlowController flowController, {bool lastRound = false}) async {
    final night = ref.read(cityNightProvider)!;
    state = CityStopState(
      controller: StopController(
        night: night,
        seatIds: night.playerIds,
        rounds: StopRounds(nowMs: () => 0, roundFor: (_, _, _) => throw StateError('no round')),
        roundNumber: round,
      ),
      revision: 0,
    );
    final held = gate = Completer<void>();
    await held.future;
    state = null;
  }
}

/// The fake Godot over the real FeedServer.
final class _Client {
  final frames = <Map<String, Object?>>[];
  late WebSocket socket;

  Future<void> connect(_FakeSurface surface) async {
    socket = await WebSocket.connect('ws://127.0.0.1:${surface.port}/feed');
    socket.listen((Object? data) {
      frames.add(jsonDecode(data! as String) as Map<String, Object?>);
    }, onError: (Object _) {});
    socket.add(jsonEncode(GodotHello(token: surface.token!).toJson()));
    socket.add(jsonEncode(const GodotReady().toJson()));
  }

  List<Map<String, Object?>> ofType(String t) => [
    for (final f in frames)
      if (f['t'] == t) f,
  ];

  List<Object?> get order => [for (final f in frames) f['t']];
}

Future<void> _until(bool Function() test) async {
  for (var i = 0; i < 500 && !test(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  expect(test(), isTrue, reason: 'timed out waiting');
}

void main() {
  late _FakeSurface surface;
  late GodotMapHome home;
  late ProviderContainer container;
  late _LiveHandle handle;
  late NightFlowController flow;
  late _Client client;

  setUp(() {
    surface = _FakeSurface();
    home = GodotMapHome(surface: surface, timer: (after, onFire) => _FakeTimer());
    handle = _LiveHandle();
    container = ProviderContainer(
      overrides: [
        prefsProvider.overrideWithValue(FakePrefs()),
        gamePlayersProvider.overrideWith(TestRoster.new),
        nightSettingsProvider.overrideWith(_FixedSettings.new),
        arenaMapLibraryProvider.overrideWith((ref) => testMaps()),
        nightRandomProvider.overrideWithValue(Random(1)),
        voteStarterProvider.overrideWithValue((setup, duration) => handle),
        nightScheduleProvider.overrideWithValue((after, fire) => _FakeTimer()),
        cityStopProvider.overrideWith(_HeldStop.new),
        cityStopRoundsProvider.overrideWithValue(null),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(() => home.endNight());
    (container.read(gamePlayersProvider.notifier) as TestRoster).put([
      nightPlayer('p1', 1),
      nightPlayer('p2', 2, 'Ada'),
    ]);
    container.read(Provider<void>((ref) => attachGodotHome(ref, home, waitTick: const Duration(milliseconds: 20))));
    container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
    flow = container.read(nightFlowControllerProvider)!;
    client = _Client();
  });

  /// Plays round 1 out to its scoreboard, where the first map home starts.
  Future<void> toFirstScoreboard() async {
    flow.startNow();
    expect(flow.flow.stage.name, 'round');
    expect(surface.calls, isEmpty, reason: 'no map home yet, so no Godot');
    flow.roundEnded();
    flow.next();
    expect(flow.flow.stage.name, 'scoreboard');
    await _until(() => surface.port != null);
    await client.connect(surface);
    await _until(() => client.ofType('show').isNotEmpty);
  }

  test('init, home and show come at the first map home, with the vote and the live counts', () async {
    await toFirstScoreboard();
    expect(client.order.take(3), ['init', 'home', 'show']);
    final init = client.ofType('init').single;
    expect(init['look'], 'night');
    expect(init['lightsPer'], 2);
    expect(init['headlights'], false);
    final players = init['players']! as List;
    expect([for (final p in players) (p as Map)['name']], ['P1', 'Ada']);
    expect([for (final p in players) (p as Map)['seat']], [0, 1]);
    expect(surface.calls, ['launch', 'front']);

    final offered = [for (final v in container.read(nightVoteProvider)!.offered) v.id];
    handle.setCounts({offered.first: 1});
    await _until(() {
      final vote = client.ofType('home').last['vote'];
      return vote != null && ((vote as Map)['counts']! as List).first == 1;
    });
    final vote = client.ofType('home').last['vote']! as Map;
    expect(vote['options'], offered);
    expect(vote['counts'], [1, ...List.filled(offered.length - 1, 0)]);
    expect((client.ofType('home').last['wait']! as Map)['totalMs'], 5000);
  });

  test(
    'the stop hides it, the how-to card shows it again with a wait bar that runs down, the round hides it',
    () async {
      await toFirstScoreboard();
      flow.next();
      await _until(() => client.ofType('hide').length == 1);
      expect(surface.calls, ['launch', 'front', 'back']);

      (container.read(cityStopProvider.notifier) as _HeldStop).gate!.complete();
      await _until(() => client.ofType('show').length == 2);
      expect(flow.flow.stage.name, 'howTo');
      expect(surface.calls, ['launch', 'front', 'back', 'front']);
      await _until(() {
        final wait = client.ofType('home').last['wait'];
        return wait != null && ((wait as Map)['leftMs']! as int) < 6000;
      });
      final wait = client.ofType('home').last['wait']! as Map;
      expect(wait['totalMs'], 6000);
      expect(client.ofType('home').last['vote'], isNull);

      flow.startNow();
      await _until(() => client.ofType('hide').length == 2);
      expect(surface.calls, ['launch', 'front', 'back', 'front', 'back']);
      expect(client.ofType('init'), hasLength(1), reason: 'the second visit reuses the running Godot');
    },
  );

  test('the night ending sends bye once; an abandoned night does the same', () async {
    await toFirstScoreboard();
    container.read(partyNightProvider.notifier).end();
    await _until(() => client.ofType('bye').isNotEmpty);
    expect(client.ofType('bye'), hasLength(1));
    expect(home.godotInFront, isFalse);
  });

  test('no map home, no calls: a round in play never touches Godot', () async {
    flow.startNow();
    flow.roundEnded();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(surface.calls, isEmpty);
    expect(surface.port, isNull);
  });
}
