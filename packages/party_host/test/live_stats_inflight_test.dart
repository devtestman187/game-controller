import 'dart:async';
import 'dart:io';

import 'package:connection/connection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metrics/metrics.dart';
import 'package:party_host/party_host.dart';
import 'package:protocol/protocol.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'stats_test_support.dart';

const _caps = [Capability.metrics, Capability.rating];

/// No heartbeat traffic: these tests change who is here only through the call
/// they check.
const _quietLink = Duration(minutes: 1);

Future<T> until<T>(Stream<T> s, bool Function(T) test) => s.firstWhere(test).timeout(const Duration(seconds: 5));

Future<void> waitFor(bool Function() test, {Duration timeout = const Duration(seconds: 5)}) async {
  final end = DateTime.now().add(timeout);
  while (!test()) {
    if (DateTime.now().isAfter(end)) throw TimeoutException('condition not met');
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

/// An uploader the test releases itself: every upload waits at one gate, then
/// succeeds, so the test decides when the run that is in flight moves on.
class _GatedUploader implements SessionUploader {
  /// Completes when the first upload has been asked for.
  final started = Completer<void>();

  /// The ID of every summary uploaded, in order.
  final uploadedIds = <Object?>[];
  final _gate = Completer<void>();

  @override
  Future<String?> upload(Map<String, Object?> summary) async {
    if (!started.isCompleted) started.complete();
    await _gate.future;
    uploadedIds.add(summary['id']);
    return null;
  }

  void release() {
    if (!_gate.isCompleted) _gate.complete();
  }
}

void main() {
  late Directory dir;
  late HostServer server;
  late ServerGameHost host;

  Future<LiveStats> startStats(InProcessListener link, SessionUploader uploader) async {
    SharedPreferences.setMockInitialValues({'statsConsent': true});
    final prefs = await SharedPreferences.getInstance();
    dir = await Directory.systemTemp.createTemp('tp-stats-flight-');
    final folder = dir;
    addTearDown(() => deleteTempFolder(folder));
    server = HostServer(
      hostId: 'phone',
      hostName: 'Test host',
      appVersion: '0.11.0',
      listeners: [link],
      heartbeatInterval: _quietLink,
      heartbeatTimeout: _quietLink,
      capabilities: _caps,
    );
    host = ServerGameHost(server);
    final stats = LiveStats(
      server: server,
      host: host,
      prefs: prefs,
      exportDirectory: () async => Directory('${dir.path}/export'),
      hostType: HostType.phone,
      hostApp: '0.11.0',
      sessionGap: const Duration(minutes: 1),
      uploader: uploader,
      clock: () => DateTime(2026, 11, 15, 10, 30),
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

  test('resume() while an upload is in flight waits for it, then uploads what was saved after it listed', () async {
    final uploader = _GatedUploader();
    final link = InProcessListener();
    final stats = await startStats(link, uploader);
    final client = ControllerClient(
      identity: const ControllerIdentity(
        controllerId: 'own-player',
        name: 'This phone',
        platform: 'ios',
        appVersion: '0.11.0',
        capabilities: _caps,
      ),
      connector: InProcessConnector(link),
      heartbeatInterval: _quietLink,
      heartbeatTimeout: _quietLink,
    );
    addTearDown(client.dispose);
    client.connect(
      HostAddress.local(hostId: server.hostId, name: 'Test phone'),
      code: server.pairingCode,
    );
    await until(client.changes, (s) => s.isConnected);
    await waitFor(() => stats.session != null);
    final first = stats.session!.id;

    // Session 1 is saved and its upload is held at the gate: a run is in flight.
    await stats.endSession();
    await uploader.started.future;

    // Session 2 is saved while that run is still going.
    host.addLocalPlayer();
    await waitFor(() => stats.session != null && stats.session!.id != first);
    final second = stats.session!.id;
    await stats.endSession();

    final resumed = stats.resume();
    uploader.release();
    await resumed;

    expect(uploader.uploadedIds, unorderedEquals([first, second]), reason: 'both saved sessions are uploaded');
    expect(stats.state.waiting, 0, reason: 'nothing is left queued once resume() is done');
  });

  test('dispose() while an upload is in flight still uploads the session it ended', () async {
    final uploader = _GatedUploader();
    final link = InProcessListener();
    final stats = await startStats(link, uploader);
    final client = ControllerClient(
      identity: const ControllerIdentity(
        controllerId: 'own-player',
        name: 'This phone',
        platform: 'ios',
        appVersion: '0.11.0',
        capabilities: _caps,
      ),
      connector: InProcessConnector(link),
      heartbeatInterval: _quietLink,
      heartbeatTimeout: _quietLink,
    );
    addTearDown(client.dispose);
    client.connect(
      HostAddress.local(hostId: server.hostId, name: 'Test phone'),
      code: server.pairingCode,
    );
    await until(client.changes, (s) => s.isConnected);
    await waitFor(() => stats.session != null);
    final first = stats.session!.id;

    // Session 1 is saved and its upload is held at the gate: a run is in flight.
    await stats.endSession();
    await uploader.started.future;

    // Session 2 is running while that run is still going.
    host.addLocalPlayer();
    await waitFor(() => stats.session != null && stats.session!.id != first);
    final second = stats.session!.id;

    // dispose() ends session 2 and asks for an upload; it does not wait for uploads.
    await stats.dispose();
    uploader.release();
    try {
      await waitFor(() => uploader.uploadedIds.length >= 2);
    } on TimeoutException {
      // The expect below shows what was uploaded.
    }

    expect(
      uploader.uploadedIds,
      unorderedEquals([first, second]),
      reason: 'the session dispose() ended is uploaded after the held run',
    );
  });
}
