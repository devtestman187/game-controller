import 'dart:async';
import 'dart:io';

import 'package:connection/connection.dart';
import 'package:controller/src/host/host_launch.dart';
import 'package:controller/src/host/host_overrides.dart';
import 'package:controller/src/host/host_start_sheet.dart';
import 'package:controller/src/host/hosting.dart';
import 'package:controller/src/host/phone_godot.dart';
import 'package:controller/src/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:party_host/party_host.dart' show ToyWipeRoute;
import 'package:party_host/testing.dart' as party_test;
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fakes.dart';
import 'support/host_app.dart';

/// The iOS prepare runs before the host starts, and the host route opens after it: a phone must not host before the
/// map is ready, and a second tap must not start a second host.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('with nothing to prepare, the host exists at once, before any pump', (tester) async {
    final log = _Log();
    final app = await _pumpLauncher(tester, log: log, prepare: null);

    unawaited(launchHosting(app.context, app.ref, HostChoice.onPhone));

    expect(app.container.read(hostingProvider), isNotNull);
    expect(log.hostStarts, 1);
    await _stopHost(tester, app);
  });

  testWidgets('prepare runs first, then the host starts, then the route opens', (tester) async {
    final log = _Log();
    final gate = Completer<void>();
    final app = await _pumpLauncher(
      tester,
      log: log,
      prepare: () async {
        log.order.add('prepare begins');
        await gate.future;
        log.order.add('prepare ends');
      },
    );

    unawaited(launchHosting(app.context, app.ref, HostChoice.onPhone));
    await tester.pump();

    expect(app.container.read(hostingProvider), isNull, reason: 'no host while the prepare is pending');
    expect(log.order, ['prepare begins']);

    gate.complete();
    await tester.pump();

    expect(app.container.read(hostingProvider), isNotNull);
    expect(log.order, ['prepare begins', 'prepare ends', 'host started', 'route opened']);
    await _stopHost(tester, app);
  });

  testWidgets('a prepare that throws still hosts and opens the route', (tester) async {
    final log = _Log();
    final app = await _pumpLauncher(
      tester,
      log: log,
      prepare: () async {
        log.order.add('prepare begins');
        throw StateError('prepare failed');
      },
    );

    unawaited(launchHosting(app.context, app.ref, HostChoice.onPhone));
    await tester.pump();

    expect(app.container.read(hostingProvider), isNotNull);
    expect(log.order, ['prepare begins', 'host started', 'route opened']);
    await _stopHost(tester, app);
  });

  testWidgets('a second tap while preparing starts nothing: one prepare, one host, one route', (tester) async {
    final log = _Log();
    final gate = Completer<void>();
    final app = await _pumpLauncher(
      tester,
      log: log,
      prepare: () async {
        log.prepares++;
        await gate.future;
      },
    );

    unawaited(launchHosting(app.context, app.ref, HostChoice.onPhone));
    unawaited(launchHosting(app.context, app.ref, HostChoice.onPhone));
    await tester.pump();
    gate.complete();
    await tester.pump();

    expect(log.prepares, 1);
    expect(log.hostStarts, 1);
    expect(log.routes, 1);
    await _stopHost(tester, app);
  });

  testWidgets('a screen gone after the prepare does not throw and starts no host', (tester) async {
    final log = _Log();
    final gate = Completer<void>();
    final app = await _pumpLauncher(tester, log: log, prepare: () => gate.future);

    unawaited(launchHosting(app.context, app.ref, HostChoice.onPhone));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    gate.complete();
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(app.container.read(hostingProvider), isNull);
    expect(log.hostStarts, 0);
    expect(log.routes, 0);
  });

  testWidgets(
    'the button is gone after the prepare, but the app is still there: the host starts and the route opens once',
    (tester) async {
      final log = _Log();
      final gate = Completer<void>();
      final app = await _pumpLauncher(tester, log: log, prepare: () => gate.future);

      unawaited(launchHosting(app.context, app.ref, HostChoice.onPhone));
      await tester.pump();
      app.hideButton();
      await tester.pump();
      gate.complete();
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(app.container.read(hostingProvider), isNotNull);
      expect(log.hostStarts, 1);
      expect(log.routes, 1);
      await _stopHost(tester, app);
    },
  );

  testWidgets('a TV that connects during the prepare: no host, no route, no exception', (tester) async {
    final log = _Log();
    final gate = Completer<void>();
    final app = await _pumpLauncher(tester, log: log, prepare: () => gate.future);

    unawaited(launchHosting(app.context, app.ref, HostChoice.onPhone));
    await tester.pump();
    app.connectTv();
    await tester.pump();
    gate.complete();
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(app.container.read(hostingProvider), isNull);
    expect(log.hostStarts, 0);
    expect(log.routes, 0);
  });

  testWidgets('a TV already connected before the prepare: the host starts and the route opens, as today', (
    tester,
  ) async {
    final log = _Log();
    final gate = Completer<void>();
    final app = await _pumpLauncher(tester, log: log, prepare: () => gate.future);

    app.connectTv();
    unawaited(launchHosting(app.context, app.ref, HostChoice.onPhone));
    await tester.pump();
    gate.complete();
    await tester.pump();

    expect(app.container.read(hostingProvider), isNotNull);
    expect(log.hostStarts, 1);
    expect(log.routes, 1);
    await _stopHost(tester, app);
  });
}

