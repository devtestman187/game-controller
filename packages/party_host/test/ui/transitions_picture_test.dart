import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/ui/map_home_way_on.dart';
import 'package:toy_look/toy_look.dart';

import '../support/toy_fonts.dart';

/// startseq slice 5: pictures of the wipe between pages and of the title card, for a person to look at. They are
/// written to build/startseq/ and each asserts only that the frame drew and the file was written.

final _tvLook = ToyLook.build(palette: ToyPalette.sunny, tv: true);

/// Captures the frame under [key] as a PNG into build/startseq/[file].
Future<void> _capture(WidgetTester tester, GlobalKey key, String file) async {
  final bytes = await tester.runAsync(() async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
    final image = await boundary.toImage();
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

void main() {
  setUpAll(loadLookFonts);

  testWidgets('the wipe from a home page to the next page at 0.12 s and 0.37 s', (tester) async {
    tester.view.physicalSize = const Size(800, 450);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final boundaryKey = GlobalKey();
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      ProviderScope(
        child: ToyLookScope(
          look: _tvLook,
          child: RepaintBoundary(
            key: boundaryKey,
            child: MaterialApp(
              navigatorKey: navigatorKey,
              debugShowCheckedModeBanner: false,
              home: const Scaffold(
                backgroundColor: Color(0xFF1B5E20),
                body: Center(
                  child: Text('HOME', style: TextStyle(fontSize: 96, color: Colors.white)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final route = ToyWipeRoute<void>(
      builder: (_) => const Scaffold(
        backgroundColor: Color(0xFFFFC107),
        body: Center(
          child: Text('NEXT', style: TextStyle(fontSize: 96, color: Colors.black)),
        ),
      ),
    );
    navigatorKey.currentState!.push<void>(route);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 120));
    expect(route.animation!.value, closeTo(0.24, 0.05));
    await _capture(tester, boundaryKey, 'wipe_0_12s.png');

    await tester.pump(const Duration(milliseconds: 250));
    expect(route.animation!.value, closeTo(0.74, 0.05));
    await _capture(tester, boundaryKey, 'wipe_0_37s.png');
  });

  testWidgets('the title card for the next game on a plain stage', (tester) async {
    tester.view.physicalSize = const Size(960, 540);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final boundaryKey = GlobalKey();
    final stage = CityStage.fit(const Size(960, 540));
    await tester.pumpWidget(
      ProviderScope(
        child: ToyLookScope(
          look: _tvLook,
          child: RepaintBoundary(
            key: boundaryKey,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              home: Scaffold(
                backgroundColor: const Color(0xFF263238),
                body: Stack(
                  children: [
                    MapHomeWayOn(
                      stage: stage,
                      pixelRatio: 1,
                      wait: const NightPacing().howTo,
                      round: 3,
                      nextText: 'Next: Shape Race',
                      onStart: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('howToTitleCard')), findsOneWidget);

    await _capture(tester, boundaryKey, 'title_card.png');
  });
}
