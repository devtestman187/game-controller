import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/godot/feed_codec.dart';
import 'package:party_host/src/night/night_vote.dart';
import 'package:party_host/src/night/vote_round.dart';

import '../support/night_harness.dart';
import 'systest_support.dart';

// Godot-host night (S-godot-night). The real host UI does not call enterHome/update/leaveHome yet, so this test calls
// GodotMapHome at the points where map home starts (before the round's vote) and ends (when the vote has settled and
// the round starts). The night itself (votes, points, timings) is the real 2D night's code.

const _ids = ['phone-1', 'phone-2', 'phone-3'];
const _points = {'phone-1': 3, 'phone-2': 2, 'phone-3': 1};
const _step = Duration(milliseconds: 500);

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

/// The fake Godot client over the real FeedServer, and the host's GodotMapHome, driven from the test.
final class _Godot {
  _Godot(this.tester) {
    home = GodotMapHome(surface: surface, timer: (after, onFire) => _FakeTimer(onFire));
  }

  final WidgetTester tester;
  final surface = _FakeSurface();
  late final GodotMapHome home;
  final frames = <Map<String, Object?>>[];
  WebSocket? _socket;

  static const _init = FeedInit(
    look: 'night',
    lightsPer: 2,
    headlights: false,
    players: [
      FeedPlayer(id: 'phone-1', name: 'Phone phone-1', color: 0xFFE53935, seat: 0),
      FeedPlayer(id: 'phone-2', name: 'Phone phone-2', color: 0xFF1E88E5, seat: 1),
      FeedPlayer(id: 'phone-3', name: 'Phone phone-3', color: 0xFF43A047, seat: 2),
    ],
  );

  List<Map<String, Object?>> ofType(String t) => [
    for (final f in frames)
      if (f['t'] == t) f,
  ];

  Future<void> _real(Future<void> Function() body) async {
    await tester.runAsync(body);
  }

