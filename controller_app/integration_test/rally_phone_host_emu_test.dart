// On-device check of a phone host's Wind-Up Rally night, run on the Android emulator (phone AVD):
//
//   cd controller_app
//   flutter test integration_test/rally_phone_host_emu_test.dart -d emulator-5554
//
// The host phone plays here and picks Wind-Up Rally (a saved night whose pool is only the rally), one scripted phone
// joins over a real socket on 127.0.0.1, Start night opens the round, and one one-lap race (rallyLapsForTest) runs to its results card. The host's
// own view is the camera view (playerId set, wholeMatch false). It prints one line with the frame p95 of the host
// phone's screen, the bytes per rally frame and the frames sent per second. The numbers are logged, not gated: the
// emulator renders in software.
import 'dart:convert';
import 'dart:io';

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:party_host/src/night/night_settings.dart' show NightPicker, NightSettings, RallySteeringHelp;
import 'package:party_host/src/ui/variant_round.dart' show rallyLapsForTest;
import 'package:protocol/protocol.dart' show Capability;

import '../test/support/host_app.dart';
import '../test/support/pump_app.dart';

/// A saved night that plays only the rally: three games, shuffled from a pool of one, three laps, strong steering help
/// (so the cars follow the track with no input) and City Rush off (the first route is the game list).
Map<String, Object> _rallyNight() => {
  'party_night_settings_v1': jsonEncode(
    const NightSettings(
      picker: NightPicker.shuffle,
      pool: {'windUpRally'},
      rallyLaps: 3,
      steeringHelp: RallySteeringHelp.strong,
    ).toJson(),
  ),
};

/// The test clock one pump moves while the race runs.
const _step = Duration(milliseconds: 100);

/// The most pumps a race gets: past the hard stop (150 s), so a result always comes.
const _maxPumps = 1650;

void main() {
  // First, before any helper: host_app.dart's loadPuzzles would otherwise create the plain test binding.
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(loadPuzzles);
  tearDown(() => rallyLapsForTest = null);
  setUp(() {
    // One lap: the setup offers 3 to 5 laps, too long for the emulator's software rendering (under 120 s per file).
    rallyLapsForTest = 1;
    // The test binding blocks real WebSockets; the phone below joins over one (host_app.dart joinPhone).
    HttpOverrides.global = null;
  });

  testWidgets('EMU rally: a phone host picks the rally, one phone joins, a race runs to its results', (tester) async {
    final total = Stopwatch()..start();
    // The phone's usual landscape screen: the host's own view is the camera view.
    await pumpHostApp(tester, saved: _rallyNight());
    final host = await enterHostMode(tester);
    // City Rush is off, so the first route is the night card: no game list to pass.
    // ignore: avoid_print
    print('EMU RALLY first route texts: ${[for (final t in find.byType(Text).evaluate()) (t.widget as Text).data]}');
    await untilShown(tester, find.byKey(const Key('nightStartPick')), 'The night card\'s Start');
    // A phone that shows the game (Capability.view), so the host sends it rally frames. host_app.dart's joinPhone lists
    // no capabilities, so the host would build none.
    final p1 = ControllerClient(
      identity: const ControllerIdentity(
        controllerId: 'p1',
        name: 'p1',
        platform: 'android',
        appVersion: 't',
        capabilities: [Capability.view],
      ),
      connector: WebSocketConnector(),
      heartbeatInterval: const Duration(milliseconds: 100),
      heartbeatTimeout: const Duration(minutes: 5),
      retryDelays: const [Duration(milliseconds: 50)],
    );
    final state = host.service.state;
    p1.connect(
      HostAddress(addresses: ['127.0.0.1'], port: state.host.port!),
      code: state.host.pairingCode,
    );
    await until(
      tester,
      () => p1.snapshot.isConnected && host.service.gameHost.players.any((p) => p.id == 'p1'),
      () => 'The phone did not join: ${p1.snapshot}',
    );
    await settle(tester);

    final probe = party.FrameProbe();
    var timed = 0;
    void onTimings(List<FrameTiming> timings) {
      for (final timing in timings) {
        probe.add(timing.totalSpan);
        timed++;
      }
    }

    // Start the night: the shuffle picks the rally (its pool is only the rally), and its waiting card opens.
    await tester.tap(find.byKey(const Key('nightStartPick')));
    await untilShown(tester, find.byKey(const Key('rallyStart')), 'The rally\'s waiting card');
    await settle(tester);
    expect(
      find.byKey(Key('rallyWaiting-${ownClientOf(host).identity.controllerId}')),
      findsOneWidget,
      reason: 'the host phone plays here, so it is on the waiting card',
    );

    final gameHost = hostContainer(tester).read(party.gameHostProvider) as ServerGameHost;
    gameHost.frameTally.measureBytes = true;
    final framesBefore = gameHost.frameTally.frames;
    final race = Stopwatch()..start();
    SchedulerBinding.instance.addTimingsCallback(onTimings);
    await tester.tap(find.byKey(const Key('rallyStart')));
    var pumps = 0;
    while (pumps < _maxPumps && find.byKey(const Key('rallyResults')).evaluate().isEmpty) {
      await tester.pump(_step);
      pumps++;
    }
    race.stop();
    SchedulerBinding.instance.removeTimingsCallback(onTimings);
    expect(find.byKey(const Key('rallyResults')), findsOneWidget, reason: 'the race runs to its results card');

    final frames = gameHost.frameTally.frames - framesBefore;
    final raceSeconds = pumps * _step.inMilliseconds / 1000;
    final bytesPerFrame = frames == 0 ? 0 : gameHost.frameTally.bytes / frames;
    final fps = frames / raceSeconds;
    final p95 = probe.stats.p95.inMicroseconds / 1000;
    // ignore: avoid_print
    print(
      'RALLY_PHONE p95_ms=${p95.toStringAsFixed(2)} timed_frames=$timed bytes_per_frame=${bytesPerFrame.toStringAsFixed(0)} '
      'frames_sent=$frames frames_per_s=${fps.toStringAsFixed(1)} race_s=${raceSeconds.toStringAsFixed(1)} '
      'race_real_s=${(race.elapsedMilliseconds / 1000).toStringAsFixed(1)} '
      'total_real_s=${(total.elapsedMilliseconds / 1000).toStringAsFixed(1)}',
    );
    expect(frames, greaterThan(0), reason: 'the host sent rally frames to the joined phone');
    expect(
      hostContainer(tester).read(party.ownPlayerIdProvider),
      isNotNull,
      reason: 'the host phone plays here: its view is its own car (playerId set)',
    );
    expect(hostContainer(tester).read(party.wholeMatchProvider), isFalse, reason: 'a phone, not a tablet');

    await tester.runAsync(p1.dispose);
    await tester.runAsync(host.dispose);
  });
}
