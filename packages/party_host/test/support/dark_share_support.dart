import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_marks.dart' show debugCityTextSink;
import 'package:party_host/src/city/art/city_overlay_painter.dart' show CityOverlayPainter;

import 'pixels.dart';

/// Section 6 of docs/design/lighting.md: the play area stays bright. A board pixel is "near black" when its WCAG relative
/// luminance is below [nearBlack]; under [darkShareLimit] of the board's pixels may be, with text and token boxes left out.
const double nearBlack = 0.01;
const double darkShareLimit = 0.05;

/// How far a text or token box is grown before it is left out, in px.
const double maskInflate = 2;

/// sRGB channel (0-255) to linear light.
final List<double> _linear = List<double>.generate(256, (c) {
  final v = c / 255;
  return v <= 0.04045 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
});

/// The WCAG relative luminance of [rgb] (0xRRGGBB): 0.2126 R + 0.7152 G + 0.0722 B on linear sRGB.
double relativeLuminance(int rgb) =>
    0.2126 * _linear[rgb >> 16 & 0xFF] + 0.7152 * _linear[rgb >> 8 & 0xFF] + 0.0722 * _linear[rgb & 0xFF];

/// What [measureDarkShare] counted.
final class DarkShare {
  const DarkShare({required this.counted, required this.dark, required this.masked});

  /// Board pixels counted (the board's pixels less the masked ones).
  final int counted;

  /// Counted pixels under [nearBlack].
  final int dark;

  /// Board pixels left out because a text or token box covers them.
  final int masked;

  /// The dark pixels' share of the counted ones, 0 to 1.
  double get share => counted == 0 ? 0 : dark / counted;

  String get percent => '${(100 * share).toStringAsFixed(2)}%';

  @override
  String toString() => '$percent dark ($dark of $counted counted, $masked masked)';
}

/// The share of near-black pixels in [board] (logical px, clipped to the frame), leaving out [masks] grown by
/// [maskInflate].
DarkShare measureDarkShare(Pixels pixels, Rect board, List<Rect> masks) {
  final width = pixels.width;
  final height = pixels.height;
  final area = board.intersect(Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()));
  final left = area.left.floor();
  final top = area.top.floor();
  final right = area.right.ceil();
  final bottom = area.bottom.ceil();
  final hidden = Uint8List(width * height);
  for (final mask in masks) {
    final box = mask.inflate(maskInflate);
    final x1 = math.min(width, box.right.ceil());
    final y1 = math.min(height, box.bottom.ceil());
    for (var y = math.max(0, box.top.floor()); y < y1; y++) {
      for (var x = math.max(0, box.left.floor()); x < x1; x++) {
        hidden[y * width + x] = 1;
      }
    }
  }
  var counted = 0;
  var dark = 0;
  var masked = 0;
  for (var y = top; y < bottom; y++) {
    for (var x = left; x < right; x++) {
      if (hidden[y * width + x] == 1) {
        masked++;
        continue;
      }
      counted++;
      if (relativeLuminance(pixels.at(x, y)) < nearBlack) dark++;
    }
  }
  return DarkShare(counted: counted, dark: dark, masked: masked);
}

/// The union of every [CityMapView] on the screen: the board.
Rect boardRect(WidgetTester tester) {
  final views = find.byType(CityMapView);
  expect(views, findsWidgets, reason: 'the screen draws a board');
  var board = tester.getRect(views.first);
  for (var i = 1; i < views.evaluate().length; i++) {
    board = board.expandToInclude(tester.getRect(views.at(i)));
  }
  return board;
}

/// Every [CityMapView] on the screen.
List<CityMapView> boardViews(WidgetTester tester) => tester.widgetList<CityMapView>(find.byType(CityMapView)).toList();

/// The boxes of every drawn text (paragraphs and the map's canvas labels) and of every widget whose type name says token
/// or badge, in logical screen px.
List<Rect> textAndTokenBoxes(WidgetTester tester) {
  final boxes = <Rect>[];
  void walk(RenderObject node) {
    if (node is RenderCustomPaint && node.painter is CityOverlayPainter && node.attached && node.hasSize) {
      final toScreen = node.getTransformTo(null);
      debugCityTextSink = (text, fontPx, box, {required isNumber}) {
        boxes.add(MatrixUtils.transformRect(toScreen, box));
      };
      try {
        node.painter!.paint(ui.Canvas(ui.PictureRecorder()), node.size);
      } on AssertionError {
        // A board whose baked images the throwaway canvas can't take (the Title's, which shows no names) has no labels to mask.
      } finally {
        debugCityTextSink = null;
      }
    }
    if (node is RenderParagraph && node.attached && node.hasSize) {
      final toScreen = node.getTransformTo(null);
      final local = node.getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: node.text.toPlainText().length),
      );
      for (final box in local) {
        boxes.add(MatrixUtils.transformRect(toScreen, box.toRect()));
      }
    }
    node.visitChildren(walk);
  }

  walk(tester.binding.renderViews.first);
  for (final element in tester.allElements) {
    final name = element.widget.runtimeType.toString();
    final render = element.renderObject;
    if ((name.contains('Token') || name.contains('Badge')) &&
        render is RenderBox &&
        render.attached &&
        render.hasSize) {
      boxes.add(MatrixUtils.transformRect(render.getTransformTo(null), Offset.zero & render.size));
    }
  }
  return boxes;
}
