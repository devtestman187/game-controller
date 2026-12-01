import 'dart:io';

import 'package:connection/connection.dart';
import 'package:controller/src/host/host_overrides.dart';
import 'package:controller/src/host/hosting.dart';
import 'package:controller/src/providers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:party_host/testing.dart' as party_test;
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';
import 'support/host_app.dart';

/// m17 remoteshop1a2 k5 (owner 1A): a phone joined to a TV keeps its screen on,
/// as a phone that hosts does. The screen goes back to sleep when the phone
/// leaves; a dropped link keeps it on for [kClientAwakeWindow] and no longer.
void main() {
  testWidgets('a joined phone keeps the screen on, and releases it when it leaves', (tester) async {
    final client = FakeClient();
    final awake = party_test.FakeScreenAwake();
    final container = _mount(client, awake);

    await _emit(tester, client, ClientStatus.connected);
    expect(awake.calls, [true]);

    await _emit(tester, client, ClientStatus.idle);
    expect(awake.calls, [true, false], reason: 'leaving the TV releases the screen at once');
    expect(container.read(clientKeepAwakeProvider), isFalse);
  });

  testWidgets('a phone waiting for a code or pairing does not hold the screen', (tester) async {
    final client = FakeClient();
    final awake = party_test.FakeScreenAwake();
    _mount(client, awake);

    await _emit(tester, client, ClientStatus.connecting);
    await _emit(tester, client, ClientStatus.waitingForCode);
    await _emit(tester, client, ClientStatus.pairing);
    expect(awake.calls, isEmpty, reason: 'only a connected phone counts (the host rule, party_host keep_awake.dart)');
  });

  testWidgets('a dropped link keeps the screen on for the window, then releases it', (tester) async {
    final client = FakeClient();
    final awake = party_test.FakeScreenAwake();
    _mount(client, awake);

    await _emit(tester, client, ClientStatus.connected);
    await _emit(tester, client, ClientStatus.reconnecting);
    expect(awake.calls, [true], reason: 'still on at the moment of the drop');

    await tester.pump(kClientAwakeWindow - const Duration(seconds: 1));
    expect(awake.calls, [true], reason: 'still on one second before the window ends');

    await tester.pump(const Duration(seconds: 1));
    expect(awake.calls, [true, false], reason: 'off when the window of kClientAwakeWindow (60 s) ends');
  });

  testWidgets('a reconnect inside the window keeps the screen on and cancels the window', (tester) async {
    final client = FakeClient();
    final awake = party_test.FakeScreenAwake();
    _mount(client, awake);

    await _emit(tester, client, ClientStatus.connected);
    await _emit(tester, client, ClientStatus.reconnecting);
    await tester.pump(const Duration(seconds: 30));
    await _emit(tester, client, ClientStatus.connected);
    await tester.pump(kClientAwakeWindow);
    expect(awake.calls, [true], reason: 'the window was cancelled, so no release comes 60 s after the drop');
  });

  testWidgets('a failed link releases the screen at once, and the window does not fire later', (tester) async {
    final client = FakeClient();
    final awake = party_test.FakeScreenAwake();
    _mount(client, awake);

    await _emit(tester, client, ClientStatus.connected);
    await _emit(tester, client, ClientStatus.reconnecting);
    await _emit(tester, client, ClientStatus.failed);
    expect(awake.calls, [true, false], reason: 'failed releases at once, without the window');

    await tester.pump(kClientAwakeWindow);
    expect(awake.calls, [true, false], reason: 'the cancelled window adds no second release');
  });

  testWidgets('disposing the root while the screen is held releases it', (tester) async {
    final client = FakeClient();
    final awake = party_test.FakeScreenAwake();
    final container = _mount(client, awake);

    await _emit(tester, client, ClientStatus.connected);
    expect(awake.calls, [true]);

    container.dispose();
    expect(awake.calls, [true, false], reason: 'the app going away must not leave the screen held');
  });

  testWidgets('while this phone hosts, the client rule never turns the screen off', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await tester.runAsync(SharedPreferences.getInstance);
    final dir = Directory.systemTemp.createTempSync('thumb-party-client-awake-');
    addTearDown(() => dir.deleteSync(recursive: true));
    final client = FakeClient();
    final awake = party_test.FakeScreenAwake();
    final container = ProviderContainer(
      overrides: [
        ...phoneHostOverrides(directories: TempHostDirectories(dir)),
        prefsProvider.overrideWithValue(prefs!),
        party.prefsProvider.overrideWith((ref) => ref.watch(prefsProvider)),
        identityProvider.overrideWithValue(
          const ControllerIdentity(controllerId: 'phone-1', name: 'Phone', platform: 'test', appVersion: 't'),
        ),
        tvClientProvider.overrideWithValue(client),
        discoveryProvider.overrideWithValue(FakeDiscovery()),
        party.advertiserProvider.overrideWithValue(party_test.FakeAdvertiser()),
        party.soundPlayerProvider.overrideWithValue(party_test.FakeSoundPlayer()),
        party.screenAwakeProvider.overrideWithValue(awake),
      ],
    );
    addTearDown(container.dispose);
    container.read(clientKeepAwakeProvider);

    await _emit(tester, client, ClientStatus.connected);
    expect(awake.calls, [true]);

    final hosting = container.read(hostingProvider.notifier);
    hosting.start(playsHere: true);
    await tester.pump();
    expect(awake.calls, [true], reason: 'the host rule owns the screen while this phone hosts');

    await tester.runAsync(() => hosting.stop());
    // The status now comes from the TV client again. The client-state provider
    // takes that switch when a screen next reads it, as the app's screens do.
    container.read(clientStateProvider);
    await _emit(tester, client, ClientStatus.failed);
    expect(awake.calls, [true, false], reason: 'after hosting stops the client rule behaves again');
  });

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('joined and left work the same on $platform', (tester) async {
      // The override is put back before the test's own check on it runs.
      debugDefaultTargetPlatformOverride = platform;
      try {
        final client = FakeClient();
        final awake = party_test.FakeScreenAwake();
        _mount(client, awake);

        await _emit(tester, client, ClientStatus.connected);
        expect(awake.calls, [true], reason: 'on $platform');
        await _emit(tester, client, ClientStatus.idle);
        expect(awake.calls, [true, false], reason: 'off on $platform');
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  }
}

/// The root scope with [client] as the TV and [awake] as the screen, the rule
/// read once as `ControllerApp` reads it at launch.
ProviderContainer _mount(FakeClient client, party_test.FakeScreenAwake awake) {
  final container = ProviderContainer(
    overrides: [tvClientProvider.overrideWithValue(client), party.screenAwakeProvider.overrideWithValue(awake)],
  );
  addTearDown(container.dispose);
  container.read(clientKeepAwakeProvider);
  return container;
}

/// Sends [status] from the TV and lets the listeners run.
Future<void> _emit(WidgetTester tester, FakeClient client, ClientStatus status) async {
  client.emit(ClientSnapshot(status: status));
  await tester.pump();
}
