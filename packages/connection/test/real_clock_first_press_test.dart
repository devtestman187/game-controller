import 'dart:async';

import 'package:connection/connection.dart';
import 'package:protocol/protocol.dart';
import 'package:test/test.dart';

/// Guard (k7): real clock, the app's default heartbeats (1 s / 4 s) and retry delays: the first press right after pairing arrives and no phone is dropped. Harness note: the systests use a fake clock.
void main() {
  test('first press after pairing arrives, no heartbeat drop', () async {
    var lost = 0, dropped = 0;
    const reps = 3;
    for (var r = 0; r < reps; r++) {
      final listener = WebSocketListener(preferredPort: 0, hostName: 'Test TV');
      final server = HostServer(
        hostId: 'host-1',
        hostName: 'Test TV',
        appVersion: 'test',
        listeners: [listener],
        capabilities: const [Capability.choices],
      );
      await server.start();
      final host = ServerGameHost(server);
      final clients = <ControllerClient>[];
      final dropLogs = <String>[];
      for (var i = 1; i <= 2; i++) {
        final c = ControllerClient(
          identity: ControllerIdentity(
            controllerId: 'phone-$i',
            name: 'P$i',
            platform: 'android',
            appVersion: 'test',
            capabilities: const [Capability.choices],
          ),
          connector: WebSocketConnector(connectTimeout: const Duration(seconds: 1)),
          log: (m) {
            if (m.contains('No heartbeat')) dropLogs.add(m);
          },
        );
        clients.add(c);
        c.connect(
          HostAddress(addresses: ['127.0.0.1'], port: server.port!),
          code: server.pairingCode,
        );
      }
      final sw = Stopwatch()..start();
      while (sw.elapsed < const Duration(seconds: 20) &&
          !(clients.every((c) => c.snapshot.isConnected) && host.players.length == 2)) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      for (final c in clients) {
        c.sendInput({ControllerButton.a});
      }
      final sp = Stopwatch()..start();
      while (sp.elapsed < const Duration(seconds: 10) &&
          !(host.gamepad('phone-1').pressed(GamepadButton.a) && host.gamepad('phone-2').pressed(GamepadButton.a))) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      final ok = host.gamepad('phone-1').pressed(GamepadButton.a) && host.gamepad('phone-2').pressed(GamepadButton.a);
      if (!ok) lost++;
      if (dropLogs.isNotEmpty || host.players.any((p) => p.away)) dropped++;
      for (final c in clients) {
        await c.dispose();
      }
      await host.dispose();
      await server.dispose();
    }
    expect(lost, 0);
    expect(dropped, 0);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
