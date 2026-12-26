import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:connection/connection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/stop_controller.dart';
import 'package:party_host/src/godot/feed_codec.dart';
import 'package:party_host/src/godot/godot_home_driver.dart' show systemCalmProvider;
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_pick_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/night_vote.dart';
import 'package:party_host/src/ui/map_home_words.dart';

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
  Future<void> park() async => calls.add('park');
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

  /// Closes with the counts the test set: one outcome per card that has votes, so the settled result follows them.
  @override
  Map<String, ChoiceOutcome> closeNow() {
    final outcomes = {
      for (final (i, e) in counts.entries.indexed)
        'voter$i': ChoiceOutcome(cardId: e.key, count: e.value, byDefault: false),
    };
    if (!_done.isCompleted) _done.complete(outcomes);
    return outcomes;
  }

  @override
  void dispose() {
    unawaited(_picks.close());
  }
}

final class _FixedSettings extends NightSettingsNotifier {
  @override
  NightSettings build() => NightSettings(length: NightLength.five, cityRush: true, picker: _picker);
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

/// Who picks the next game: the vote, unless a group lets the host pick (no vote's state on screen).
NightPicker _picker = NightPicker.vote;

/// True while a group runs the TV (the driver has no taps); false is a hosting phone or tablet.
bool _tv = false;

/// True while a group lets the look follow the night (no look given to the driver); false passes [_explicitLook].
bool _follow = false;
String _explicitLook = 'night';
bool _calm = false;
bool _life = true;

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
    _calm = false;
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
        lookClockProvider.overrideWithValue(() => DateTime(2026, 6, 1, 12)),
        cityStopProvider.overrideWith(_HeldStop.new),
        cityStopRoundsProvider.overrideWithValue(null),
        cityLifeProvider.overrideWith((ref) => _life),
        systemCalmProvider.overrideWithValue(() => _calm),
      ],
    );
    addTearDown(container.dispose);
    addTearDown(() => home.endNight());
    // On a hosting phone or tablet the first player plays on the host's own screen.
    (container.read(gamePlayersProvider.notifier) as TestRoster).put([
      GamePlayer(id: 'p1', number: 1, local: !_tv),
      nightPlayer('p2', 2, 'Ada'),
    ]);
    // The screen's Start tap calls the flow's startNow first (night_between_games.dart startPicked); the test's tap does too.
    final taps = _tv
        ? null
        : GodotTaps(
            start: () {
              starts++;
              container.read(nightFlowControllerProvider)!.startNow();
            },
            vote: votes.add,
            playsHere: () => playsHere,
          );
    container.read(
      Provider<void>(
        (ref) => _follow
            ? attachGodotHome(ref, home, waitTick: const Duration(milliseconds: 20), taps: taps)
            : attachGodotHome(ref, home, waitTick: const Duration(milliseconds: 20), look: _explicitLook, taps: taps),
      ),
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

  /// The rest of toFirstScoreboard, for a round ended by endRoundInAppOrder: the first map home's Godot connects and shows.
  Future<void> connectToScoreboard() async {
    await _until(() => surface.port != null);
    await client.connect(surface);
    await _until(() => client.ofType('show').isNotEmpty);
  }

  /// The round in play ends the way the app's Next does (game_screen.dart _next): the round ends, the flow moves on, then the record.
  void endRoundInAppOrder() {
    flow.roundEnded();
    flow.next();
    container.read(partyNightProvider.notifier).recordRound(roundResult(points: {'p1': 2, 'p2': 1}, winners: {'p1'}));
  }

  /// From a scoreboard to the next round's start: the gap's stop runs (held until the test lets it go), then the how-to card's Start.
  Future<void> startNextGame() async {
    final stop = container.read(cityStopProvider.notifier) as _HeldStop;
    flow.next();
    await _until(() => stop.gate != null && !stop.gate!.isCompleted);
    stop.gate!.complete();
    await _until(() => flow.flow.stage.name == 'howTo');
    flow.startNow();
    await _until(() => flow.flow.stage.name == 'round');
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

  // What the 2D map home says between games (batch godot-match 3): every field is written out by hand here, from the
  // rules (five games, 6 tiles to a road, first place 5 Bolts, second 3, no double points before game 5).
  void playGames(int games) {
    for (var i = 0; i < games; i++) {
      container.read(partyNightProvider.notifier).recordRound(roundResult(points: {'p1': 2, 'p2': 1}, winners: {'p1'}));
    }
    final city = container.read(cityNightProvider)!;
    city.moveToken('p1', 4);
    city.moveToken('p2', 3);
  }

  Future<void> toHowToCard() async {
    await toFirstScoreboard();
    flow.next();
    await _until(() => client.ofType('hide').length == 1);
    (container.read(cityStopProvider.notifier) as _HeldStop).gate!.complete();
    await _until(() => client.ofType('show').length == 2);
    expect(flow.flow.stage.name, 'howTo');
  }

  Map<String, Object?> lastHome() => client.ofType('home').last;

  const standingsAfterFour = [
    {'id': 'p1', 'rank': 1, 'toGo': 1, 'bolts': 20},
    {'id': 'p2', 'rank': 2, 'toGo': 2, 'bolts': 12},
  ];

  group('home fields on the TV', () {
    setUpAll(() => _tv = true);
    tearDownAll(() => _tv = false);

    test('the last scoreboard: the title, the last-game line and bolt, the standings, the structures', () async {
      playGames(4);
      await toFirstScoreboard();
      final home = lastHome();
      expect(home['title'], 'After game 4 of 5');
      expect(home['line'], 'Last game!');
      expect(home['lastGame'], isTrue);
      expect(home['standings'], standingsAfterFour);
      expect((home['structures']! as List).length, 4);
      expect((home['structures']! as List).first, containsPair('id', 'p1'));
      expect((home['structures']! as List).first, containsPair('kind', 'trophyKiosk'));
      final first = container.read(cityNightProvider)!.structures.first.cell;
      expect((home['structures']! as List).first, containsPair('gx', first.gx));
      expect((home['structures']! as List).first, containsPair('gy', first.gy));
      for (final absent in ['lastRound', 'me', 'next', 'bridge', 'startWords', 'voteHere']) {
        expect(home.containsKey(absent), isFalse, reason: '$absent is not sent here');
      }
      expect(client.ofType('init').single['districts'], {
        'cog-hill': 'Cog Hill',
        'candy-harbour': 'Candy Harbor',
        'lantern-ridge': 'Lantern Ridge',
        'pepper-park': 'Pepper Park',
      });
    });

    test('an earlier scoreboard says who leads, and has no bolt', () async {
      playGames(2);
      await toFirstScoreboard();
      final home = lastHome();
      expect(home['title'], 'After game 2 of 5');
      expect(home['line'], 'Closest to the Plaza leads');
      expect(home.containsKey('lastGame'), isFalse);
      expect(home.containsKey('structures'), isTrue);
    });

    test('players level on both numbers share a rank, in the roster order', () async {
      await toFirstScoreboard();
      final home = lastHome();
      expect(home['title'], 'After game 0 of 5');
      expect(home['standings'], [
        {'id': 'p1', 'rank': 1, 'toGo': 5, 'bolts': 0},
        {'id': 'p2', 'rank': 1, 'toGo': 5, 'bolts': 0},
      ]);
      expect(home.containsKey('structures'), isFalse, reason: 'none stand yet');
    });

    test('the bridge tag shows only for an open gate, with the gate words', () async {
      final city = container.read(cityNightProvider)!;
      city.board.placeGate(Gate(roadId: city.tokenOf('p1')!.roadId, tileIndex: 2, kind: GateKind.brokenBridge));
      await toFirstScoreboard();
      expect(lastHome().containsKey('bridge'), isFalse, reason: 'a closed gate has no tag in 2D');
      city.board.openGate();
      container.read(cityNightProvider.notifier).commit();
      await _until(() => lastHome().containsKey('bridge'));
      expect(lastHome()['bridge'], {'open': true, 'words': 'Bridge open'});
    });

    test('the how-to card names the next game with no countdown words; a pick changes the line', () async {
      playGames(4);
      await toHowToCard();
      var home = lastHome();
      expect(home['next'], {'round': 'Game 5', 'text': 'Next: the vote winner'});
      expect(home['line'], 'Last game!', reason: 'the vote is still on the screen state, as in 2D');
      expect(home.containsKey('lastRound'), isFalse, reason: 'no chip while the vote state is there');
      expect(home.containsKey('startWords'), isFalse);
      container.read(nightPickProvider.notifier).pickFor(5);
      await _until(() => (lastHome()['next']! as Map)['text'] != 'Next: the vote winner');
      home = lastHome();
      expect([
        'Next: Shape Race',
        'Next: Bumper Round',
        'Next: Wind-Up Rally',
      ], contains((home['next']! as Map)['text']));
      expect((home['next']! as Map)['round'], 'Game 5');
      expect((home['next']! as Map).containsKey('startsIn'), isFalse);
    });

    test('the final map title is Final scores (the TV stays 2D there, so the driver sends no frame to read)', () {
      expect(mapHomeTitle(isFinal: true, game: 5, games: 5), 'Final scores');
    });

    test(
      'the vote strip while the vote is open: the call to vote, 5 seconds, the offered games joined by " or "',
      () async {
        await toFirstScoreboard();
        final options = (lastHome()['vote']! as Map)['options']! as List;
        expect(options.length, greaterThan(1), reason: 'a join needs two games or more');
        expect(lastHome()['voteStrip'], {
          'words': 'Vote on your phones!',
          'seconds': '5 s',
          'games': options.join(' or '),
        });
      },
    );

    test('the vote strip settled by votes: the winner with "wins!", sent when the vote closes', () async {
      await toFirstScoreboard();
      final options = (lastHome()['vote']! as Map)['options']! as List;
      final first = container.read(nightVoteProvider)!.offered.first.id;
      handle.setCounts({first: 2});
      expect(container.read(nightVoteProvider.notifier).takeResult(2), isNotNull, reason: 'round 2 closes');
      await _until(() => lastHome()['voteStrip'] is Map && (lastHome()['voteStrip']! as Map).containsKey('result'));
      expect(lastHome()['voteStrip'], {'result': '${options.first} wins!'});
    });

    test('the vote strip settled by luck (no votes): one of the offered games with "by luck!"', () async {
      await toFirstScoreboard();
      final options = (lastHome()['vote']! as Map)['options']! as List;
      expect(container.read(nightVoteProvider.notifier).takeResult(2), isNotNull, reason: 'round 2 closes');
      await _until(() => lastHome()['voteStrip'] is Map && (lastHome()['voteStrip']! as Map).containsKey('result'));
      expect(container.read(nightVoteProvider)!.result!.byChance, isTrue, reason: 'no votes, so the choice is by luck');
      expect([for (final o in options) '$o by luck!'], contains((lastHome()['voteStrip']! as Map)['result']));
    });

    test('the how-to card has no vote strip (no vote is shown there)', () async {
      playGames(4);
      await toHowToCard();
      expect(lastHome().containsKey('voteStrip'), isFalse, reason: 'the how-to card shows the Next card, not a vote');
    });
  });

  group('the last-game chip words on the TV, no vote', () {
    setUpAll(() {
      _tv = true;
      _picker = NightPicker.director;
    });
    tearDownAll(() {
      _tv = false;
      _picker = NightPicker.vote;
    });

    test('the next game is the last: the banner words are sent', () async {
      playGames(4);
      await toFirstScoreboard();
      expect(lastHome()['lastRound'], 'Last game!');
      expect(lastHome().containsKey('lastGame'), isFalse, reason: 'no vote, so the header has no bolt line');
    });

    test('the next game is not the last: no words', () async {
      playGames(2);
      await toFirstScoreboard();
      expect(lastHome().containsKey('lastRound'), isFalse);
    });
  });

  group('home fields on a hosting phone', () {
    test('the scoreboard: no line or bolt, the standings and the own Bolts words', () async {
      playGames(4);
      await toFirstScoreboard();
      final home = lastHome();
      expect(home['title'], 'After game 4 of 5');
      expect(home['standings'], standingsAfterFour);
      expect(home['me'], {'id': 'p1', 'words': '20 Bolts'});
      for (final absent in ['line', 'lastGame', 'lastRound', 'next', 'bridge', 'voteStrip']) {
        expect(home.containsKey(absent), isFalse, reason: '$absent is for the TV or the how-to card');
      }
    });

    test('a single Bolt reads "1 Bolt", as the rail does', () async {
      container.read(cityNightProvider)!.saveBolts('p1');
      container.read(cityNightProvider)!.spend('p1', 1);
      await toFirstScoreboard();
      expect(lastHome()['me'], {'id': 'p1', 'words': '1 Bolt'});
    });

    test('the how-to card: the next game, and the seconds counting down as the card does', () async {
      playGames(4);
      await toHowToCard();
      expect(lastHome()['next'], {'round': 'Game 5', 'text': 'Next: the vote winner', 'startsIn': 'Starts in 6 s'});
      expect(lastHome()['startWords'], 'Start game 5');
      expect(lastHome()['me'], {'id': 'p1', 'words': '20 Bolts'});
      await _until(() => (lastHome()['next']! as Map)['startsIn'] == 'Starts in 5 s');
    });
  });

  group('a hosting phone after its games', () {
    test('the scoreboard before the last game still shows 3D', () async {
      flow.startNow();
      endRoundInAppOrder();
      await connectToScoreboard();
      for (var game = 2; game <= 4; game++) {
        await startNextGame();
        endRoundInAppOrder();
      }
      expect(flow.flow.stage.name, 'scoreboard');
      await _until(() => surface.calls.last == 'front');
      // Not "the last frame is show": the next home frame can come right behind it, before this looks again.
      await _until(() => client.order.lastIndexOf('show') > client.order.lastIndexOf('hide'));
      expect(flow.flow.isLastRound, isFalse, reason: 'round 4 of 5 is not the last game');
    });

    test('the last game: its scoreboard does not flash 3D, recorded or not', () async {
      flow.startNow();
      endRoundInAppOrder();
      await connectToScoreboard();
      for (var game = 2; game <= 4; game++) {
        await startNextGame();
        endRoundInAppOrder();
      }
      await _until(() => surface.calls.last == 'front');
      await startNextGame();
      final frontsBefore = surface.calls.where((c) => c == 'front').length;
      final showsBefore = client.ofType('show').length;
      expect(flow.flow.isLastRound, isTrue);
      flow.roundEnded();
      flow.next();
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(
        surface.calls.where((c) => c == 'front').length,
        frontsBefore,
        reason: 'the last scoreboard, not yet recorded, must not bring 3D up',
      );
      expect(client.ofType('show').length, showsBefore, reason: 'and no show frame for it');
      container.read(partyNightProvider.notifier).recordRound(roundResult(points: {'p1': 2, 'p2': 1}, winners: {'p1'}));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(surface.calls.where((c) => c == 'front').length, frontsBefore);
      expect(client.ofType('show').length, showsBefore);
    });
  });

  group('the init follows the night', () {
    setUpAll(() => _follow = true);
    tearDownAll(() {
      _follow = false;
      _explicitLook = 'night';
    });

    String lookOfLastInit() => client.ofType('init').last['look']! as String;

    test('a phone that joins late is in the init Godot gets, before the home that shows the token', () async {
      await toFirstScoreboard();
      expect(client.ofType('init'), hasLength(1));
      (container.read(gamePlayersProvider.notifier) as TestRoster).put([
        GamePlayer(id: 'p1', number: 1, local: !_tv),
        nightPlayer('p2', 2, 'Ada'),
        nightPlayer('p3', 3, 'Cy'),
      ]);
      expect(container.read(cityNightProvider.notifier).lateJoin('p3'), isTrue);
      await _until(() => client.ofType('init').length == 2);
      final players = client.ofType('init').last['players']! as List;
      expect([for (final p in players) (p as Map)['name']], ['P1', 'Ada', 'Cy']);
      expect([for (final p in players) (p as Map)['seat']], [0, 1, 2]);
      expect((players.last as Map)['color'], isA<int>());
      expect((players.last as Map)['id'], 'p3');
      final order = client.order;
      final at = order.lastIndexOf('init');
      await _until(() => client.order.length > at + 1);
      expect(client.order[at + 1], 'home', reason: 'the init comes right before the home that carries the new token');
      expect(
        (client.frames[at + 1]['city']! as Map).toString(),
        contains('p3'),
        reason: 'that home shows the late joiner',
      );
    });

    test('nothing changed: no second init over a whole visit with live updates', () async {
      await toFirstScoreboard();
      handle.setCounts({container.read(nightVoteProvider)!.offered.first.id: 1});
      await _until(() => client.ofType('home').length >= 2);
      expect(client.ofType('init'), hasLength(1));
    });

    test('a player who drops out keeps the name, color and seat the roster gave them', () async {
      flow.startNow();
      endRoundInAppOrder();
      await connectToScoreboard();
      Map<String, Object?> playerOf(Map<String, Object?> init, String id) =>
          (init['players']! as List).cast<Map<String, Object?>>().singleWhere((p) => p['id'] == id);
      final before = playerOf(client.ofType('init').single, 'p2');
      (container.read(gamePlayersProvider.notifier) as TestRoster).put([GamePlayer(id: 'p1', number: 1, local: !_tv)]);
      // Give the driver its sync; a new init may or may not follow, and the last one Godot got must still list p2.
      await Future<void>.delayed(const Duration(milliseconds: 100));
      final init = client.ofType('init').last;
      expect([for (final p in init['players']! as List) (p as Map)['name']], ['P1', 'Ada']);
      final after = playerOf(init, 'p2');
      expect(after['name'], 'Ada');
      expect(after['color'], before['color']);
      expect(after['seat'], 1);
    });

    test('a saved night with nobody back yet: the init still lists every token\'s player', () async {
      final roster = container.read(gamePlayersProvider.notifier) as TestRoster;
      final colors = {for (final p in container.read(gamePlayersProvider)) p.id: p.color};
      roster.put([]);
      await toFirstScoreboard();
      final players = client.ofType('init').single['players']! as List;
      expect([for (final p in players) (p as Map)['name']], ['P1', 'Ada']);
      expect([for (final p in players) (p as Map)['seat']], [0, 1]);
      expect([for (final p in players) (p as Map)['color']], [colors['p1'], colors['p2']]);
    });

    test('Mix alternates over three games: Day, Night, Day', () async {
      // The clock is fixed at noon in setUp, so game 0 is a day board (Auto look).
      final looks = <String>[];
      await toFirstScoreboard();
      looks.add(lookOfLastInit());
      container.read(partyNightProvider.notifier).recordRound(roundResult(points: {'p1': 2, 'p2': 1}, winners: {'p1'}));
      await _until(() => client.ofType('init').length == 2);
      looks.add(lookOfLastInit());
      container.read(partyNightProvider.notifier).recordRound(roundResult(points: {'p1': 2, 'p2': 1}, winners: {'p1'}));
      await _until(() => client.ofType('init').length == 3);
      looks.add(lookOfLastInit());
      expect(looks, ['day', 'night', 'day']);
    });

    test('Day and Night settings hold for every game', () async {
      container.read(lookSettingsProvider.notifier).setMapTime(MapTime.day);
      await toFirstScoreboard();
      expect(lookOfLastInit(), 'day');
      container.read(lookSettingsProvider.notifier).setMapTime(MapTime.night);
      container.read(partyNightProvider.notifier).recordRound(roundResult(points: {'p1': 2, 'p2': 1}, winners: {'p1'}));
      await _until(() => client.ofType('init').length == 2);
      expect(lookOfLastInit(), 'night');
    });
  });

  group('the still flag follows the 2D map', () {
    bool stillOfLastInit() => client.ofType('init').last['still'] == true;

    test('Effects on, the system not asking for calm, life on: no still key', () async {
      await toFirstScoreboard();
      expect(client.ofType('init').single.containsKey('still'), isFalse);
    });

    test('the system asks for calm: still is true in the first init', () async {
      _calm = true;
      await toFirstScoreboard();
      expect(client.ofType('init').single['still'], isTrue);
    });

    test('Effects off: still is true in the first init', () async {
      container.read(lookSettingsProvider.notifier).setEffects(false);
      await toFirstScoreboard();
      expect(client.ofType('init').single['still'], isTrue);
    });

    test('Effects turned off mid-night: a new init with still reaches Godot before the next home', () async {
      await toFirstScoreboard();
      expect(stillOfLastInit(), isFalse);
      container.read(lookSettingsProvider.notifier).setEffects(false);
      await _until(() => client.ofType('init').length == 2);
      expect(stillOfLastInit(), isTrue);
      await _until(() => client.order.last == 'home');
    });

    test('the system asks for calm mid-night: the next round picks it up in the init', () async {
      await toFirstScoreboard();
      _calm = true;
      container.read(partyNightProvider.notifier).recordRound(roundResult(points: {'p1': 2, 'p2': 1}, winners: {'p1'}));
      await _until(() => client.ofType('init').length == 2);
      expect(stillOfLastInit(), isTrue);
    });

    group('the life switch off', () {
      setUpAll(() => _life = false);
      tearDownAll(() => _life = true);

      test('no map life means the 2D map stands still: still is true', () async {
        await toFirstScoreboard();
        expect(client.ofType('init').single['still'], isTrue);
      });
    });
  });

  group('an explicit look wins over the night', () {
    setUpAll(() => _explicitLook = 'day');
    tearDownAll(() => _explicitLook = 'night');

    test('look day stays day when the night setting says Night', () async {
      container.read(lookSettingsProvider.notifier).setMapTime(MapTime.night);
      await toFirstScoreboard();
      expect(client.ofType('init').single['look'], 'day');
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
