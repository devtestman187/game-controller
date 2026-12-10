import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connection/connection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metrics/metrics.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/testing.dart';
import 'package:protocol/protocol.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'stats_test_support.dart';

const _caps = [Capability.metrics, Capability.rating];

// The session gap and the drop lengths below are real time. The limits here leave room for a loaded host: a wait
// may take the gap (2 s) plus several seconds of stall and still pass.
const _sessionGap = Duration(seconds: 2);

Future<T> until<T>(Stream<T> s, bool Function(T) test) => s.firstWhere(test).timeout(const Duration(seconds: 15));

Future<void> waitFor(bool Function() test, {Duration timeout = const Duration(seconds: 20)}) async {
  final end = DateTime.now().add(timeout);
  while (!test()) {
    if (DateTime.now().isAfter(end)) throw TimeoutException('condition not met');
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

void main() {
  late Directory dir;
  late HostServer server;
  late ServerGameHost host;
  late SharedPreferences prefs;
  late FakeUploader uploader;

  Future<LiveStats> startStats({bool? consent}) async {
    SharedPreferences.setMockInitialValues({'statsConsent': ?consent});
    prefs = await SharedPreferences.getInstance();
    dir = await Directory.systemTemp.createTemp('tp-stats-');
    final folder = dir;
    addTearDown(() => deleteTempFolder(folder));
    server = HostServer(
      hostId: 'tv',
      hostName: 'Test TV',
      appVersion: '0.9.0',
      listeners: [WebSocketListener(preferredPort: 0, hostName: 'Test TV')],
      heartbeatInterval: const Duration(milliseconds: 100),
      heartbeatTimeout: const Duration(milliseconds: 1500),
      capabilities: _caps,
    );
    host = ServerGameHost(server);
    uploader = FakeUploader();
    final stats = LiveStats(
      server: server,
      host: host,
      prefs: prefs,
      exportDirectory: () async => Directory('${dir.path}/export'),
      hostType: HostType.windows,
      hostApp: '0.9.0',
      sessionGap: _sessionGap,
      uploader: uploader,
    );
    await stats.start(Directory('${dir.path}/sessions'));
    await server.start();
    addTearDown(() async {
      await stats.dispose();
      await host.dispose();
      await server.dispose();
      await settleUploads(stats);
    });
    return stats;
  }

  // Short retries, so a reconnect after a drop lands well inside the 2 s sessionGap (even if load holds it up).
  ControllerClient phone(
    String id, {
    List<String> caps = _caps,
    List<Duration> retryDelays = const [
      Duration(milliseconds: 50),
      Duration(milliseconds: 100),
      Duration(milliseconds: 200),
    ],
  }) {
    final c = ControllerClient(
      identity: ControllerIdentity(
        controllerId: id,
        name: 'Bob\'s phone',
        platform: 'android',
        appVersion: caps.isEmpty ? '0.8.0' : '0.9.0',
        capabilities: caps,
        device: const DeviceInfo(
          kind: DeviceInfo.phone,
          model: 'Pixel 8',
          os: 'Android 15',
          widthMm: 150,
          heightMm: 70,
        ),
      ),
      connector: WebSocketConnector(),
      heartbeatInterval: const Duration(milliseconds: 100),
      heartbeatTimeout: const Duration(milliseconds: 1500),
      retryDelays: retryDelays,
    );
    addTearDown(c.dispose);
    return c;
  }

  MetricsMessage batch(
    String seg,
    int i, {
    required String mode,
    required int ms,
    bool ended = false,
    Map<String, Object?> data = const {},
  }) => MetricsMessage(segment: seg, index: i, mode: mode, durationMs: ms, ended: ended, data: data);

  test(
    'a simulated session, with a Wi-Fi drop, produces the known summary; nothing is uploaded without consent',
    () async {
      final stats = await startStats();
      expect(stats.state.consent, isNull);
      final p = phone('phone-a');
      // Answers every rating prompt with "good".
      p.ratingAsks.listen(
        (ask) => p.sendRating(RatingMessage(id: ask.id, face: RatingFace.good, tags: [RatingTag.laggy])),
      );
      p.connect(
        HostAddress(addresses: ['127.0.0.1'], port: server.port!),
        code: server.pairingCode,
      );
      await until(p.changes, (s) => s.isConnected);
      await waitFor(() => stats.session != null && host.players.isNotEmpty);

      // D-pad for 40 s with near misses next to B, then sticks.
      p.sendInput({ControllerButton.a}, dx: 1);
      p.sendMetrics(
        batch(
          'a-1',
          0,
          mode: 'dpad',
          ms: 20000,
          data: {
            'start': 0,
            'touches': 10,
            'near': {'b': 1},
          },
        ),
      );
      await waitFor(() => p.metricsWaiting == 1);

      // Wi-Fi off: the TV drops the phone; batches made meanwhile wait.
      server.dropAllConnections();
      await until(p.changes, (s) => s.status == ClientStatus.reconnecting);
      p.sendMetrics(
        batch(
          'a-1',
          1,
          mode: 'dpad',
          ms: 40000,
          ended: true,
          data: {
            'start': 0,
            'touches': 30,
            'near': {'b': 3},
            'empty': {'5,1': 3},
          },
        ),
      );
      p.sendMetrics(
        batch(
          'a-2',
          0,
          mode: 'sticks',
          ms: 5000,
          data: {
            'start': 40000,
            'touches': 4,
            'presses': {'ls': 2},
          },
        ),
      );
      await until(p.changes, (s) => s.isConnected);
      await waitFor(() => p.metricsWaiting == 1); // a-2 is still open.

      // Now in stick mode, as the segments say.
      p.sendInput(const {}, left: (x: 0.5, y: 0), right: (x: 0, y: 0));
      await waitFor(() => host.players.single.mode == InputMode.sticks);

      // Three arena rounds: the rating prompt comes after the third.
      for (var i = 0; i < 3; i++) {
        host.record(const GameRecord(game: 'arena', name: 'round_start'));
        host.record(const GameRecord(game: 'arena', name: 'wall_hit', playerId: 'phone-a'));
        host.record(
          const GameRecord(
            game: 'arena',
            name: 'round_end',
            data: {
              'timeS': 10.0,
              'modes': {'phone-a': 'sticks'},
              'winner': 'phone-a',
            },
          ),
        );
      }
      host.reportStage('phone-a', LatencyStage.receivedToDrawn, 7);
      await waitFor(() {
        final players = stats.session!.summary(host.nowMs)['players'] as List<Object?>;
        if (players.isEmpty) return false;
        final ratings = (players.first as Map<String, Object?>)['ratings'] as List<Object?>;
        return ratings.isNotEmpty;
      });

      // The phone leaves; the session ends after the gap and is saved.
      p.disconnect();
      await waitFor(() => stats.session == null);
      final files = await stats.sessions();
      expect(files, hasLength(1));
      final s = files.single.summary;
      expect(s['host'], {'type': 'windows', 'app': '0.9.0'});
      expect(s['rounds'], hasLength(3));
      final player = (s['players'] as List).single as Map;
      expect(player['player'], 1);
      expect(player['device'], {'kind': 'phone', 'model': 'Pixel 8', 'os': 'Android 15', 'wMm': 150, 'hMm': 70});
      expect(player['disconnects'], 1, reason: 'the Wi-Fi drop; the final leave is not a drop');
      final segments = {for (final seg in player['segments'] as List) (seg as Map)['id']: seg};
      expect((segments['a-1'] as Map)['ended'], isTrue);
      expect(((segments['a-1'] as Map)['data'] as Map)['near'], {'b': 3});
      expect(((segments['a-2'] as Map)['data'] as Map)['presses'], {'ls': 2});
      expect(player['switches'], [
        {'from': 'dpad', 'to': 'sticks', 'atS': 40},
      ]);
      expect(player['ratings'], [
        {
          'game': 'arena',
          'face': 'good',
          'tags': ['laggy'],
          'mode': 'sticks',
        },
      ]);
      expect((player['games'] as Map)['arena'], {'wall_hit': 3, 'wins': 3, 'rounds': 3});
      expect((player['stages'] as Map)['received_to_drawn'], {'n': 1, 'median': 7, 'p95': 7, 'max': 7});
      expect(player['inputs'], greaterThan(0));

      // No names or network details in the file.
      final text = jsonEncode(s);
      expect(text, isNot(contains('Bob')));
      expect(text, isNot(contains('127.0.0.1')));
      expect(text, isNot(contains('Test TV')));

      // No consent: nothing goes out.
      await stats.uploadNow();
      expect(uploader.uploaded, isEmpty);

      // Consent: the finished session is uploaded, once.
      stats.setConsent(true);
      await waitFor(() => uploader.uploaded.length == 1);
      await stats.uploadNow();
      expect(uploader.uploaded, hasLength(1));
      expect(stats.state.uploaded, 1);
      expect(prefs.getBool('statsConsent'), isTrue);
    },
  );

  test('a drop longer than the session gap splits the session into two files', () async {
    final stats = await startStats();
    // No automatic retry (the delay is far longer than the test): the phone
    // reconnects by hand once the session has ended, however long that takes.
    final p = phone('phone-f', retryDelays: const [Duration(minutes: 10)]);
    final address = HostAddress(addresses: ['127.0.0.1'], port: server.port!);
    p.connect(address, code: server.pairingCode);
    await until(p.changes, (s) => s.isConnected);
    await waitFor(() => stats.session != null && host.players.isNotEmpty);

    server.dropAllConnections();
    await waitFor(() => stats.session == null);
    p.connect(address, code: server.pairingCode);
    await until(p.changes, (s) => s.isConnected);
    await waitFor(() => stats.session != null && host.players.isNotEmpty);
    p.disconnect();
    await waitFor(() => stats.session == null);

    final files = await stats.sessions();
    expect(files, hasLength(2));
  });

  test('with consent, a failed upload waits in the queue and goes later', () async {
    final stats = await startStats(consent: true);
    final p = phone('phone-b');
    p.connect(
      HostAddress(addresses: ['127.0.0.1'], port: server.port!),
      code: server.pairingCode,
    );
    await until(p.changes, (s) => s.isConnected);
    await waitFor(() => stats.session != null);
    uploader.failWith = 'offline';
    p.disconnect();
    await waitFor(() => stats.session == null);
    await waitFor(() => stats.state.lastError != null);
    expect(uploader.uploaded, isEmpty);
    expect(stats.state.waiting, 1);

    uploader.failWith = null;
    await stats.uploadNow();
    expect(uploader.uploaded, hasLength(1));
    expect(stats.state.waiting, 0);
  });

  test('turning consent off stops uploads', () async {
    final stats = await startStats(consent: false);
    final p = phone('phone-c');
    p.connect(
      HostAddress(addresses: ['127.0.0.1'], port: server.port!),
      code: server.pairingCode,
    );
    await until(p.changes, (s) => s.isConnected);
    await waitFor(() => stats.session != null);
    p.disconnect();
    await waitFor(() => stats.session == null);
    await stats.uploadNow();
    expect(uploader.uploaded, isEmpty);
    expect((await stats.sessions()), hasLength(1), reason: 'still kept on the TV');
  });

  test('rounds on an old phone that cannot show the prompt do not delay it on the updated phone', () async {
    // The M9 device test: the same iPhone on 0.8.0 for 6 rounds, then on 0.9.0.
    final stats = await startStats(consent: false);
    final old = phone('same-phone', caps: const []);
    old.connect(
      HostAddress(addresses: ['127.0.0.1'], port: server.port!),
      code: server.pairingCode,
    );
    await until(old.changes, (s) => s.isConnected);
    await waitFor(() => stats.session != null);
    void round() => host.record(
      const GameRecord(
        game: 'arena',
        name: 'round_end',
        data: {
          'timeS': 6.0,
          'modes': {'same-phone': 'dpad'},
        },
      ),
    );
    for (var i = 0; i < 6; i++) {
      round();
    }
    await Future<void>.delayed(const Duration(milliseconds: 50));
    old.disconnect();
    await waitFor(() => server.snapshot.connected.isEmpty);

    // Updated: the same controller ID, now with the rating capability.
    final updated = phone('same-phone');
    final asks = <RatingAskMessage>[];
    updated.ratingAsks.listen(asks.add);
    updated.connect(
      HostAddress(addresses: ['127.0.0.1'], port: server.port!),
      code: server.pairingCode,
    );
    await until(updated.changes, (s) => s.isConnected);
    await waitFor(() => server.snapshot.connected.any((c) => c.supports(Capability.rating)));
    round();
    await waitFor(() => asks.isNotEmpty);
    expect(asks.single.game, 'arena');
  });

  test('a stage sample is filed under the rate of the view that was running', () async {
    final stats = await startStats(consent: false);
    final p = phone('phone-e');
    p.connect(
      HostAddress(addresses: ['127.0.0.1'], port: server.port!),
      code: server.pairingCode,
    );
    await until(p.changes, (s) => s.isConnected);
    await waitFor(() => stats.session != null && host.players.isNotEmpty);
    // Let the host's clock sync land, then send an input state: the host then
    // also files a sent_to_received sample (host_connection.dart, _onInput).
    await Future<void>.delayed(const Duration(milliseconds: 300));
    p.sendInput(const {});

    Map<String, Object?>? player() =>
        (stats.session!.summary(host.nowMs)['players'] as List<Object?>).cast<Map<String, Object?>?>().firstOrNull;
    int samples() => (((player()?['stages'] as Map?)?['touch_to_frame'] as Map?)?['n'] as int?) ?? 0;

    // One sample with no view, one while a 60 Hz view runs, one after it. Each
    // is let through before the view changes: a stage reaches the session as
    // the host reports it, and reads the rate that is running then.
    host.reportStage('phone-e', LatencyStage.touchToFrame, 40);
    await waitFor(() => samples() == 1);
    host.startView(const ViewStartMessage(game: 'shape_race', snapshotVersion: 1, setup: {}, hz: 60));
    host.reportStage('phone-e', LatencyStage.touchToFrame, 30);
    await waitFor(() => samples() == 2);
    host.endView(const ViewEndMessage(reason: ViewEndReason.finished));
    host.reportStage('phone-e', LatencyStage.touchToFrame, 20);
    await waitFor(() => samples() == 3);

    final record = player()!;
    final stages = record['stages'] as Map;
    expect(stages['touch_to_frame'], {'n': 3, 'median': 30, 'p95': 40, 'max': 40});
    // Input delay may also be filed (sent_to_received); only the view's stage is pinned.
    expect(stages.keys.where((k) => k != 'touch_to_frame' && k != 'sent_to_received'), isEmpty);
    // Input delay may land in any bucket (its arrival decides the rate it reads); only each bucket's touch_to_frame is pinned.
    final byHz = record['stagesByHz'] as Map;
    expect(byHz.keys, ['60']);
    expect((byHz['60'] as Map)['touch_to_frame'], {'n': 1, 'median': 30, 'p95': 30, 'max': 30});
    expect(record['watched'], 'host_screen', reason: 'the phone drew no frames');
  });

  test('a stage sample filed after the view starts reads the view rate, with input delay in any bucket', () async {
    final stats = await startStats(consent: false);
    final p = phone('phone-g');
    p.connect(
      HostAddress(addresses: ['127.0.0.1'], port: server.port!),
      code: server.pairingCode,
    );
    await until(p.changes, (s) => s.isConnected);
    await waitFor(() => stats.session != null && host.players.isNotEmpty);
    // The view starts before any input state (forced order). An input sent before the clock sync lands files nothing,
    // so the input is resent until one files.

    Map<String, Object?>? player() =>
        (stats.session!.summary(host.nowMs)['players'] as List<Object?>).cast<Map<String, Object?>?>().firstOrNull;
    int samples() => (((player()?['stages'] as Map?)?['touch_to_frame'] as Map?)?['n'] as int?) ?? 0;

    host.reportStage('phone-g', LatencyStage.touchToFrame, 40);
    await waitFor(() => samples() == 1);
    host.startView(const ViewStartMessage(game: 'shape_race', snapshotVersion: 1, setup: {}, hz: 60));
    await waitFor(() {
      if ((player()?['stages'] as Map?)?.containsKey('sent_to_received') ?? false) return true;
      p.sendInput(const {});
      return false;
    });
    host.reportStage('phone-g', LatencyStage.touchToFrame, 30);
    await waitFor(() => samples() == 2);
    host.endView(const ViewEndMessage(reason: ViewEndReason.finished));
    host.reportStage('phone-g', LatencyStage.touchToFrame, 20);
    await waitFor(() => samples() == 3);

    final record = player()!;
    final stages = record['stages'] as Map;
    expect(stages['touch_to_frame'], {'n': 3, 'median': 30, 'p95': 40, 'max': 40});
    expect(stages.keys.where((k) => k != 'touch_to_frame' && k != 'sent_to_received'), isEmpty);
    // Input delay may land in any bucket (its arrival decides the rate it reads); only each bucket's touch_to_frame is pinned.
    final byHz = record['stagesByHz'] as Map;
    expect(byHz.keys, ['60']);
    expect((byHz['60'] as Map)['touch_to_frame'], {'n': 1, 'median': 30, 'p95': 30, 'max': 30});
    expect(record['watched'], 'host_screen', reason: 'the phone drew no frames');
  });

  test('the last saved session stays in the state after the session ends', () async {
    final stats = await startStats();
    final p = phone('phone-e');
    p.connect(
      HostAddress(addresses: ['127.0.0.1'], port: server.port!),
      code: server.pairingCode,
    );
    await until(p.changes, (s) => s.isConnected);
    await waitFor(() => stats.session != null);
    final running = stats.session!.id;
    expect(stats.state.lastSaved, isNull, reason: 'nothing is saved while the session runs');

    // The session ends a [sessionGap] after the last player leaves, and its
    // save is the one the phone's Diagnostics keeps (m12 §0.6).
    p.disconnect();
    await waitFor(() => stats.session == null);
    expect(stats.state.current, isNull);
    expect(stats.state.lastSaved?['id'], running, reason: 'the Diagnostics report still shows it');
  });

  test('Export copies every session file', () async {
    final stats = await startStats();
    final p = phone('phone-d');
    p.connect(
      HostAddress(addresses: ['127.0.0.1'], port: server.port!),
      code: server.pairingCode,
    );
    await until(p.changes, (s) => s.isConnected);
    await waitFor(() => stats.session != null);
    p.disconnect();
    await waitFor(() => stats.session == null);
    final path = await stats.exportAll();
    final copied = Directory(path).listSync().whereType<File>().toList();
    expect(copied, hasLength(1));
    expect((jsonDecode(copied.single.readAsStringSync()) as Map<String, Object?>)['schema'], summarySchema);
  });
}
