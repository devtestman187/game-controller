import 'dart:io';
import 'dart:ui' as ui;

import 'package:connection/connection.dart';
import 'package:controller/src/providers.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol/protocol.dart';
import 'package:test_game/test_game.dart';

import 'support/host_app.dart';
import 'support/joined.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

/// The pictures of topbar1 (the phone app with no top bar), true size (pixel ratio 1) at 852x393, 640x360 and 1180x820:
/// a round with the D-pad, a round with the Sticks, the joined phone's menu open, the host's start card with the code, the
/// joined phone's link banner and the host's "Thumb Party TV link lost" banner. They are written only when the environment variable
/// [_folderVariable] names a folder; a normal run skips this file.
const _folderVariable = 'TOPBAR1_SHOTS_DIR';

const _sizes = <({Size device, String suffix, bool tablet})>[
  (device: Size(852, 393), suffix: '852', tablet: false),
  (device: Size(640, 360), suffix: '640', tablet: false),
  (device: Size(1180, 820), suffix: '1180', tablet: true),
];

final _folder = Platform.environment[_folderVariable];

Finder _k(String key) => find.byKey(Key(key));

/// The client state of a host phone's own player, which a test can hold at a state of its own.
class _HeldLink extends ClientStateNotifier {
  static _HeldLink? last;
  ClientSnapshot? _held;

  @override
  ClientSnapshot build() {
    last = this;
    final client = ref.watch(clientProvider);
    final sub = client.changes.listen((s) {
      if (_held == null) state = s;
    });
    ref.onDispose(sub.cancel);
    return client.snapshot;
  }

  void hold(ClientSnapshot? s) {
    _held = s;
    state = s ?? ref.read(clientProvider).snapshot;
  }
}

/// Writes what is on screen, [size] big, as `topbar1-<name>-<suffix>.png`.
Future<void> _shot(WidgetTester tester, Size size, String suffix, String name) async {
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & size);
    final png = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    final directory = Directory(_folder!)..createSync(recursive: true);
    await File('${directory.path}/topbar1-$name-$suffix.png').writeAsBytes(png);
  });
}

/// A joined phone in a timed round (Round 2 of 5, 0:42 left), the strip showing.
Future<TestApp> _timedRound(WidgetTester tester, Size screen, bool tablet) async {
  final app = await pumpApp(tester, paired: true, screen: screen, tablet: tablet);
  app.client.emit(connected);
  await settle(tester);
  app.client.nowMs = 1000;
  app.client.viewStart(
    ViewStartMessage(
      game: arenaModule.id,
      snapshotVersion: arenaModule.snapshotVersion,
      setup: arenaSetup,
      hz: 60,
      round: 2,
      rounds: 5,
    ),
  );
  await settle(tester);
  app.client.viewFrame(FrameMessage(n: 1, atMs: 2000, snapshot: arena.toJson(), timeLeftMs: 42000));
  await settle(tester);
  return app;
}

/// Picks [mode] in the corner menu and closes the menu.
Future<void> _pickMode(WidgetTester tester, String mode) async {
  await tester.tap(_k('floatingDots'));
  await settle(tester);
  await tester.tap(_k('partyMenuMode-$mode'));
  await settle(tester);
  await tester.tap(_k('floatingDots'));
  await settle(tester);
}

void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadPuzzles);
  setUpAll(loadIconFont);

  for (final s in _sizes) {
    final label = '${s.device.width.toInt()}x${s.device.height.toInt()}';

    testWidgets('round with the D-pad, $label', (tester) async {
      await _timedRound(tester, s.device, s.tablet);
      await _pickMode(tester, 'dpad');
      expect(_k('dpad'), findsOneWidget);
      await _shot(tester, s.device, s.suffix, 'round-dpad');
    }, skip: _folder == null);

    testWidgets('round with the Sticks, $label', (tester) async {
      await _timedRound(tester, s.device, s.tablet);
      await _pickMode(tester, 'sticks');
      expect(_k('leftStick'), findsOneWidget);
      await _shot(tester, s.device, s.suffix, 'round-sticks');
    }, skip: _folder == null);

    testWidgets('joined menu open, $label', (tester) async {
      await _timedRound(tester, s.device, s.tablet);
      await tester.tap(_k('floatingDots'));
      await settle(tester);
      expect(_k('partyMenu'), findsOneWidget);
      await _shot(tester, s.device, s.suffix, 'joined-menu');
    }, skip: _folder == null);

    testWidgets('joined link banner, $label', (tester) async {
      final app = await _timedRound(tester, s.device, s.tablet);
      app.client.emit(connected.reconnecting(attempt: 3));
      await settle(tester);
      expect(_k('linkBanner'), findsOneWidget);
      await _shot(tester, s.device, s.suffix, 'joined-banner');
    }, skip: _folder == null);

    testWidgets('host start card with the code, $label', (tester) async {
      await pumpHostApp(tester, screen: s.device, tablet: s.tablet);
      final host = await enterHostMode(tester);
      await tester.tap(_k('pickPartyNight'));
      await untilShown(tester, _k('nightStartCode'), 'The start card\'s code pill');
      await settle(tester);
      await _shot(tester, s.device, s.suffix, 'host-start-card');
      await tester.runAsync(host.dispose);
    }, skip: _folder == null);

    testWidgets('host Thumb Party TV link lost banner, $label', (tester) async {
      await pumpHostApp(
        tester,
        screen: s.device,
        tablet: s.tablet,
        extra: [clientStateProvider.overrideWith(_HeldLink.new)],
      );
      final host = await soloRound(tester);
      _HeldLink.last!.hold(connected.reconnecting(attempt: 2));
      await settle(tester);
      expect(_k('linkBanner'), findsOneWidget);
      await _shot(tester, s.device, s.suffix, 'host-link-lost');
      _HeldLink.last!.hold(null);
      await settle(tester);
      await tester.runAsync(host.dispose);
    }, skip: _folder == null);
  }
}