/// Stops the test's host on real async work, then lets the timers the screens left (pad sends, 16 ms) run out, so the
/// test ends with no timer pending.
Future<void> _stopHost(WidgetTester tester, _Launcher app) async {
  await tester.runAsync(app.stopHost);
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 1));
}

/// What the launch did, in order, for the test to check.
class _Log {
  final List<String> order = [];
  int prepares = 0;
  int hostStarts = 0;
  int routes = 0;
}

/// Records the route the launch pushes; the app's own root route is not a [ToyWipeRoute].
class _RouteLog extends NavigatorObserver {
  _RouteLog(this.log);

  final _Log log;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is! ToyWipeRoute) return;
    log.routes++;
    log.order.add('route opened');
  }
}

/// The context and ref of the screen that launches the host, captured while it is built.
class _Launcher {
  BuildContext? _context;
  WidgetRef? _ref;
  late ProviderContainer container;
  late FakeClient tv;

  /// The launch button's screen; hiding it swaps it out, as a status change swaps the panel, and the app stays.
  final ValueNotifier<bool> buttonShown = ValueNotifier<bool>(true);

  BuildContext get context => _context!;
  WidgetRef get ref => _ref!;

  void hideButton() => buttonShown.value = false;

  /// The TV connects: its client reports connected.
  void connectTv() => tv.emit(const ClientSnapshot(status: ClientStatus.connected));

  /// Stops the host a test started. Run it through `tester.runAsync`: the host's stop completes on real async work,
  /// which the fake-async zone of `testWidgets` never finishes, so the test would hang at its end.
  Future<void> stopHost() async {
    if (container.read(hostingProvider) != null) await container.read(hostingProvider.notifier).stop();
  }
}

/// Pumps a screen that can launch a host, with the host's fakes and [prepare] (null = nothing to prepare).
Future<_Launcher> _pumpLauncher(
  WidgetTester tester, {
  required _Log log,
  required Future<void> Function()? prepare,
}) async {
  final dir = Directory.systemTemp.createTempSync('thumb-party-host-prepare-');
  addTearDown(() => dir.deleteSync(recursive: true));
  SharedPreferences.setMockInitialValues({});
  final prefs = (await tester.runAsync(SharedPreferences.getInstance))!;
  final tv = FakeClient();
  final container = ProviderContainer(
    overrides: [
      ...phoneHostOverrides(directories: TempHostDirectories(dir)),
      prefsProvider.overrideWithValue(prefs),
      party.prefsProvider.overrideWith((ref) => ref.watch(prefsProvider)),
      identityProvider.overrideWithValue(
        const ControllerIdentity(controllerId: 'phone-1', name: 'Phone', platform: 'test', appVersion: 't'),
      ),
      tvClientProvider.overrideWithValue(tv),
      discoveryProvider.overrideWithValue(FakeDiscovery()),
      party.advertiserProvider.overrideWithValue(party_test.FakeAdvertiser()),
      party.soundPlayerProvider.overrideWithValue(party_test.FakeSoundPlayer()),
      party.screenAwakeProvider.overrideWithValue(party_test.FakeScreenAwake()),
      phoneGodotPrepareProvider.overrideWithValue(prepare),
    ],
  );
  addTearDown(container.dispose);
  container.listen(hostingProvider, (_, next) {
    if (next == null) return;
    log.hostStarts++;
    log.order.add('host started');
  });

  final launcher = _Launcher()
    ..container = container
    ..tv = tv;
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: party.ToyLookScope(
        look: container.read(party.toyLookProvider),
        child: MaterialApp(
          theme: party.toyTheme(container.read(party.toyLookProvider)),
          navigatorObservers: [_RouteLog(log)],
          home: ValueListenableBuilder<bool>(
            valueListenable: launcher.buttonShown,
            builder: (_, shown, _) => shown
                ? Consumer(
                    builder: (context, ref, _) {
                      launcher
                        .._context = context
                        .._ref = ref;
                      return const SizedBox();
                    },
                  )
                : const SizedBox(),
          ),
        ),
      ),
    ),
  );
  return launcher;
}
