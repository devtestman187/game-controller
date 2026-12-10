import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:controller/src/ui/choices_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol/protocol.dart';

import 'support/pump_app.dart';
import 'support/test_font.dart';

/// The environment variables that name the folder the PNG goes to and the side (before or after) in its file name.
const _renderDirVariable = 'RS1A_RENDER_DIR';
const _sideVariable = 'RS1A_SIDE';
const _defaultRenderDir = 'E:/AI/m17-scoping/remoteshop1a-renders';
const _defaultSide = 'after';

/// The remote phone's screen, landscape, as the existing choices tests draw it.
const _phone = Size(667, 375);

/// How long the pick has left, in ms: enough that the countdown is still running in the picture.
const _pickEndsInMs = 12000;

const _save = ChoiceCard(id: 'save', title: 'Save +2', detail: 'Keep the Bolts', cost: 0);
const _build = ChoiceCard(id: 'build', title: 'Build', detail: 'A tower', cost: 3, maxCount: 3);
const _locked = ChoiceCard(id: 'gone', title: 'Sold out', enabled: false);

/// The folder the file is written to, made when missing, or null when it cannot be made.
Directory? _renderDir() {
  final directory = Directory(Platform.environment[_renderDirVariable] ?? _defaultRenderDir);
  try {
    directory.createSync(recursive: true);
    return directory;
  } on FileSystemException {
    // The folder is a convenience for the owner; without it the test still renders.
    return null;
  }
}

void main() {
  // The picture draws with the real fonts, not the test bundle's bars (S1c).
  setUpAll(loadHostFonts);
  setUpAll(loadIconFont);

  testWidgets('renders the remote phone stop shop card to a PNG with no exception', (tester) async {
    final directory = _renderDir();
    final side = Platform.environment[_sideVariable] ?? _defaultSide;
    final app = await pumpApp(tester, paired: true, screen: _phone);
    app.client.emit(connected);
    await settle(tester);
    app.client.choicesRound(
      const ChoicesMessage(
        round: 4,
        title: 'What now?',
        cards: [_save, _build, _locked],
        endsInMs: _pickEndsInMs,
        defaultId: 'save',
        currency: 'Bolts',
      ),
    );
    await tester.pump();
    await tester.pump();

    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.ancestor(of: find.byType(ChoicesOverlay), matching: find.byType(RepaintBoundary)).first,
    );
    final png = await tester.runAsync<Uint8List>(() async {
      final image = await boundary.toImage();
      return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    });
    final file = directory == null
        ? null
        : File('${directory.path}/phone-shop-${_phone.width.round()}x${_phone.height.round()}-$side.png');
    if (file != null) await tester.runAsync(() => file.writeAsBytes(png!));

    expect(file == null || file.existsSync(), isTrue);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 4));
  });
}
