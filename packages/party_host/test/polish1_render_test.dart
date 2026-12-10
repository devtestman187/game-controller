import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/ui/night_setup_widgets.dart' show NightSetupRow;

import 'support/all_looks.dart';
import 'support/night_harness.dart';
import 'support/toy_fonts.dart';

/// The real-font checks of the walkthrough's F11 (opening1a polish1): the night setup screen and the start card at
/// the TV's 1920x1080 screen (a 960x540 frame at scale 2), in a Quick night and a City Rush night, and every award's
/// title in its tile at the start card's five sizes. The PNGs go under build/, which git ignores.

/// The folder the PNGs go to.
const _renderDir = 'build/polish1-renders';

/// The TV's screen, which draws the 960x540 frame at scale 2.
const _tv = Size(1920, 1080);

/// The seed the start card's awards are drawn from.
const _seed = 7;

/// The five devices of night_start_frame_test.dart, in the width of the frame each draws (the scale makes the frame
/// the device's shape at 540 px tall or more): 640x360, 852x393, 1024x768, 1280x800 and 1920x1080.
const _frameWidths = [960.0, 1170.6870229007634, 960.0, 960.0, 960.0];

/// The ink and the room an award tile keeps around its text, as award_tile.dart lays it out: the tile's padding.
const _tilePadding = ToySizes.space12;

/// A City Rush night: five games, fixed.
const _cityRush = NightSettings(length: NightLength.five, cityRush: true);

/// One night type the screens are drawn in.
typedef _Night = ({String name, NightSettings? settings});

const _nights = <_Night>[(name: 'quick', settings: null), (name: 'cityrush', settings: _cityRush)];

/// The list of the night setup.
Finder _list() => find.descendant(of: find.byKey(const Key('nightSetupList')), matching: find.byType(Scrollable));

/// Applies [night]'s settings, as the setup screen would save them.
Future<void> _apply(WidgetTester tester, _Night night) async {
  final settings = night.settings;
  if (settings != null) appContainer(tester).read(nightSettingsProvider.notifier).update(settings);
  await tester.pumpAndSettle();
}

/// The whole screen as a PNG, written to [_renderDir]/[name].png when the folder can be made.
Future<void> _write(WidgetTester tester, String name) async {
  final size = tester.view.physicalSize / tester.view.devicePixelRatio;
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & size);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    try {
      Directory(_renderDir).createSync(recursive: true);
      File('$_renderDir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    } on FileSystemException {
      // The folder is a convenience for the owner; the checks do not need it.
    }
  });
}

/// The titles of the awards whose title does not fit a tile [tileWidth] frame px wide on one line or two, or
/// whose second line the tile's height cuts off, measured in the tile as it is laid out.
Future<List<String>> _unfitAwards(WidgetTester tester, double tileWidth) async {
  final unfit = <String>[];
  for (final award in NightAward.values) {
    await tester.pumpWidget(const SizedBox.shrink());
    await pumpHostLook(
      tester,
      HostLook.tv,
      size: _tv,
      screen: Builder(
        builder: (context) => hostFrameBuilder(
          context,
          Center(
            child: SizedBox(
              width: tileWidth,
              child: AwardTile(award: award, colour: Colors.orange),
            ),
          ),
        ),
      ),
    );
    final title = find.text(award.title);
    final paragraph = tester.renderObject<RenderParagraph>(title);
    final text = tester.widget<Text>(title);
    final painter = TextPainter(
      text: TextSpan(text: award.title, style: text.style),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: paragraph.size.width);
    final cutOff = painter.height > paragraph.size.height + 0.01;
    final lines = painter.computeLineMetrics().length;
    painter.dispose();
    if (paragraph.didExceedMaxLines || cutOff || tester.takeException() != null) {
      unfit.add('${award.title} ($lines lines, ${paragraph.size.width.toStringAsFixed(0)} px wide)');
    }
  }
  return unfit;
}

