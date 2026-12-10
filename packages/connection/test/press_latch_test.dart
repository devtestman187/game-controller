import 'dart:async';

import 'package:connection/connection.dart';
import 'package:protocol/protocol.dart';
import 'package:test/test.dart';

import 'helpers.dart';

/// The press latch of [ServerGameHost]: a tap stays until a frame has read it
/// and minPressMs has passed, on a test clock, so no timing decides a result.
void main() {
  const t = TestTransport.inProcess;
  const phone = 'phone-1';

  late int clock;
  late HostServer server;
  late ServerGameHost host;
  late ControllerClient client;

  setUp(() async {
    clock = 0;
    server = await startHost(t);
    host = ServerGameHost(server, latchClock: () => clock);
    addTearDown(host.dispose);
    client = newClient(t);
    client.connect(addressOf(server, t), code: server.pairingCode);
    await clientStatus(client, ClientStatus.connected);
    await hostUntil(server, (h) => h.connected.isNotEmpty);
  });

  /// Sends [steps] in order and returns once the host has passed them all on.
  Future<void> send(List<Set<ControllerButton>> steps) async {
    var left = steps.length;
    final done = Completer<void>();
    final sub = server.messages.listen((m) {
      if (m.message is InputStateMessage && --left == 0) done.complete();
    });
    steps.forEach(client.sendInput);
    await done.future.timeout(const Duration(seconds: 5));
    await sub.cancel();
  }

  bool aDown() => host.gamepad(phone).pressed(GamepadButton.a);

  test('a tap whose frame read comes over 50 ms later is seen once', () async {
    await send([
      {ControllerButton.a},
      {},
    ]);
    // Press and release are both in; the latest input holds nothing.
    expect(server.snapshot.connected.single.input!.buttons, isEmpty);

    clock = 200;
    expect(aDown(), isTrue, reason: 'the first frame read after the stall sees the tap');
    clock = 250;
    expect(aDown(), isFalse, reason: 'a frame 50 ms after the first read does not see it again');
  });

  test('a second reader still sees a tap the first reader read', () async {
    await send([
      {ControllerButton.a},
      {},
    ]);

    clock = 60;
    expect(aDown(), isTrue, reason: 'reader A sees the tap');
    clock = 61;
    expect(aDown(), isTrue, reason: 'reader B must see it too, A did not consume it');
    clock = 110;
    expect(aDown(), isFalse, reason: '50 ms after the first read it is gone');
  });

  test('a tap read by frames inside 50 ms is one press, then gone 50 ms after the first read', () async {
    await send([
      {ControllerButton.a},
      {},
    ]);

    final reads = <bool>[];
    for (final at in [10, 20, 49, 50, 80]) {
      clock = at;
      reads.add(aDown());
    }
    expect(reads, [true, true, true, true, false]);
    // Rising edges in what the frames saw: one tap, not two.
    var edges = 0;
    var before = false;
    for (final r in reads) {
      if (r && !before) edges++;
      before = r;
    }
    expect(edges, 1);
  });

  test('a held button is held until it is released', () async {
    await send([
      {ControllerButton.a},
    ]);
    for (final at in [0, 30, 200, 5000]) {
      clock = at;
      expect(aDown(), isTrue, reason: 'held at $at ms');
    }

    await send([{}]);
    clock = 6000;
    expect(aDown(), isFalse, reason: 'the release takes effect once it was read and 50 ms passed');
  });

  test('a tap made before the resume time is dropped at resume', () async {
    clock = 100;
    await send([
      {ControllerButton.a},
      {},
    ]);

    clock = 500;
    host.setLatchFloor(500);
    expect(aDown(), isFalse, reason: 'a tap from the paused beat is no press in the first frame');
  });

  test('a tap received before the floor but noted after the floor is set is dropped', () async {
    clock = 500;
    host.setLatchFloor(500);
    // The tap's receive time (400) is below the floor, yet it reaches the latch
    // only now.
    clock = 400;
    await send([
      {ControllerButton.a},
      {},
    ]);

    clock = 600;
    expect(aDown(), isFalse, reason: 'a tap from before the floor never becomes a press');
  });

  test('a tap made after the resume time and read late is still seen', () async {
    clock = 500;
    host.setLatchFloor(500);
    clock = 520;
    await send([
      {ControllerButton.a},
      {},
    ]);

    clock = 600;
    expect(aDown(), isTrue, reason: 'a frame 80 ms after the tap still sees it');
    clock = 650;
    expect(aDown(), isFalse, reason: '50 ms after the first read it is gone');
  });

  test('a button held across the resume stays down', () async {
    clock = 100;
    await send([
      {ControllerButton.a},
    ]);

    clock = 500;
    host.setLatchFloor(500);
    expect(aDown(), isTrue, reason: 'the live input still holds A');
    clock = 5000;
    expect(aDown(), isTrue, reason: 'held until released');
  });

  test('the floor never moves back', () async {
    host.setLatchFloor(500);
    host.setLatchFloor(300);
    expect(host.latchFloorMs, 500);
    clock = 400;
    await send([
      {ControllerButton.a},
      {},
    ]);
    clock = 450;
    expect(aDown(), isFalse, reason: 'a tap at 400 is still below the floor of 500');
  });

  test('a button that was never pressed is not down', () async {
    clock = 1000;
    expect(aDown(), isFalse);
    expect(host.gamepad(phone).pressed(GamepadButton.b), isFalse);
  });
}
