import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';

import '../../support/lobby_harness.dart';

/// startseq slice 4a: a picture of the map lobby with 3 players at phone size, written to build/startseq/lobby-3p.png for
/// a person to look at. It asserts only that the lobby drew and the file was written.
void main() {
  testWidgets('the lobby with 3 players at phone size writes build/startseq/lobby-3p.png', (tester) async {
    await pumpLobby(tester, size: const Size(844, 390));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(lobbyKey), findsOneWidget);

    // The lobby's whole page: the nearest repaint boundary above its frame is its route's.
    final page = find.ancestor(of: find.byType(HostFrameScreen), matching: find.byType(RepaintBoundary)).first;
    final render = tester.renderObject<RenderRepaintBoundary>(page);
    final bytes = await tester.runAsync(() async {
      final image = await render.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return data!.buffer.asUint8List();
    });
    await tester.runAsync(() async {
      final file = File('build/startseq/lobby-3p.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!);
    });
    expect(File('build/startseq/lobby-3p.png').lengthSync(), greaterThan(1000));
  });
}
