import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;

import 'support/host_app.dart';
import 'support/host_stop.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

/// The picture of the map-home Part A close-out (A7) that needs the phone app: the host menu (P1m) opened from the three
/// dots on the host phone's stop, true size (pixel ratio 1) at 852x393 and 640x360. It is written only when the
/// environment variable [_folderVariable] names a folder; a normal run skips this file. The map pictures are in
/// party_host's maphome_shots_test.dart.
const _folderVariable = 'MAPHOME_SHOTS_DIR';

const _sizes = <({Size device, String suffix})>[
  (device: Size(852, 393), suffix: ''),
  (device: Size(640, 360), suffix: '-640'),
];

final _folder = Platform.environment[_folderVariable];

void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadPuzzles);
  setUpAll(loadIconFont);

  for (final size in _sizes) {
    testWidgets('P1m: the host menu on the host phone stop, at ${size.device.width.toInt()}', (tester) async {
      await pumpHostApp(tester, screen: size.device);
      final host = await hostAtStop(tester);
      await tester.tap(find.byKey(const Key('railDots')));
      await settle(tester);
      expect(find.byKey(const Key('partyMenu')), findsOneWidget);
      final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
      await tester.runAsync(() async {
        final image = await layer.toImage(Offset.zero & size.device);
        final png = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
        final directory = Directory(_folder!)..createSync(recursive: true);
        await File('${directory.path}/P1m-host-menu${size.suffix}.png').writeAsBytes(png);
      });
      hostContainer(tester).read(party.partyNightProvider.notifier).end();
      await settle(tester);
      await tester.runAsync(host.dispose);
    }, skip: _folder == null);
  }
}
