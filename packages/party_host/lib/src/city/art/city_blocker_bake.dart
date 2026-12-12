/// The baked day sun blockers (map redesign 4x1): by day every settled blocker lamp (lit, on a seated road, past its
/// flare) is drawn from one small image instead of a shadow, a pole and the blocker parts every frame.
///
/// The image covers only the box that holds those shadows and blockers, drawn at its offset. [CityBuiltLayer] does the
/// baking (generation check, drop a stale bake); the map view owns the image and its key.
library;

import 'dart:ui' as ui;

/// A finished blocker bake: the [image] (device px), where its top-left sits on the screen in logical px, the pixel
/// ratio it was baked at, the [key] it answers and the lamps ([covered], by city lamp key) it holds.
final class CityBakedBlockers {
  /// Creates a bake. The map view disposes [image] when it replaces the bake.
  CityBakedBlockers({
    required this.image,
    required this.offset,
    required this.pixelRatio,
    required this.key,
    required this.covered,
  });

  /// The baked pixels.
  final ui.Image image;

  /// The screen position of the image's top-left corner, in logical px.
  final ui.Offset offset;

  /// Device pixels per logical px.
  final double pixelRatio;

  /// The bake key this image answers.
  final String key;

  /// The lamps drawn into the image, by city lamp key.
  final Set<String> covered;
}

/// The key of a bake: the settled blocker lamps (each with its road's theme slot and blocker, in the lamps' fixed
/// order), the stage placement (the [camera] hash, or none, and the logical [size]), the pixel ratio.
String cityBlockerBakeKey({
  required List<String> lamps,
  required int? cameraHash,
  required ui.Size size,
  required double devicePixelRatio,
}) => '${lamps.join(',')}|camera:$cameraHash|${size.width}x${size.height}|$devicePixelRatio|day';

/// Draws [baked] on [canvas] at its offset, one image pixel to one device pixel.
void paintCityBakedBlockers(ui.Canvas canvas, CityBakedBlockers baked) {
  canvas
    ..save()
    ..translate(baked.offset.dx, baked.offset.dy)
    ..scale(1 / baked.pixelRatio)
    ..drawImage(baked.image, ui.Offset.zero, ui.Paint())
    ..restore();
}
