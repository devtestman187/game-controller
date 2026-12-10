import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/text/shop_text.dart';
import 'package:party_host/src/ui/stop_countdown_overlay.dart';
import 'package:toy_look/toy_look.dart';

import '../support/all_looks.dart';
import '../support/countdown_rig.dart';
import '../support/pixels.dart';
import '../support/toy_fonts.dart';

/// The real-font pictures of the "Building in" count (countdown1 c3): the real stop view and panel in the real host
/// screen with Fredoka and Nunito, at 2x, with the hold at 5 and counting down. The test asserts the numbers the
/// pictures were approved with (the digit's ink 137 / 100 / 87 px high at 960x540 / 852x393 / 640x360, the text
/// inside the panel, the dial equal to the number) and, when the folder can be made, writes the PNGs and measure.txt.

/// The folder the PNGs and measure.txt go to (under build/, which git ignores).
const _renderDir = 'build/countdown-renders';

/// The pixel ratio of the pictures.
const _pixelRatio = 2.0;

/// How far the measured digit height may be from the picture's, in px.
const _inkTolerancePx = 3.0;

/// The gold of the digit, 0xRRGGBB, and how far a pixel may be from it and still count as gold (a channel).
const _gold = 0xFFD23F;
const _goldGap = 24;

/// A pixel row counts as digit ink with this many gold pixels in it (at 2x), so a stray pixel is not a row.
const _inkRowPixels = 3;

/// How far above and below the number's box the ink is looked for, as a share of the box's height, so a digit that
/// sits off its box still counts whole.
const _inkPadShare = 0.12;

/// The ink ratio the test measures the real Fredoka 700 "5" at: a font size big enough to count rows exactly.
const _ratioFontPx = 400.0;

/// How far the measured ink ratio may be from the overlay's constant.
const _ratioTolerance = 0.006;

/// How far out of the panel a rect may be and still count as in it, for rounding, in px.
const _insideSlackPx = 0.6;

/// One picture: its name, the device it is drawn on, the look, the seats, who sits at the host screen, the digit's ink
/// height the picture shows (0 for none to check), and the numbers to take after the hold's 5.
typedef _Frame = ({String name, Size device, HostLook look, int players, HostSeat host, double ink, List<int> steps});

// The host phone's frames (cd-phone-*) read 135 and 123.5: its map shop fills the screen, so the digit is a share of the
// screen's height (A4); the old 100 and 87 were shares of the map panel beside the seat column.
const _frames = <_Frame>[
  (
    name: 'cd-tv-960x540',
    device: Size(960, 540),
    look: HostLook.tv,
    players: 4,
    host: HostSeat.none,
    ink: 137,
    steps: [4, 3, 2, 1],
  ),
  (
    name: 'cd-phone-852x393',
    device: Size(852, 393),
    look: HostLook.menu,
    players: 4,
    host: HostSeat.phone,
    ink: 135,
    steps: [],
  ),
  (
    name: 'cd-phone-640x360',
    device: Size(640, 360),
    look: HostLook.menu,
    players: 4,
    host: HostSeat.phone,
    ink: 123.5,
    steps: [],
  ),
  (
    name: 'cd-tv8-960x540',
    device: Size(960, 540),
    look: HostLook.tv,
    players: 8,
    host: HostSeat.none,
    ink: 137,
    steps: [],
  ),
  (
    name: 'cd-tv-960x600',
    device: Size(960, 600),
    look: HostLook.tv,
    players: 4,
    host: HostSeat.none,
    ink: 0,
    steps: [],
  ),
  (
    name: 'cd-tv-1200x540',
    device: Size(1200, 540),
    look: HostLook.tv,
    players: 4,
    host: HostSeat.none,
    ink: 0,
    steps: [],
  ),
];

/// The measure.txt lines of the run.
final _lines = <String>[];

