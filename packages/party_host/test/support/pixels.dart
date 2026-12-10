import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toy_look/toy_look.dart';

/// A frame's pixels, as the tests read them back: the red, green and blue of
/// each one, 0xRRGGBB.
final class Pixels {
  const Pixels(this._bytes, this._width, {int? height, this.png}) : height = height ?? 0;

  final Uint8List _bytes;
  final int _width;

  /// The frame's width in pixels.
  int get width => _width;

  /// The frame's height in pixels (0 when the frame was built without it).
  final int height;

  /// The frame as a PNG, when [screenPixels] was asked for it.
  final Uint8List? png;

  /// The colour of the pixel at ([x], [y]), 0xRRGGBB.
  int at(int x, int y) {
    final i = 4 * (y * _width + x);
    return _bytes[i] << 16 | _bytes[i + 1] << 8 | _bytes[i + 2];
  }
}

/// A colour as the pixels are: 0xRRGGBB.
int argb(Color colour) => colour.toARGB32() & 0xFFFFFF;

/// The largest gap in a channel between [a] and [b], both 0xRRGGBB.
int colourGap(int a, int b) => [
  ((a >> 16 & 0xFF) - (b >> 16 & 0xFF)).abs(),
  ((a >> 8 & 0xFF) - (b >> 8 & 0xFF)).abs(),
  ((a & 0xFF) - (b & 0xFF)).abs(),
].reduce((x, y) => x > y ? x : y);

/// The whole test screen as the harness drew it, so a test can say what a
/// screen paints outside its widgets' boxes — a badge's accessory does.
///
/// With [png] true the frame is also encoded as a PNG, in [Pixels.png].
Future<Pixels> screenPixels(WidgetTester tester, {bool png = false}) async {
  final size = tester.view.physicalSize / tester.view.devicePixelRatio;
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  return (await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & size);
    final raw = (await image.toByteData())!;
    final encoded = png ? (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List() : null;
    return Pixels(raw.buffer.asUint8List(), image.width, height: image.height, png: encoded);
  }))!;
}

/// How many pixels of [ink] a badge's accessory paints in the room its row
/// keeps above it: the band from [toyAccessoryHeadroom] above the badge's box
/// down to two of the disc's edge widths above it, so the disc's own edge is
/// left out, and across the middle half of its width, where the accessories
/// sit. An accessory the row clipped, or one not drawn, leaves none.
int accessoryInk(Pixels pixels, Rect badge, int ink, double edgeWidth) {
  final top = (badge.top - toyAccessoryHeadroom(badge.width)).ceil();
  final bottom = badge.top - 2 * edgeWidth;
  final left = (badge.center.dx - badge.width / 4).round();
  final right = (badge.center.dx + badge.width / 4).round();
  var count = 0;
  for (var y = top; y < bottom; y++) {
    for (var x = left; x < right; x++) {
      if (pixels.at(x, y) == ink) count++;
    }
  }
  return count;
}
