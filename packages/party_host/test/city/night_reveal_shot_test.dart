import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/night_harness.dart';
import '../support/toy_fonts.dart';

/// The pictures of the night reveal at three sizes: two phones and a laptop, at pixel ratio 1 (true size). The pictures are
/// written only when the environment variable [_folderVariable] names a folder; the screen is found in every run.
const _folderVariable = 'NIGHTREVEAL_SHOTS_DIR';

/// The three sizes, each with the name its picture file carries.
const _sizes = <({Size device, String name})>[
  (device: Size(640, 360), name: '640x360'),
  (device: Size(844, 390), name: '844x390'),
  (device: Size(1280, 800), name: '1280x800'),
];

/// The crew in the pictures: short child-like names, and one 10-letter name (the longest a nickname keeps).
const _crew = [('p1', 1, 'Mia'), ('p2', 2, 'Leo'), ('p3', 3, 'Kim'), ('p4', 4, 'Alexandria')];

/// The round's points: the crew's order, first to last.
const _points = {'p1': 5, 'p2': 4, 'p3': 3, 'p4': 2};

/// The first round's counters: the first helper carried the most home (the night's sum, as the reveal shows it).
const _stats = {
  'p1': {'carries': 3},
  'p2': {'carries': 1},
};

final _folder = Platform.environment[_folderVariable];

/// Mounts [home] the way a host app does, with the frame above the navigator at [device]'s size and a device pixel ratio of
/// 1 (the same mount as `night_reveal_frame_test.dart`).
Future<void> _pumpFrame(WidgetTester tester, Size device, {required Widget home}) async {
  final look = ToyLook.build(palette: ToyPalette.sunny, tv: true);
  tester.view.physicalSize = device;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        soundPlayerProvider.overrideWithValue(FakeSoundPlayer()),
        gamePlayersProvider.overrideWith(TestRoster.new),
        hostServiceProvider.overrideWithValue(FakeHostService(sampleState())),
      ],
      child: ToyStillSky(
        child: ToyLookScope(
          look: look,
          child: MaterialApp(theme: toyTheme(look), builder: hostFrameBuilder, home: home),
        ),
      ),
    ),
  );
}

/// Writes the screen as it is drawn to `<folder>/<name>.png` at pixel ratio 1.
Future<void> _shot(WidgetTester tester, Size device, String name) async {
  await tester.pump();
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & device);
    final png = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    final directory = Directory(_folder!)..createSync(recursive: true);
    await File('${directory.path}/$name.png').writeAsBytes(png);
  });
}

void main() {
  // The look's own fonts: the picture's words are measured in the device's font, not the test's box-per-letter font.
  setUpAll(loadLookFonts);

  for (final size in _sizes) {
    testWidgets('the night reveal at ${size.name}, a short crew and a ten-letter name', (tester) async {
      await _pumpFrame(tester, size.device, home: const NightRevealScreen());
      final container = ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
      (container.read(gamePlayersProvider.notifier) as TestRoster).put([
        for (final (id, number, nickname) in _crew) nightPlayer(id, number, nickname),
      ]);
      final night = container.read(partyNightProvider.notifier)..start(length: NightLength.three, awards: threeAwards);
      for (var i = 0; i < 3; i++) {
        night.recordRound(roundResult(points: _points, stats: i == 0 ? _stats : const {}));
      }
      await tester.pump();

      expect(find.byKey(const Key('nightReveal')), findsOneWidget, reason: 'the reveal is on the screen');
      if (_folder == null) return;
      await _shot(tester, size.device, 'night-reveal-${size.name}');
    });
  }
}