/// The folder, made when missing, or null when it cannot be made: the pictures are a convenience, the asserts are not.
Directory? _folder() {
  try {
    return Directory(_renderDir)..createSync(recursive: true);
  } on FileSystemException {
    return null;
  }
}

typedef _Shot = ({Uint8List rgba, Uint8List png, int width});

/// The whole screen as the host drew it, at [_pixelRatio]: raw pixels to measure and a PNG to keep.
Future<_Shot> _shoot(WidgetTester tester, Size device) async {
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  return (await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & device, pixelRatio: _pixelRatio);
    final rgba = (await image.toByteData())!.buffer.asUint8List();
    final png = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    return (rgba: rgba, png: png, width: image.width);
  }))!;
}

/// The box, in logical px, of the gold ink in [shot] inside [region] (logical px): from the first to the last pixel
/// row, and the first to the last pixel column, with gold in them. This reads the rendered pixels, not the layout.
Rect _inkBox(_Shot shot, Rect region) {
  final left = (region.left * _pixelRatio).floor();
  final right = (region.right * _pixelRatio).ceil();
  final top = (region.top * _pixelRatio).floor();
  final bottom = (region.bottom * _pixelRatio).ceil();
  final pixels = Pixels(shot.rgba, shot.width);
  final rows = <int>[];
  final columns = <int, int>{};
  for (var y = top; y < bottom; y++) {
    var gold = 0;
    for (var x = left; x < right; x++) {
      if (colourGap(pixels.at(x, y), _gold) <= _goldGap) {
        gold++;
        columns[x] = (columns[x] ?? 0) + 1;
      }
    }
    if (gold >= _inkRowPixels) rows.add(y);
  }
  final xs = [
    for (final e in columns.entries)
      if (e.value >= _inkRowPixels) e.key,
  ]..sort();
  if (rows.isEmpty || xs.isEmpty) return Rect.zero;
  return Rect.fromLTRB(
    xs.first / _pixelRatio,
    rows.first / _pixelRatio,
    (xs.last + 1) / _pixelRatio,
    (rows.last + 1) / _pixelRatio,
  );
}

/// The centers of the digit's gold ink in the Dec 1 mockups (countdown-mockups c-pick-tv8/852/640, measured on the
/// pictures), in frame px: the picture's own placement, which the render must match. The TV entry moved with map-home
/// B4: the map fills the frame now, so the number stands in the frame's middle (it was the middle of the old map panel,
/// 291.5 x 277.2, beside the seat column); its size is unchanged.
const _mockupCenters = <String, Offset>{
  'cd-tv-960x540': Offset(479.0, 284.8),
  'cd-phone-852x393': Offset(234.2, 145.2),
  'cd-phone-640x360': Offset(214.2, 132.2),
};

/// How far the digit's ink center may be from the mockup's, in px.
const _centerTolerancePx = 3.0;

String _r(Rect r) =>
    '(${r.left.toStringAsFixed(1)},${r.top.toStringAsFixed(1)},${r.width.toStringAsFixed(1)}x${r.height.toStringAsFixed(1)})';

bool _isInside(Rect inner, Rect outer) =>
    inner.left >= outer.left - _insideSlackPx &&
    inner.top >= outer.top - _insideSlackPx &&
    inner.right <= outer.right + _insideSlackPx &&
    inner.bottom <= outer.bottom + _insideSlackPx;

String _dial(WidgetTester tester) => dialText(tester);

String _digit(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('stopCountdownDigit'))).data!;

/// Locks every seat in (the host seat through its shop panel's own buttons) so the hold starts at 5.
Future<CountdownRig> _mountHeld(WidgetTester tester, _Frame f) async {
  final rig = await mountCountdown(tester, device: f.device, look: f.look, players: f.players, host: f.host);
  await rig.lockEveryone(tester);
  if (f.host != HostSeat.none) {
    expect(find.byKey(changeKey(f.host)), findsOneWidget, reason: '${f.name}: the button takes the lock back');
  }
  return rig;
}