  Future<void> _until(bool Function() test) => _real(() async {
    for (var i = 0; i < 400 && !test(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(test(), isTrue, reason: 'timed out waiting');
  });

  /// Map home starts: the first time this launches Godot and the fake client says hello and ready.
  Future<void> enter(String title) async {
    final shows = ofType('show').length;
    await _real(() => home.enterHome(init: _init, city: const {'tiles': 3}, title: title));
    if (home.isFallback) return;
    if (_socket == null) {
      await _real(() async {
        // ignore: close_sinks
        final socket = await WebSocket.connect('ws://127.0.0.1:${surface.port}/feed');
        _socket = socket;
        socket.listen((Object? data) {
          frames.add(jsonDecode(data! as String) as Map<String, Object?>);
        }, onError: (Object _) {});
        socket.add(jsonEncode(GodotHello(token: surface.token!).toJson()));
        socket.add(jsonEncode(const GodotReady().toJson()));
      });
    }
    await _until(() => ofType('show').length == shows + 1);
  }

  /// The vote or wait bar changed.
  Future<void> update({required List<String> options, required List<int> counts, required int leftMs}) async {
    final before = ofType('home').length;
    home.update(
      city: const {'tiles': 3},
      vote: FeedVote(options: options, counts: counts, leftMs: leftMs),
      wait: FeedWait(totalMs: voteDuration.inMilliseconds, leftMs: leftMs),
      title: 'Pick a road',
    );
    if (home.isFallback) return;
    await _until(() => ofType('home').length == before + 1);
  }

  /// Map home ends.
  Future<void> leave() async {
    final hides = ofType('hide').length;
    final fell = home.isFallback;
    home.leaveHome();
    if (!fell) await _until(() => ofType('hide').length == hides + 1);
  }

  /// The client dies (Godot killed).
  Future<void> kill() async {
    await _real(() async => _socket!.close());
    await _until(() => home.isFallback);
  }

  Future<void> end() => _real(() async {
    await home.endNight();
    await _socket?.close();
  });

  /// The bye frame reaches the fake client over the socket a moment after endNight returns: wait for it.
  Future<void> byeArrived() => _until(() => ofType('bye').isNotEmpty);
}

/// What one night produced, to compare between the 2D and the Godot night.
final class _Played {
  final closedAtMs = <int>[];
  final votes = <int>[];
  final byChance = <bool>[];
  final winners = <String>[];
  Map<String, int> totals = {};

  @override
  String toString() => '$closedAtMs $votes $byChance $winners $totals';
}

Future<_Played> _night(Systest t, {_Godot? godot, int killDuringRound = 0}) async {
  for (final id in _ids) {
    await t.addPhone(id);
  }
  t.container.read(partyNightProvider.notifier).start(length: NightLength.three, awards: threeAwards);
  final played = _Played();
  for (var round = 1; round <= 3; round++) {
    await godot?.enter('Pick a road');
    final run = t.container.read(nightVoteProvider.notifier).run(round);
    await t.until(
      () => t.phones.every((p) => p.offers.isNotEmpty && p.offers.last.round == round),
      why: () {
        final vote = t.container.read(nightVoteProvider);
        return 'asked for round $round of the ${godot == null ? '2D' : 'Godot'} night, the vote holds round '
            '${vote?.round}, ${vote?.offered.length} games, open: ${vote?.isOpen}';
      },
    );
    final offered = t.container.read(nightVoteProvider)!.offered;
    final options = [for (final v in offered) v.id];
    expect(t.container.read(nightVoteProvider)!.isOpen, isTrue);
    var cast = 0;
    for (final p in t.phones) {
      p.vote(0);
      cast++;
      await t.settle();
      await godot?.update(options: options, counts: [cast, ...List.filled(options.length - 1, 0)], leftMs: 5000);
    }
    var elapsedMs = 0;
    while (t.container.read(nightVoteProvider)!.isOpen) {
      if (elapsedMs > 12000) fail('the vote did not close');
      await t.elapse(_step);
      elapsedMs += _step.inMilliseconds;
      if (godot != null && round == killDuringRound && elapsedMs == 1500) await godot.kill();
      final left = (voteDuration.inMilliseconds - elapsedMs).clamp(0, 1 << 30);
      await godot?.update(options: options, counts: [3, ...List.filled(options.length - 1, 0)], leftMs: left);
    }
    await run;
    final result = t.container.read(nightVoteProvider)!.result!;
    played.closedAtMs.add(elapsedMs);
    played.votes.add(result.votes);
    played.byChance.add(result.byChance);
    played.winners.add(result.variant.id);
    await godot?.leave();
    t.recordRound(_points);
    expect(t.container.read(partyNightProvider)!.round, round);
  }
  final done = t.container.read(partyNightProvider)!;
  expect(done.isOver, isTrue);
  played.totals = Map.of(done.totals);
  t.container.read(partyNightProvider.notifier).end();
  return played;
}

void main() {
  systestWidgets('a Godot-host night gives the same votes, points and timings as the 2D night', (tester) async {
    final plain = await _night(await openSystest(tester));

    final godot = _Godot(tester);
    final played = await _night(await openSystest(tester), godot: godot);

    expect(plain.totals, {'phone-1': 9, 'phone-2': 6, 'phone-3': 3});
    expect(played.totals, plain.totals);
    expect(played.closedAtMs, plain.closedAtMs);
    expect(played.votes, [3, 3, 3]);
    expect(played.votes, plain.votes);
    expect(played.byChance, [false, false, false]);
    expect(played.winners, plain.winners);
    for (final ms in played.closedAtMs) {
      expect(ms, lessThanOrEqualTo(voteDuration.inMilliseconds + 1000), reason: 'the vote closes on its 5 s timer');
    }

    // The feed: one init and one launch for the whole night; show and hide once per map home, in night order.
    expect(godot.surface.calls, [
      'launch', 'front', 'back', 'front', 'back', 'front', 'back', //
    ]);
    expect(godot.ofType('init'), hasLength(1));
    expect(godot.ofType('show'), hasLength(3));
    expect(godot.ofType('hide'), hasLength(3));
    final order = [
      for (final f in godot.frames)
        if (f['t'] == 'init' || f['t'] == 'show' || f['t'] == 'hide') f['t'],
    ];
    expect(order, ['init', 'show', 'hide', 'show', 'hide', 'show', 'hide']);
    expect(godot.home.isFallback, isFalse);

    // Votes stream live: the first round's counts go 1, 2, 3 and never go down; the wait bar runs down to zero.
    final homes = godot.ofType('home');
    final firstCounts = [
      for (final h in homes.take(5))
        if (h['vote'] != null) ((h['vote']! as Map)['counts']! as List).first,
    ];
    expect(firstCounts.take(3), [1, 2, 3]);
    final lefts = [
      for (final h in homes.take(15))
        if (h['wait'] != null) (h['wait']! as Map)['leftMs']! as int,
    ];
    expect(lefts.last, 0);
    for (var i = 1; i < lefts.length; i++) {
      expect(lefts[i], lessThanOrEqualTo(lefts[i - 1]));
    }
    final seqs = [for (final h in homes) h['seq']! as int];
    for (var i = 1; i < seqs.length; i++) {
      expect(seqs[i], greaterThan(seqs[i - 1]));
    }

    await godot.end();
    await godot.byeArrived();
    expect(godot.ofType('bye'), hasLength(1));
  });

  systestWidgets('killing the Godot client mid-vote falls back to 2D and the night does not stall', (tester) async {
    final plain = await _night(await openSystest(tester));

    final godot = _Godot(tester);
    final played = await _night(await openSystest(tester), godot: godot, killDuringRound: 2);

    expect(godot.home.isFallback, isTrue);
    expect(played.totals, {'phone-1': 9, 'phone-2': 6, 'phone-3': 3});
    expect(played.closedAtMs, plain.closedAtMs, reason: 'the killed round closed on the same timer, with no stall');
    expect(played.votes, plain.votes);
    expect(played.winners, plain.winners);
    // Round 1 was in Godot; round 2 lost it mid-vote (back, finish); round 3 made no call to Godot at all.
    expect(godot.surface.calls, ['launch', 'front', 'back', 'front', 'back', 'finish']);
    expect(godot.ofType('show'), hasLength(2));
    expect(godot.ofType('hide'), hasLength(1), reason: 'the hide of round 2 never went out: the feed was gone');
    await godot.end();
  });
}
