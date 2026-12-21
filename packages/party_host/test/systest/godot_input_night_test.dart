import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/godot/feed_codec.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_pick_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/night_vote.dart';
import 'package:protocol/protocol.dart';

import 'city_rig.dart';
import 'systest_support.dart';

// S-godot-input (docs/test/system-test-plan.md): the host phone's own vote and Start arrive as `input` from a fake feed
// client over the real feed server, and the night ends in the same state as with 2D taps.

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

/// The fake Godot: a socket client of the real feed server.
final class _Godot {
  _Godot(this.tester);
  final WidgetTester tester;
  final surface = _FakeSurface();
  final frames = <Map<String, Object?>>[];
  late final GodotMapHome home = GodotMapHome(surface: surface, timer: (after, onFire) => _FakeTimer());
  WebSocket? socket;

  List<Map<String, Object?>> ofType(String t) => [
    for (final f in frames)
      if (f['t'] == t) f,
  ];

  Future<void> real(bool Function() test) async {
    await tester.runAsync(() async {
      for (var i = 0; i < 500 && !test(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    expect(test(), isTrue, reason: 'timed out waiting');
  }

  Future<void> connect() async {
    await real(() => surface.port != null);
    await tester.runAsync(() async {
      // ignore: close_sinks
      final s = await WebSocket.connect('ws://127.0.0.1:${surface.port}/feed');
      socket = s;
      s.listen((Object? data) {
        frames.add(jsonDecode(data! as String) as Map<String, Object?>);
      }, onError: (Object _) {});
      s.add(jsonEncode(GodotHello(token: surface.token!).toJson()));
      s.add(jsonEncode(const GodotReady().toJson()));
    });
  }

  void send(Map<String, Object?> body) => socket!.add(jsonEncode({'v': 1, 't': 'input', ...body}));

  Future<void> end() => tester.runAsync(() async {
    await home.endNight();
    await socket?.close();
  });
}

const _points = {'phone-1': 3, 'phone-2': 2, 'phone-3': 1};

/// Plays the night to round 2's how-to card and starts it. With [godot] the host phone (`phone-3`) votes and the night
/// starts by `input`; without, by the phone's own vote and the flow's Start now. Returns what the night ended with.
Future<String> _night(WidgetTester tester, {_Godot? godot}) async {
  final rig = await CityRig.open(tester, remotePhones: 3, localPlayer: false, picker: NightPicker.vote);
  try {
    final container = rig.container;
    final flow = container.read(nightFlowControllerProvider)!;
    final registry = container.read(godotStartRegistryProvider);
    final host = rig.t.phones[2];
    if (godot != null) {
      final taps = GodotTaps(
        start: registry.run,
        vote: (id) => host.voteCard(host.offers.last, id),
        myPick: () => null,
      );
      container.read(
        Provider<void>(
          (ref) => attachGodotHome(ref, godot.home, waitTick: const Duration(milliseconds: 200), taps: taps),
        ),
      );
      registry.register(flow.startNow);
    }
    final received = <String>{};
    final sub = rig.t.server.messages.listen((m) {
      if (m.message is ChoicePickMessage) received.add(m.controllerId);
    });
    // Round 1 is played out as the rig's `play` does it, up to the scoreboard; the step that reaches the scoreboard runs
    // in the real zone, so the feed server the driver starts there answers the fake client's socket (a server made in
    // the test's fake zone never would).
    flow.startNow();
    container.read(partyNightProvider.notifier).recordRound(rig.solo(_points));
    flow.roundEnded();
    await tester.runAsync(() async => flow.next());
    expect(flow.flow.stage, NightStage.scoreboard);
    final run = container.read(nightVoteProvider.notifier).run(2);
    await rig.t.until(() => rig.t.phones.every((p) => p.offers.isNotEmpty && p.offers.last.round == 2));
    rig.t.phones[0].vote(1);
    rig.t.phones[1].vote(1);
    if (godot == null) {
      host.vote(0);
    } else {
      await godot.connect();
      await godot.real(() => godot.ofType('show').isNotEmpty);
      expect(godot.ofType('home').last['voteHere'], isTrue);
      expect(godot.ofType('home').last.containsKey('startWords'), isFalse);
      godot.send({'what': 'vote', 'i': 0});
    }
    await rig.t.until(() => received.length == 3, limit: const Duration(seconds: 2));
    if (godot != null) {
      godot.send({'what': 'leave'});
      await godot.real(() => !godot.home.godotInFront);
      expect(godot.surface.calls, ['launch', 'front', 'back']);
    }
    flow.next();
    await rig.t.until(() => container.read(cityStopProvider) != null);
    await rig.finishStop(1);
    await rig.t.until(() => flow.flow.stage == NightStage.howTo);
    if (godot == null) {
      flow.startNow();
    } else {
      await godot.real(() => godot.ofType('show').length == 2);
      expect(godot.home.godotInFront, isTrue, reason: 'the next map home is 3D again');
      expect(godot.surface.calls, ['launch', 'front', 'back', 'front']);
      await godot.real(() => godot.ofType('home').last['startWords'] != null);
      expect(godot.ofType('home').last['startWords'], 'Start game 2');
      godot.send({'what': 'start'});
    }
    await rig.t.until(() => flow.flow.stage == NightStage.round);
    final result = container.read(nightVoteProvider.notifier).takeResult(2)!;
    final pick = container.read(nightPickProvider.notifier).pickFor(2)!;
    final offered = container.read(nightVoteProvider)!.offered;
    expect(result.variant.id, offered[1].id);
    expect(pick.variant.id, offered[1].id);
    // The vote's own 5 s timer runs on the fake clock: move it on until the run ends, so nothing outlives the night.
    var ran = false;
    unawaited(run.then((_) => ran = true));
    await rig.t.until(() => ran);
    unawaited(sub.cancel());
    return 'stage=${flow.flow.stage.name} round=${flow.flow.round} votes=${result.votes} chance=${result.byChance} '
        'nightRound=${container.read(partyNightProvider)!.round} totals=${container.read(partyNightProvider)!.totals}';
  } finally {
    await godot?.end();
    await rig.t.close();
  }
}

void main() {
  systestWidgets('S-godot-input: the host phone vote and Start by input end the night as 2D taps do', (tester) async {
    final plain = await _night(tester);
    final viaGodot = await _night(tester, godot: _Godot(tester));
    expect(plain, 'stage=round round=2 votes=2 chance=false nightRound=1 totals={phone-1: 3, phone-2: 2, phone-3: 1}');
    expect(viaGodot, plain);
  });
}
