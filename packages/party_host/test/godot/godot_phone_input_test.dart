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

// The phone-side rules of the Godot feed (docs/godot-feed.md): `home` shows what `input` would accept (startWords,
// voteHere, myPick), the registered Start runs, `leave` sends Godot to the back for one map-home visit, and a hosting
// device keeps hand-pick and night over in 2D.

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
  Future<void> park() async => calls.add('park');
  @override
  Future<void> back() async => calls.add('back');
  @override
  Future<void> finish() async => calls.add('finish');
}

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
  _FixedSettings(this.picker);
  final NightPicker picker;

  @override
  NightSettings build() => NightSettings(length: NightLength.five, cityRush: true, picker: picker);
}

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

  void send(Map<String, Object?> body) => socket.add(jsonEncode({'v': 1, 't': 'input', ...body}));
}

Future<void> _until(bool Function() test) async {
  for (var i = 0; i < 500 && !test(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  expect(test(), isTrue, reason: 'timed out waiting');
}

Future<void> _pause() => Future<void>.delayed(const Duration(milliseconds: 100));

void main() {
  late _FakeSurface surface;
  late GodotMapHome home;
  late ProviderContainer container;
  late _LiveHandle handle;
  late NightFlowController flow;
  late _Client client;
  late List<String> votes;
  late int startCalls;
  late bool canVoteNow;
  late int? pickNow;
  late int throwTimes;

  /// Sets the night up; [withTaps] false is the TV (no taps). The start tap is the registry's, as in the app.
  Future<GodotStartRegistry> open({bool withTaps = true, NightPicker picker = NightPicker.vote}) async {
    votes = [];
    startCalls = 0;
    canVoteNow = true;
    pickNow = null;
    throwTimes = 0;
    surface = _FakeSurface();
    home = GodotMapHome(surface: surface, timer: (after, onFire) => _FakeTimer());
    handle = _LiveHandle();
    container = ProviderContainer(
      overrides: [
        prefsProvider.overrideWithValue(FakePrefs()),
        gamePlayersProvider.overrideWith(TestRoster.new),
        nightSettingsProvider.overrideWith(() => _FixedSettings(picker)),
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
    final registry = container.read(godotStartRegistryProvider);
    final taps = withTaps
        ? GodotTaps(start: registry.run, vote: votes.add, canVote: () => canVoteNow, myPick: () => pickNow)
        : null;
    container.read(
      Provider<void>((ref) => attachGodotHome(ref, home, waitTick: const Duration(milliseconds: 20), taps: taps)),
    );
    container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
    flow = container.read(nightFlowControllerProvider)!;
    client = _Client();
    return registry;
  }

  /// A Start callback like the screen's: counts, then starts the round as `startPicked` does first.
  void Function() startCallback() => () {
    startCalls++;
    if (throwTimes > 0) {
      throwTimes--;
      throw StateError('the screen could not start');
    }
    container.read(nightFlowControllerProvider)!.startNow();
  };

  Future<void> toFirstScoreboard() async {
    flow.startNow();
    flow.roundEnded();
    flow.next();
    expect(flow.flow.stage.name, 'scoreboard');
    await _until(() => surface.port != null);
    await client.connect(surface);
    await _until(() => client.ofType('show').isNotEmpty);
  }

  Future<void> toHowTo() async {
    await toFirstScoreboard();
    flow.next();
    await _until(() => client.ofType('hide').length == 1);
    (container.read(cityStopProvider.notifier) as _HeldStop).gate!.complete();
    await _until(() => client.ofType('show').length == 2);
    expect(flow.flow.stage.name, 'howTo');
  }

  Map<String, Object?> lastHome() => client.ofType('home').last;

  group('the registered Start', () {
    test('runs what the screen registered, and nothing after it is cleared', () {
      final registry = GodotStartRegistry();
      var runs = 0;
      void tap() => runs++;
      registry.run();
      expect(runs, 0, reason: 'nothing registered: nothing happens');
      expect(registry.isRegistered, isFalse);
      registry.register(tap);
      expect(registry.isRegistered, isTrue);
      registry.run();
      expect(runs, 1);
      registry.clear(() {});
      expect(registry.isRegistered, isTrue, reason: 'another callback cannot clear it');
      registry.clear(tap);
      expect(registry.isRegistered, isFalse);
      registry.run();
      expect(runs, 1);
    });
  });

  group('show = accept (home fields)', () {
    test('startWords only at the how-to card, with the 2D button words', () async {
      await open();
      (container.read(godotStartRegistryProvider)).register(startCallback());
      await toHowTo();
      expect(client.ofType('home').first.containsKey('startWords'), isFalse, reason: 'no Start at the scoreboard');
      await _until(() => lastHome()['startWords'] != null);
      expect(lastHome()['startWords'], 'Start game 1');
    });

    test('voteHere is true while the vote is open and shown, false at the how-to card', () async {
      await open();
      await toFirstScoreboard();
      expect(lastHome()['voteHere'], isTrue);
      expect(lastHome().containsKey('myPick'), isFalse, reason: 'no pick known');
      flow.next();
      await _until(() => client.ofType('hide').length == 1);
      (container.read(cityStopProvider.notifier) as _HeldStop).gate!.complete();
      await _until(() => client.ofType('show').length == 2);
      await _until(() => lastHome()['voteHere'] == false);
    });

    test('canVote false: voteHere is false and the vote input is ignored; true again: both follow', () async {
      await open();
      canVoteNow = false;
      await toFirstScoreboard();
      expect(lastHome()['voteHere'], isFalse);
      client.send({'what': 'vote', 'i': 0});
      await _pause();
      expect(votes, isEmpty);
      canVoteNow = true;
      handle.setCounts({'x': 1});
      await _until(() => lastHome()['voteHere'] == true);
      client.send({'what': 'vote', 'i': 0});
      await _until(() => votes.length == 1);
    });

    test('myPick carries the device player pick while the vote shows', () async {
      await open();
      pickNow = 1;
      await toFirstScoreboard();
      expect(lastHome()['myPick'], 1);
    });

    test('with no taps (the TV) none of the three fields is sent and a leave changes nothing', () async {
      await open(withTaps: false);
      await toFirstScoreboard();
      for (final key in ['startWords', 'voteHere', 'myPick']) {
        expect(lastHome().containsKey(key), isFalse, reason: key);
      }
      client.send({'what': 'leave'});
      await _pause();
      expect(home.godotInFront, isTrue);
      expect(surface.calls, ['launch', 'front']);
    });
  });

  group('the registered Start on input', () {
    test('start runs the registered callback; with none registered nothing happens', () async {
      final registry = await open();
      await toHowTo();
      client.send({'what': 'start'});
      await _pause();
      expect(startCalls, 0);
      expect(flow.flow.stage.name, 'howTo');
      registry.register(startCallback());
      client.send({'what': 'start'});
      await _until(() => startCalls == 1);
      expect(flow.flow.stage.name, 'round');
    });

    test('a throwing callback is logged and the next input is still handled', () async {
      final registry = await open();
      registry.register(startCallback());
      await toHowTo();
      throwTimes = 1;
      client.send({'what': 'start'});
      await _until(() => startCalls == 1);
      expect(flow.flow.stage.name, 'howTo', reason: 'the first tap threw');
      client.send({'what': 'start'});
      await _until(() => startCalls == 2);
      expect(flow.flow.stage.name, 'round');
    });
  });

  group('leave', () {
    test('sends Godot to the back for this visit, godotInFront false at once, the next visit is front again', () async {
      await open();
      await toFirstScoreboard();
      expect(home.godotInFront, isTrue);
      client.send({'what': 'leave'});
      await _until(() => !home.godotInFront);
      expect(surface.calls, ['launch', 'front', 'back']);
      await _until(() => client.ofType('hide').length == 1);

      flow.next();
      await _pause();
      expect(surface.calls, ['launch', 'front', 'back'], reason: 'the visit ended: no second back');
      expect(client.ofType('hide'), hasLength(1));
      (container.read(cityStopProvider.notifier) as _HeldStop).gate!.complete();
      await _until(() => client.ofType('show').length == 2);
      expect(home.godotInFront, isTrue);
      expect(surface.calls, ['launch', 'front', 'back', 'front']);
    });

    test('a leave while no map home shows is ignored', () async {
      await open();
      await toFirstScoreboard();
      flow.next();
      await _until(() => client.ofType('hide').length == 1);
      client.send({'what': 'leave'});
      await _pause();
      expect(surface.calls, ['launch', 'front', 'back']);
    });
  });

  group('hand-pick and night over', () {
    test('with taps a hand-pick night never brings Godot; without taps it shows as before', () async {
      await open(picker: NightPicker.host);
      flow.startNow();
      flow.roundEnded();
      flow.next();
      await _pause();
      expect(surface.calls, isEmpty);
      expect(home.godotInFront, isFalse);
    });

    test('without taps a hand-pick night stays in 2D too', () async {
      await open(withTaps: false, picker: NightPicker.host);
      flow.startNow();
      flow.roundEnded();
      flow.next();
      await _pause();
      expect(surface.calls, isEmpty);
    });

    test('with taps a night that is over stays in 2D; without taps it shows as before', () async {
      await open();
      for (var i = 0; i < 5; i++) {
        container.read(partyNightProvider.notifier).recordRound(roundResult(points: {'p1': 2, 'p2': 1}));
      }
      expect(container.read(partyNightProvider)!.isOver, isTrue);
      flow.startNow();
      flow.roundEnded();
      flow.next();
      await _pause();
      expect(surface.calls, isEmpty);
    });

    test('without taps a night that is over still shows Godot (unchanged)', () async {
      await open(withTaps: false);
      for (var i = 0; i < 5; i++) {
        container.read(partyNightProvider.notifier).recordRound(roundResult(points: {'p1': 2, 'p2': 1}));
      }
      expect(container.read(partyNightProvider)!.isOver, isTrue);
      flow.startNow();
      flow.roundEnded();
      flow.next();
      await _until(() => surface.port != null);
      expect(surface.calls, ['launch']);
    });

    test('without taps the final night (the stop committed) stays in 2D', () async {
      await open(withTaps: false);
      container.read(cityNightProvider)!.markStopDone(5);
      for (var i = 0; i < 5; i++) {
        container.read(partyNightProvider.notifier).recordRound(roundResult(points: {'p1': 2, 'p2': 1}));
      }
      flow.startNow();
      flow.roundEnded();
      flow.next();
      await _pause();
      expect(surface.calls, isEmpty);
    });
  });
}