void main() {
  setUpAll(() async {
    await loadLookFonts();
    // The pictures draw the icons, not boxes.
    await loadMaterialIcons();
  });

  testWidgets('every award title fits its start-card tile whole at the five sizes', (tester) async {
    final unfit = <String>[];
    for (final frameWidth in _frameWidths) {
      final tileWidth = (frameWidth - 2 * hostFrameGutterPx - 2 * awardTileGapPx) / 3;
      final here = await _unfitAwards(tester, tileWidth);
      unfit.addAll([for (final title in here) '$title at a ${tileWidth.toStringAsFixed(1)} px tile']);
    }
    expect(unfit, isEmpty, reason: 'a title is cut off or ellipsized in its tile');
    expect(awardTileHeightPx - 2 * _tilePadding, greaterThan(0));
  });

  for (final night in _nights) {
    // The list is 7 rows of label, chips and help at 22 px body text: far more than the 392 px body of the TV frame.
    // Where it does not fit, the screen says so with a "more below" arrow, and drops it at the end of the list.
    testWidgets('${night.name}: the setup list either fits the TV frame or shows a more-below arrow', (tester) async {
      await pumpHostLook(tester, HostLook.tv, screen: const NightSetupScreen(), size: _tv, framed: true);
      await _apply(tester, night);
      await _write(tester, 'setup-${night.name}-tv');

      expect(tester.takeException(), isNull, reason: 'nothing overflows');
      final position = tester.state<ScrollableState>(_list()).position;
      final footer = tester.getRect(find.byKey(const Key('hostFrameFooter')));
      // The list lives in the frame, drawn at 2 device px per frame px; these are frame px.
      debugPrint(
        '${night.name}: viewport ${position.viewportDimension} frame px, content '
        '${position.viewportDimension + position.maxScrollExtent} frame px',
      );
      final arrow = find.byKey(const Key('nightSetupMore'));
      if (position.maxScrollExtent == 0) {
        expect(arrow, findsNothing, reason: 'a list that fits needs no arrow');
        final lastRow = tester.getRect(find.byType(NightSetupRow).last);
        expect(
          lastRow.bottom - ToySizes.space24 * 2,
          lessThanOrEqualTo(footer.top),
          reason: 'Who picks is above the footer',
        );
        return;
      }
      expect(arrow, findsOneWidget, reason: 'the list runs on below the footer, so the arrow shows');
      final rect = tester.getRect(arrow);
      expect(rect.bottom, lessThanOrEqualTo(footer.top), reason: 'the arrow stands above the footer');
      expect(rect.top, greaterThan(tester.getRect(find.byKey(const Key('hostFrameHeader'))).bottom));
      expect(tester.takeException(), isNull);

      // A lazy list's extent is an estimate until its last row is built, and the Bolts section is a long row block at
      // its end: jump again until the end stops moving.
      for (var i = 0; i < 6; i++) {
        position.jumpTo(position.maxScrollExtent);
        await tester.pumpAndSettle();
      }
      expect(arrow, findsNothing, reason: 'at the end of the list there is no more below');
      position.jumpTo(0);
      await tester.pumpAndSettle();
      expect(arrow, findsOneWidget, reason: 'back at the top it shows again');
    });

    testWidgets('${night.name}: the start card draws its three award tiles whole at the TV frame', (tester) async {
      await pumpHostLook(
        tester,
        HostLook.tv,
        size: _tv,
        screen: Builder(builder: (context) => hostFrameBuilder(context, const NightStartScreen(seed: _seed))),
      );
      await _apply(tester, night);
      await _write(tester, 'start-${night.name}-tv');

      expect(tester.takeException(), isNull, reason: 'nothing overflows');
      expect(find.byType(AwardTile), findsNWidgets(3));
      for (var i = 0; i < 3; i++) {
        final award = tester.widget<AwardTile>(find.byType(AwardTile).at(i)).award;
        final paragraph = tester.renderObject<RenderParagraph>(find.text(award.title));
        expect(paragraph.didExceedMaxLines, isFalse, reason: '${award.title} is not cut with an ellipsis');
      }
    });
  }
}
