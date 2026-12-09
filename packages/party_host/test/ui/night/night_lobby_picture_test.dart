import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';

import '../../support/lobby_harness.dart';

/// startseq slices 4a and 4b: pictures of the map lobby for a person to look at, written to build/startseq/: 3 players at
/// phone size and 8 players at laptop size. Each asserts only that the lobby drew and the file was written.
void main() {
  Future<void> picture(WidgetTester tester, {required int players, required Size size, required String file}) async {
    await pumpLobby(tester, players: players, size: size);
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
      final out = File('build/startseq/$file');
      await out.parent.create(recursive: true);
      await out.writeAsBytes(bytes!);
    });
    expect(File('build/startseq/$file').lengthSync(), greaterThan(1000));
  }

  testWidgets('the lobby with 3 players at phone size writes build/startseq/lobby-3p.png', (tester) async {
    await picture(tester, players: 3, size: const Size(844, 390), file: 'lobby-3p.png');
  });

  testWidgets('the lobby with 8 players at laptop size writes build/startseq/lobby-8p-1280.png', (tester) async {
    await picture(tester, players: 8, size: const Size(1280, 800), file: 'lobby-8p-1280.png');
  });
}
