import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';

import 'support/all_looks.dart';

/// The environment variable that names the folder the PNGs go to, and the folder used without it.
const _renderDirVariable = 'K1_RENDER_DIR';
const _defaultRenderDir = 'E:/AI/m17-scoping/remoteshop1a2-renders';

/// One look the start card is drawn in: its file name part, the look, and the device size in px.
typedef _Frame = ({String name, HostLook look, Size device});

/// The TV's 1920x1080 screen draws the 960x540 frame at scale 2, as the real TV does; the phone host's is 640x360.
const _frames = <_Frame>[
  (name: 'tv', look: HostLook.tv, device: Size(1920, 1080)),
  (name: 'phone', look: HostLook.menu, device: Size(640, 360)),
];

final _boundaryKey = GlobalKey();

/// The folder the files are written to, made when missing, or null when it cannot be made.
Directory? _renderDir() {
  final directory = Directory(Platform.environment[_renderDirVariable] ?? _defaultRenderDir);
  try {
    directory.createSync(recursive: true);
    return directory;
  } on FileSystemException {
    // The folder is a convenience for the owner; without it the test still renders and checks.
    return null;
  }
}

/// Mounts the start card in the host frame over the app's background, with no seat or with one.
Future<void> _mount(WidgetTester tester, _Frame frame, {required bool isLive}) async {
  final fake = await pumpHostLook(
    tester,
    frame.look,
    size: frame.device,
    screen: Builder(
      builder: (context) =>
          hostFrameBuilder(context, RepaintBoundary(key: _boundaryKey, child: const NightStartScreen(seed: 7))),
    ),
  );
  // The sample state's own two phones are the seats; a card with no seat has none of them.
  if (!isLive) {
    fake.removeController('p1');
    fake.removeController('p2');
    fake.emit();
  }
  await tester.pumpAndSettle();
}

/// The PNG of the mounted screen at pixel ratio 1.
Future<Uint8List> _png(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_boundaryKey));
  final bytes = await tester.runAsync(() async {
    final image = await boundary.toImage();
    return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  });
  return bytes!;
}

void main() {
  testWidgets('renders the start card waiting and live in the TV look and on a phone host', (tester) async {
    final directory = _renderDir();
    var written = 0;
    for (final frame in _frames) {
      for (final isLive in [false, true]) {
        await tester.pumpWidget(const SizedBox.shrink());
        await _mount(tester, frame, isLive: isLive);
        expect(find.text('Waiting for a player...'), isLive ? findsNothing : findsOneWidget, reason: frame.name);
        expect(tester.takeException(), isNull, reason: '${frame.name} draws without an overflow');
        final png = await _png(tester);
        await tester.runAsync(() async {
          if (directory != null) {
            await File('${directory.path}/k1-${isLive ? 'live' : 'waiting'}-${frame.name}-after.png').writeAsBytes(png);
          }
        });
        written++;
      }
    }
    expect(written, _frames.length * 2);
  });
}
