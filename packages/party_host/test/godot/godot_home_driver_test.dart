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
  late int starts;
  late List<String> votes;
  late bool playsHere;

  /// The night's own timers (after, fire) the flow asked for, in order: a test fires one by hand to move its fake time on.
  late List<(Duration, void Function())> scheduled;

  setUp(() {
    scheduled = [];
    starts = 0;
    votes = [];
    playsHere = true;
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
        nightScheduleProvider.overrideWithValue((after, fire) {
          scheduled.add((after, fire));
          return _FakeTimer();
        }),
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
    // The screen's Start tap calls the flow's startNow first (night_between_games.dart startPicked); the test's tap does too.
    final taps = GodotTaps(
      start: () {
        starts++;
        container.read(nightFlowControllerProvider)!.startNow();
      },
      vote: votes.add,
      playsHere: () => playsHere,
    );
    container.read(
      Provider<void>((ref) => attachGodotHome(ref, home, waitTick: const Duration(milliseconds: 20), taps: taps)),
    );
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
    // The card titles as the phones and the 2D vote strip show them, written out by hand.
    const cardTitles = {
      'shapeRace:easy': 'Shapes Easy',
      'shapeRace:medium': 'Shapes Med',
      'shapeRace:hard': 'Shapes Hard',
      'arenaRace:playroom': 'Race Playroo',
      'arenaRace:block-castle': 'Race Block C',
      'arenaRace:toy-factory': 'Race Toy Fac',
      'bumperRound:pinball': 'Pinball',
      'bumperRound:block-castle': 'Block Castle',
      'bumperRound:toy-factory': 'Toy Factory',
      'bumperRound:spinning-tops': 'Spinning Top',
      'windUpRally:loop_a': 'Wind-Up',
    };
    expect(vote['options'], [for (final id in offered) cardTitles[id]], reason: 'the card titles, not the variant ids');
    for (final option in vote['options']! as List) {
      expect(option as String, isNot(contains(':')), reason: 'no internal id in the card text');
    }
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

  // City Rush timing as the app runs it (the phone night test acts on it): the scoreboard shows Godot for its 8 s with no
  // Start button, the stop then takes Godot away, and only the how-to card after the stop has the Start button.
  test(
    'scoreboard: Godot in front without Start; 8 s on the stop hides it; the how-to card after it has Start',
    () async {
      await toFirstScoreboard();
      expect(flow.flow.stage.name, 'scoreboard');
      expect(home.godotInFront, isTrue);
      expect(
        client.ofType('home').last.containsKey('startWords'),
        isFalse,
        reason: 'no Start button at the scoreboard',
      );
      final eight = scheduled.where((t) => t.$1 == const Duration(seconds: 8)).toList();
      expect(eight, hasLength(1), reason: 'the scoreboard waits 8 s before the stop');

      // Start from Godot at the scoreboard is ignored: the registered Start has nothing to run yet.
      client.socket.add(jsonEncode({'v': 1, 't': 'input', 'what': 'start'}));
      client.socket.add(jsonEncode({'v': 1, 't': 'input', 'what': 'vote', 'i': 0})); // sentinel, accepted
      await _until(() => votes.isNotEmpty);
      expect(starts, 0);
      expect(container.read(cityStopProvider), isNull, reason: 'the stop has not begun before the 8 s are over');

      eight.single.$2(); // the 8 s are over
      await _until(() => client.ofType('hide').length == 1);
      expect(container.read(cityStopProvider), isNotNull, reason: 'the stop runs now');
      expect(home.godotInFront, isFalse, reason: 'Godot is out of front while the stop runs');
      expect(flow.flow.stage.name, 'scoreboard');
      client.socket.add(jsonEncode({'v': 1, 't': 'input', 'what': 'start'}));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(starts, 0, reason: 'no Start while the stop runs');

      (container.read(cityStopProvider.notifier) as _HeldStop).gate!.complete();
      await _until(() => client.ofType('show').length == 2);
      expect(flow.flow.stage.name, 'howTo');
      expect(home.godotInFront, isTrue);
      // No game was recorded in this harness, so the next game is the first (the app's own would read "Start game 2").
      await _until(() => client.ofType('home').last['startWords'] == 'Start game 1');
      client.socket.add(jsonEncode({'v': 1, 't': 'input', 'what': 'start'}));
      await _until(() => starts == 1);
      expect(flow.flow.stage.name, 'round');
    },
  );

  test('the night ending sends bye once; an abandoned night does the same', () async {
    await toFirstScoreboard();
    container.read(partyNightProvider.notifier).end();
    await _until(() => client.ofType('bye').isNotEmpty);
    expect(client.ofType('bye'), hasLength(1));
    expect(home.godotInFront, isFalse);
  });

  group('input from Godot', () {
    void send(Map<String, Object?> body) => client.socket.add(jsonEncode({'v': 1, 't': 'input', ...body}));

    Future<void> toHowTo() async {
      await toFirstScoreboard();
      flow.next();
      await _until(() => client.ofType('hide').length == 1);
      (container.read(cityStopProvider.notifier) as _HeldStop).gate!.complete();
      await _until(() => client.ofType('show').length == 2);
      expect(flow.flow.stage.name, 'howTo');
    }

    List<String> offeredIds() => [for (final v in container.read(nightVoteProvider)!.offered) v.id];

    test('start at the how-to card does what the Start tap does: the round begins', () async {
      await toHowTo();
      send({'what': 'start'});
      await _until(() => starts == 1);
      expect(flow.flow.stage.name, 'round');
    });

    test('next at the how-to card is accepted the same way', () async {
      await toHowTo();
      send({'what': 'next'});
      await _until(() => starts == 1);
      expect(flow.flow.stage.name, 'round');
    });

    test('start and next while the scoreboard shows are ignored (no Start button there)', () async {
      await toFirstScoreboard();
      send({'what': 'start'});
      send({'what': 'next'});
      send({'what': 'vote', 'i': 0}); // a sentinel that is accepted, so the two above have been read
      await _until(() => votes.isNotEmpty);
      expect(starts, 0);
      expect(flow.flow.stage.name, 'scoreboard');
    });

    test('start is ignored while the stop runs, and after the round has begun', () async {
      await toFirstScoreboard();
      flow.next();
      await _until(() => client.ofType('hide').length == 1);
      send({'what': 'start'});
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(starts, 0, reason: 'the stop is on');
      (container.read(cityStopProvider.notifier) as _HeldStop).gate!.complete();
      await _until(() => client.ofType('show').length == 2);
      send({'what': 'start'});
      await _until(() => starts == 1);
      send({'what': 'start'});
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(starts, 1, reason: 'the round is in play, so the button is gone');
    });

    test('vote i for the host player while the vote is open reaches the vote tap with that card', () async {
      await toFirstScoreboard();
      final ids = offeredIds();
      expect(ids.length, greaterThan(1));
      send({'what': 'vote', 'i': 1});
      await _until(() => votes.isNotEmpty);
      expect(votes, [ids[1]]);
    });

    test('vote is ignored when i is out of range', () async {
      await toFirstScoreboard();
      final ids = offeredIds();
      send({'what': 'vote', 'i': ids.length});
      send({'what': 'vote', 'i': 99});
      send({'what': 'vote', 'i': 0}); // a sentinel that is accepted, so the two above have been read
      await _until(() => votes.isNotEmpty);
      expect(votes, [ids[0]]);
    });

    test('vote is ignored once the vote has closed', () async {
      await toFirstScoreboard();
      // Closes the vote for the next game, round 2 (round 1 has just been played).
      container.read(nightVoteProvider.notifier).takeResult(2);
      expect(container.read(nightVoteProvider)!.isOpen, isFalse);
      send({'what': 'vote', 'i': 0});
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(votes, isEmpty, reason: 'the vote is closed');
    });

    test('vote is ignored when the device does not play here', () async {
      await toFirstScoreboard();
      playsHere = false;
      send({'what': 'vote', 'i': 0});
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(votes, isEmpty);
      playsHere = true;
      send({'what': 'vote', 'i': 0});
      await _until(() => votes.length == 1);
    });

    test('vote at the how-to card is ignored (no vote is shown there)', () async {
      await toHowTo();
      send({'what': 'vote', 'i': 0});
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(votes, isEmpty);
    });

    test('malformed inputs are ignored and the feed keeps working', () async {
      await toHowTo();
      client.socket.add('not json');
      client.socket.add('{"v":1,"t":"input"}');
      client.socket.add('{"v":1,"t":"input","what":"vote","i":"x"}');
      send({'what': 'dance'});
      send({'what': 'vote'});
      send({'what': 'start'}); // sentinel
      await _until(() => starts == 1);
      expect(votes, isEmpty);
      expect(flow.flow.stage.name, 'round');
    });
  });

  test('no map home, no calls: a round in play never touches Godot', () async {
    flow.startNow();
    flow.roundEnded();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(surface.calls, isEmpty);
    expect(surface.port, isNull);
  });
}