/// Checks and records the picture on screen, as [file] in [folder].
Future<double> _record(WidgetTester tester, Directory? folder, _Frame f, String file, {required int number}) async {
  expect(find.byKey(const Key('stopCountdown')), findsOneWidget, reason: '$file: the overlay is up');
  expect(_digit(tester), '$number', reason: '$file: the number');
  expect(_dial(tester), '$number', reason: '$file: the dial reads the number');
  final panel = tester.getRect(find.byKey(const Key('stopMap')));
  final block = tester.getRect(find.byKey(const Key('stopCountdownBlock')));
  final label = tester.getRect(find.byKey(const Key('stopCountdownLabel')));
  final digit = tester.getRect(find.byKey(const Key('stopCountdownNumber')));
  final isInside = _isInside(block, panel) && _isInside(label, panel) && _isInside(digit, panel);
  expect(isInside, isTrue, reason: '$file: block $block label $label number $digit leave the panel $panel');
  // The TV sizes (wider than the phone's 852): the label's box and the digit's box never overlap.
  if (f.device.width > 852) {
    expect(label.overlaps(digit), isFalse, reason: '$file: the label $label overlaps the digit $digit');
  }
  final shot = await _shoot(tester, f.device);
  final pad = digit.height * _inkPadShare;
  final inkRect = _inkBox(
    shot,
    Rect.fromLTRB(digit.left - pad, digit.top - pad, digit.right + pad, digit.bottom + pad),
  );
  final ink = inkRect.height;
  expect(_isInside(inkRect, panel), isTrue, reason: '$file: the digit ink $inkRect leaves the panel $panel');
  // The host phone's overlay is over its full-screen map shop, not the mockup's map panel: only the overlay test centers it.
  final mockup = f.host == HostSeat.phone ? null : _mockupCenters[f.name];
  if (mockup != null && number == 5) {
    expect(
      (inkRect.center - mockup).distance,
      lessThanOrEqualTo(_centerTolerancePx),
      reason: '$file: the digit ink center ${inkRect.center} is not the mockup\'s $mockup',
    );
    expect((inkRect.center.dx - mockup.dx).abs(), lessThanOrEqualTo(_centerTolerancePx), reason: '$file: x');
    expect((inkRect.center.dy - mockup.dy).abs(), lessThanOrEqualTo(_centerTolerancePx), reason: '$file: y');
  }
  final bodyPx = tester.widget<StopCountdownOverlay>(find.byKey(const Key('stopCountdown'))).bodyPx;
  final scale = (f.device.width / 960) < (f.device.height / 540) ? f.device.width / 960 : f.device.height / 540;
  _lines.add(
    '$file panel=${_r(panel)} ink=${ink.toStringAsFixed(1)} inkTop=${inkRect.top.toStringAsFixed(1)} '
    'inkBottom=${inkRect.bottom.toStringAsFixed(1)} inkCenter=(${inkRect.center.dx.toStringAsFixed(1)},'
    '${inkRect.center.dy.toStringAsFixed(1)}) block=${_r(block)} inside=${isInside ? 'yes' : 'no'} '
    'body=${bodyPx.toStringAsFixed(1)} scale=${scale.toStringAsFixed(4)}',
  );
  if (folder != null) {
    try {
      await tester.runAsync(() => File('${folder.path}/$file.png').writeAsBytes(shot.png));
    } on FileSystemException {
      // A picture that cannot be written never fails the asserts.
    }
  }
  return ink;
}

