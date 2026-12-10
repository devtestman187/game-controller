import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart';
import 'package:protocol/protocol.dart';

import 'support/fake_game.dart';

/// A [ServerGameHost] whose clock the test moves: the press latch and the
/// session both read it, so no real time decides a result.
final class _ClockedHost extends ServerGameHost {
  _ClockedHost(super.server, this.clock) : super(latchClock: () => clock.ms);

  final _Ms clock;

  @override
  int get nowMs => clock.ms;
}

final class _Ms {
  int ms = 0;
}

/// A session with a real press latch and one paired phone, `phone-1`.
Future<({_ClockedHost host, _Ms clock, ControllerClient client, HostServer server})> _rig() async {
  final listener = InProcessListener();
  final server = HostServer(hostId: 'host-1', hostName: 'Test TV', appVersion: 'test', listeners: [listener]);
  await server.start();
  addTearDown(server.dispose);
  final clock = _Ms();
  final host = _ClockedHost(server, clock);
  addTearDown(host.dispose);
  final client = ControllerClient(
    identity: const ControllerIdentity(controllerId: 'phone-1', name: 'Phone', platform: 'test', appVersion: 'test'),
    connector: InProcessConnector(listener),
  );
  addTearDown(client.dispose);
  client.connect(
    HostAddress.local(hostId: 'host-1', name: 'Test TV'),
    code: server.pairingCode,
  );
  final deadline = DateTime.now().add(const Duration(seconds: 5));
  while (host.players.isEmpty) {
    if (DateTime.now().isAfter(deadline)) fail('the phone never paired');
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  return (host: host, clock: clock, client: client, server: server);
}

/// Sends a tap (press, then release) and returns once the host has both.
Future<void> _tap(ControllerClient client, HostServer server) async {
  var left = 2;
  final done = Completer<void>();
  final sub = server.messages.listen((m) {
    if (m.message is InputStateMessage && --left == 0) done.complete();
  });
  client
    ..sendInput({ControllerButton.a})
    ..sendInput({});
  await done.future.timeout(const Duration(seconds: 5));
  await sub.cancel();
}

/// One drawn frame of 20 ms: enough for a step, so the step reads the latch.
void _frame(GameSession session, _Ms clock, List<Duration> elapsed) {
  clock.ms += 20;
  elapsed.add(elapsed.last + const Duration(milliseconds: 20));
  session.advance(elapsed.last);
}

void main() {
  test('a tap received before a paused=false session was created is no press in its first frame', () async {
    final rig = await _rig();
    rig.clock.ms = 100;
    await _tap(rig.client, rig.server);

    rig.clock.ms = 200;
    final session = CounterSession(host: rig.host);
    addTearDown(session.dispose);
    final elapsed = [Duration.zero];
    _frame(session, rig.clock, elapsed);
    _frame(session, rig.clock, elapsed);

    expect(session.seen, isNotEmpty);
    expect(session.seen.first['phone-1'], isNot(contains(GamepadButton.a)));
  });

  test(
    'a session paused at creation and resumed with no beat, at a time past 0, drops a tap made before the resume',
    () async {
      final rig = await _rig();
      rig.clock.ms = 5000;
      final session = CounterSession(host: rig.host)..paused = true;
      addTearDown(session.dispose);
      final elapsed = [Duration.zero];

      rig.clock.ms = 5100;
      await _tap(rig.client, rig.server);

      // No beat and no pause menu: nothing raises the floor but the resume itself.
      rig.clock.ms = 5200;
      session.paused = false;
      _frame(session, rig.clock, elapsed);
      _frame(session, rig.clock, elapsed);

      expect(session.seen, isNotEmpty);
      expect(session.seen.first['phone-1'], isNot(contains(GamepadButton.a)));
    },
  );

  test('a beat that ended at T keeps a tap made at T+100 although the resume is applied at T+200', () async {
    final rig = await _rig();
    rig.clock.ms = 1000;
    final session = CounterSession(host: rig.host)..paused = true;
    addTearDown(session.dispose);
    final elapsed = [Duration.zero];

    // The beat's scheduled end, as the pause menu's beat reports it.
    rig.clock.ms = 4000;
    rig.host.setLatchFloor(4000);

    rig.clock.ms = 4100;
    await _tap(rig.client, rig.server);

    rig.clock.ms = 4200;
    session.paused = false;
    _frame(session, rig.clock, elapsed);
    _frame(session, rig.clock, elapsed);

    expect(session.seen, isNotEmpty);
    expect(session.seen.first['phone-1'], contains(GamepadButton.a));
  });
}
