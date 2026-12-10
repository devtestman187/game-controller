import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';

import 'city/art/city_art_support.dart';
import 'support/opening_pump.dart';
import 'support/toy_fonts.dart';

/// The pictures of the opening (opening1a slice 6), drawn with the real fonts and the Material icon font at 2 device
/// pixels per logical pixel, and the checks that go with them: nothing overflows, every text lies inside the frame,
/// and Skip does too. The PNGs go under build/, which git ignores.

/// The folder the PNGs go to.
const _renderDir = 'build/opening-renders';

/// The pixel ratio of every picture.
const _ratio = 2.0;

/// The seconds each card of the long opening has been showing when it is drawn (the demo loops on a card, nothing
/// moves it on): the end of card 1's caption, everyone landed, the roads lit, Bolts.
const _beatSeconds = [3.0, 5.5, 4.5, 3.0];

/// The seconds the short card has been showing when it is drawn, after the roads have lit.
const _shortSeconds = 5.0;

/// One device the opening is drawn on.
typedef _Device = ({String name, Size size, bool phone});

const _tv = (name: 'tv-960x540', size: Size(960, 540), phone: false);
const _phone = (name: 'phone-852x393', size: Size(852, 393), phone: true);
const _small = (name: 'phone-640x360', size: Size(640, 360), phone: true);

/// The whole screen as a PNG, written to [_renderDir]/[name].png.
Future<void> _write(WidgetTester tester, String name) async {
  final size = tester.view.physicalSize / tester.view.devicePixelRatio;
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & size);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    Directory(_renderDir).createSync(recursive: true);
    File('$_renderDir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

/// Waits until the map's static layer has been built, so the picture shows the map.
Future<void> _untilMapBuilt(WidgetTester tester) async {
  final painters = tester
      .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
      .map((paint) => paint.painter)
      .whereType<CityPainter>();
  for (final painter in painters) {
    await untilBuilt(tester, painter.cache, painter.layout.size, () {}, pixelRatio: painter.pixelRatio);
  }
  await tester.pump();
}

/// The checks of every frame: no exception (an overflow is one), every Text inside the root, Skip inside it.
void _expectFits(WidgetTester tester, String what) {
  expect(tester.takeException(), isNull, reason: '$what: no overflow or exception');
  final frame = tester.getRect(find.byKey(openingRootKey)).inflate(0.5);
  bool inside(Rect r) => frame.contains(r.topLeft) && frame.contains(r.bottomRight);
  final skip = tester.getRect(find.byKey(openingSkipButtonKey));
  expect(inside(skip), isTrue, reason: '$what: Skip $skip in $frame');
  final texts = find.descendant(of: find.byKey(openingRootKey), matching: find.byType(Text));
  for (final element in texts.evaluate()) {
    final rect = tester.getRect(find.byWidget(element.widget));
    expect(inside(rect), isTrue, reason: '$what: "${(element.widget as Text).data}" $rect in $frame');
  }
}

/// Draws the long opening's [beats] (1 to 4) on [device] with [players], and writes one PNG for each.
void _longCase(_Device device, int players, List<int> beats) {
  final label = '${device.name}-${players}p';
  testWidgets('the long opening on ${device.name}, $players players: beats ${beats.first} to ${beats.last}', (
    tester,
  ) async {
    final pump = OpeningPump(players, phone: device.phone);
    await pump.open(tester, size: device.size, ratio: _ratio);
    await _untilMapBuilt(tester);
    var card = 1;
    for (final beat in beats) {
      while (card < beat) {
        await pump.next(tester);
        card++;
      }
      await tester.pump(Duration(milliseconds: (_beatSeconds[beat - 1] * 1000).round()));
      _expectFits(tester, '$label beat $beat');
      await _write(tester, '$label-beat$beat');
    }
  });
}

void main() {
  setUpAll(() async {
    await loadLookFonts();
    await loadMaterialIcons();
  });

  _longCase(_tv, 4, [1, 2, 3, 4]);
  _longCase(_tv, 8, [2, 3, 4]);
  _longCase(_phone, 1, [1, 2, 3, 4]);
  _longCase(_small, 1, [1, 2, 3, 4]);

  for (final players in [4, 8]) {
    testWidgets('the short opening on the TV, $players players', (tester) async {
      final pump = OpeningPump(players, long: false);
      await pump.open(tester, size: _tv.size, ratio: _ratio);
      await _untilMapBuilt(tester);
      await tester.pump(Duration(milliseconds: (_shortSeconds * 1000).round()));
      _expectFits(tester, 'short ${_tv.name}-${players}p');
      await _write(tester, 'short-${_tv.name}-${players}p');
    });
  }
}
