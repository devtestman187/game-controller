/// Wind-Up Rally items from sprites (new look): the bolt, shield, cone and rabbit draw a shadow at their ground point and
/// the item above it, lifted by today's bob or hop. The pad, puddle and warning stripe stay code.
///
/// Each kind is scaled so its drawn height is today's code item's height: the sprite's image height maps to
/// [rallyItemCodeHeights] tile widths, one scale for both axes.
library;

import 'dart:ui' show Canvas, FilterQuality, Offset, Paint, Rect;

import '../sim/rally_track.dart';
import 'rally_art.dart';

/// The sprite key of the rabbit.
const rallyRabbitSpriteKey = 'rabbit';

/// The sprite key of [kind], or null for the flat items (pad and puddle) that stay code.
String? rallyItemSpriteKey(RallyItemKind kind) => switch (kind) {
  RallyItemKind.bolt => 'bolt',
  RallyItemKind.shield => 'shield',
  RallyItemKind.cone => 'cone',
  RallyItemKind.pad || RallyItemKind.puddle => null,
};

/// How tall today's code item is, in tile widths, by sprite key (the bounds of its main fill path: the bolt 0.6, the
/// shield 0.35, the cone 0.34, the rabbit's body and ears 0.48).
const rallyItemCodeHeights = {'bolt': 0.6, 'shield': 0.35, 'cone': 0.34, rallyRabbitSpriteKey: 0.48};

/// Draws the shadow at [ground] and the item [key] at [ground] raised by [lift] screen px (the shadow does not move), both
/// scaled so the item is [rallyItemCodeHeights] tile widths (of [tileWidth] px, times [scale]) tall. With [mirror] both
/// are flipped about the ground point's x. Returns false and draws nothing when [items] lacks the item or its shadow.
bool paintRallyItemSprite(
  Canvas canvas,
  RallySpriteSet items,
  String key, {
  required Offset ground,
  required double lift,
  required double tileWidth,
  required double scale,
  required bool daylight,
  bool mirror = false,
}) {
  final item = items.spriteFor(key, daylight: daylight);
  final shadow = items.spriteFor('shadow_$key', daylight: daylight);
  final codeHeight = rallyItemCodeHeights[key];
  if (item == null || shadow == null || codeHeight == null) return false;
  final k = codeHeight * tileWidth * scale / item.image.height;
  void draw(RallySprite s, Offset at) {
    final w = s.image.width.toDouble(), h = s.image.height.toDouble();
    canvas.drawImageRect(
      s.image,
      Rect.fromLTWH(0, 0, w, h),
      Rect.fromLTWH(at.dx - s.anchor.dx * k, at.dy - s.anchor.dy * k, w * k, h * k),
      Paint()..filterQuality = FilterQuality.low,
    );
  }

  if (mirror) {
    canvas
      ..save()
      ..translate(ground.dx, 0)
      ..scale(-1, 1)
      ..translate(-ground.dx, 0);
  }
  draw(shadow, ground);
  draw(item, ground - Offset(0, lift));
  if (mirror) canvas.restore();
  return true;
}
