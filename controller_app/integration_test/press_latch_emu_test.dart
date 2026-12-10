// On-device check of the tap latch (ServerGameHost), run on the Android emulator:
//
//   cd controller_app
//   flutter test integration_test/press_latch_emu_test.dart -d emulator-5554
//
// A real host on a real WebSocket (port 0) and one real client on 127.0.0.1. A Ticker reads gamepad() once per real
// frame and counts rising edges, as a game does. The latch method is checked here; the game's pause wiring is not:
// the test calls setLatchFloor by hand.
import 'dart:async';
import 'dart:io';

import 'package:connection/connection.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:protocol/protocol.dart';

const _phone = 'latch-phone';

class _Tickers implements TickerProvider {
  @override
  Ticker createTicker(TickerCallback onTick) => Ticker(onTick);
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  setUp(() {
    // The test binding blocks real WebSockets.
    HttpOverrides.global = null;
  });

  testWidgets('EMU latch: taps are seen once per press, pause drops taps, a held tap is one press', (tester) async {
    await tester.pumpWidget(const SizedBox());

    final server = HostServer(
      hostId: 'latch-host',
      hostName: 'Latch host',
      appVersion: 'test',
      listeners: [WebSocketListener(preferredPort: 0, hostName: 'Latch host')],
    );
    await server.start();
    final host = ServerGameHost(server);
    final client = ControllerClient(
      identity: const ControllerIdentity(
        controllerId: _phone,
        name: 'Latch phone',
        platform: 'test',
        appVersion: 'test',
      ),
      connector: WebSocketConnector(connectTimeout: const Duration(seconds: 5)),
    );

    var reading = true;
    var edges = 0;
    var wasDown = false;
    var reads = 0;
    var maxGapMs = 0;
    int? lastTickMs;
    final clock = Stopwatch()..start();
    final ticker = _Tickers().createTicker((_) {
      final now = clock.elapsedMilliseconds;
      final last = lastTickMs;
      if (last != null && now - last > maxGapMs) maxGapMs = now - last;
      lastTickMs = now;
      // Paused: no read at all, so a paused tap is not read before the floor is set.
      if (!reading) return;
      reads++;
      final down = host.gamepad(_phone).pressed(GamepadButton.a);
      if (down && !wasDown) edges++;
      wasDown = down;
    });

    try {
      client.connect(
        HostAddress(addresses: ['127.0.0.1'], port: server.port!),
        code: server.pairingCode,
      );
      // Bounded poll: at most 10 s for the phone to be connected.
      for (var i = 0; i < 200 && server.snapshot.connected.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      expect(server.snapshot.connected, isNotEmpty, reason: 'the phone connects within 10 s');
      ticker.start();

      /// Sends [steps] in order and returns once the host has passed them all on (at most 5 s).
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

      Future<void> pause(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

      /// Waits for the latch to be empty and the counters to restart.
      Future<void> reset() async {
        await pause(400);
        edges = 0;
        wasDown = false;
        maxGapMs = 0;
      }

      // L1: press and release back to back give one edge.
      await reset();
      await send([
        {ControllerButton.a},
        {},
      ]);
      await pause(300);
      expect(edges, 1, reason: 'L1: a press and release sent back to back are one tap');
      expect(reads, greaterThan(0), reason: 'the ticker reads once per frame');

      // L2: 20 taps 250 ms apart give 20 edges.
      await reset();
      for (var i = 0; i < 20; i++) {
        await send([
          {ControllerButton.a},
          {},
        ]);
        await pause(250);
      }
      await pause(300);
      // ignore: avoid_print
      print('EMU LATCH L2 max frame gap $maxGapMs ms');
      expect(
        maxGapMs,
        lessThan(100),
        reason:
            'L2 frame rate, not the latch: the largest gap between frames was $maxGapMs ms (250 ms spacing needs < 100)',
      );
      expect(edges, 20, reason: 'L2: 20 taps 250 ms apart are 20 edges, no drops and no doubles');

      // L3: a tap sent during a pause is dropped by the floor; a tap after the resume counts.
      await reset();
      reading = false;
      await send([
        {ControllerButton.a},
        {},
      ]);
      // The tap is in the host now; move the floor past it, then let the frames read again.
      await pause(30);
      host.setLatchFloor(host.nowMs);
      await pause(30);
      wasDown = false;
      reading = true;
      await pause(300);
      expect(edges, 0, reason: 'L3: a tap sent while paused is not a press after the resume');
      await send([
        {ControllerButton.a},
        {},
      ]);
      await pause(300);
      expect(edges, 1, reason: 'L3: a tap after the resume is one press');

      // L4: a tap held 300 ms is one edge.
      await reset();
      await send([
        {ControllerButton.a},
      ]);
      await pause(300);
      await send([{}]);
      await pause(300);
      expect(edges, 1, reason: 'L4: a tap held 300 ms is one press');

      // ignore: avoid_print
      print('EMU LATCH ok L1 L2 L3 L4');
    } finally {
      ticker.dispose();
      await client.dispose();
      await host.dispose();
      await server.dispose();
    }
  });
}