/// Where the ink of [text] in [style] sits in its line box (`height: 1`) at [_ratioFontPx], as shares of the font size
/// from the box's top: the first and last pixel rows with ink in them.
Future<({double top, double bottom})> _inkSpan(WidgetTester tester, String text, TextStyle style) async {
  final boundary = GlobalKey();
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: RepaintBoundary(
        key: boundary,
        child: SizedBox(
          width: 8 * _ratioFontPx,
          height: 3 * _ratioFontPx,
          child: Center(
            child: Text(
              text,
              softWrap: false,
              style: style.copyWith(
                fontSize: _ratioFontPx,
                height: 1,
                leadingDistribution: TextLeadingDistribution.even,
                color: const Color(0xFFFFD23F),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  final boxTop = tester.getTopLeft(find.byType(Text)).dy;
  final render = tester.renderObject<RenderRepaintBoundary>(find.byKey(boundary));
  final shot = await tester.runAsync(() async {
    final image = await render.toImage();
    return (rgba: (await image.toByteData())!.buffer.asUint8List(), width: image.width, height: image.height);
  });
  final pixels = Pixels(shot!.rgba, shot.width);
  int? first;
  int? last;
  for (var y = 0; y < shot.height; y++) {
    var gold = 0;
    for (var x = 0; x < shot.width; x++) {
      if (colourGap(pixels.at(x, y), _gold) <= _goldGap) gold++;
    }
    if (gold >= _inkRowPixels) {
      first ??= y;
      last = y + 1;
    }
  }
  return (top: (first! - boxTop) / _ratioFontPx, bottom: (last! - boxTop) / _ratioFontPx);
}

void main() {
  setUpAll(loadLookFonts);

  testWidgets('the real Fredoka 700 "5" is stopCountdownInkRatio of its font size high and its ink starts '
      'stopCountdownDigitInkTop down the line; the label\'s ink spans its constants', (tester) async {
    final base = ToyType.frame.title;
    final digitStyle = base.copyWith(
      fontWeight: FontWeight.w700,
      fontVariations: const [ui.FontVariation('wght', 700)],
    );
    final digit = await _inkSpan(tester, '5', digitStyle);
    final label = await _inkSpan(tester, ShopText.buildingIn, base);
    _lines.add(
      'ink of "5", Fredoka 700, per font px: top ${digit.top.toStringAsFixed(4)} height '
      '${(digit.bottom - digit.top).toStringAsFixed(4)}; label: top ${label.top.toStringAsFixed(4)} '
      'bottom ${label.bottom.toStringAsFixed(4)}',
    );
    expect(digit.bottom - digit.top, closeTo(stopCountdownInkRatio, _ratioTolerance), reason: 'ink ratio $digit');
    expect(digit.top, closeTo(stopCountdownDigitInkTop, _ratioTolerance), reason: 'digit ink top $digit');
    expect(label.top, closeTo(stopCountdownLabelInkTop, _ratioTolerance), reason: 'label ink top $label');
    expect(label.bottom, closeTo(stopCountdownLabelInkBottom, _ratioTolerance), reason: 'label ink bottom $label');
  });

  testWidgets('the pictures: ink 137 / 100 / 87, text inside the panel, dial equal to the number', (tester) async {
    final folder = _folder();
    final inks = <String, double>{};
    for (final f in _frames) {
      final rig = await _mountHeld(tester, f);
      inks[f.name] = await _record(tester, folder, f, '${f.name}-5', number: 5);
      var number = 5;
      for (final step in f.steps) {
        // Left a hair under the whole second, so the number has just flipped.
        await rig.advance(tester, (number - step) * 1000 + 2);
        number = step;
        await _record(tester, folder, f, '${f.name}-$step', number: step);
      }
      await rig.unmount(tester);
    }
    if (folder != null) {
      try {
        await tester.runAsync(() => File('${folder.path}/measure.txt').writeAsString('${_lines.join('\n')}\n'));
      } on FileSystemException {
        // As above.
      }
    }
    for (final f in _frames.where((f) => f.ink > 0)) {
      expect(
        inks[f.name],
        closeTo(f.ink, _inkTolerancePx),
        reason: '${f.name}: digit ink height\n${_lines.join('\n')}',
      );
    }
  });
}
