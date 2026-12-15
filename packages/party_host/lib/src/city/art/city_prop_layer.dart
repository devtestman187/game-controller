/// The lamps and posts of the New look, drawn in the still layer (City Rush look, batch 2, slice C). They are images from
/// [CityPropSprites], placed by the manifest: each one's anchor pixel sits on the projected point (gx, gy) at its height z, at
/// the same px-per-sprite-px factor as the house images. The houses and the lamps are sorted back to front by gx + gy, so a
/// lamp in front of a house covers it and a house in front of a lamp covers that.
///
/// The Plaza slab, and the pond after it, are drawn over everything behind the Plaza's middle, so what stands at or in front
/// of the middle (and the posts, which stand on the slab) is drawn after them. Only the lamp and the post are drawn here: the
/// rest of the manifest's placements are for later slices.
library;

import 'dart:ui';

import 'package:toy_look/toy_look.dart';

import 'city_grid.dart';
import 'city_house_sprites.dart';
import 'city_prop_sprites.dart';
import 'city_props.dart';

/// The sprites this layer draws.
const cityStillPropNames = {'lamp', 'post'};

/// The depth (gx + gy) of the middle of the Plaza: a prop at or behind it is drawn before the Plaza slab, one in front of it
/// after the slab.
const cityPlazaDepth = 13.0;

/// One thing the still layer draws among the props: [id] names it (a placement key or `house:<corner>:<index>`), [depth] is
/// its sort key, [afterPlaza] says it is drawn after the Plaza and the pond, [paint] draws it.
typedef CityStillItem = ({String id, double depth, bool afterPlaza, void Function(Canvas canvas) paint});

/// The lamp and post placements of [sprites]: upright props (no layer) of a sprite in [cityStillPropNames].
List<CityPropPlacement> cityStillProps(CityPropSprites sprites) => [
  for (final placement in sprites.placements)
    if (placement.layer == null && cityStillPropNames.contains(placement.sprite)) placement,
];

/// How far back [placement] stands: gx + gy of its point.
double cityPropDepth(CityPropPlacement placement) => placement.gx + placement.gy;

/// Where the sprite [sprite] of [placement] is drawn on [stage]: its anchor on the projected point at the placement's height,
/// one tile width of the image one tile width on screen.
Rect cityPropRect(CityPropSprites sprites, CityStage stage, CityPropPlacement placement, CityPropSprite sprite) {
  final scale = stage.tileWidth / sprites.tilePx;
  final point = stage.project(placement.gx, placement.gy, placement.z);
  return Rect.fromLTWH(
    point.dx - sprite.anchor.dx * scale,
    point.dy - sprite.anchor.dy * scale,
    sprite.image.width * scale,
    sprite.image.height * scale,
  );
}

/// Draws [placement]. [nightMix] is 0 for the day set, 1 for the night set, and between them the day image lies whole with
/// the night image over it at that opacity, so the two cross without a gap.
void paintCityProp(
  Canvas canvas,
  CityStage stage,
  CityPropSprites sprites,
  CityPropPlacement placement, {
  required double nightMix,
}) {
  void draw(CityPropSprite? sprite, double opacity) {
    if (sprite == null || opacity <= 0) return;
    final image = sprite.image;
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      cityPropRect(sprites, stage, placement, sprite),
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(0, 0, 0, opacity.clamp(0.0, 1.0)),
    );
  }

  final mix = nightMix.clamp(0.0, 1.0);
  if (mix < 1) draw(sprites.spriteFor(placement.sprite, daylight: true), 1);
  if (mix > 0) draw(sprites.spriteFor(placement.sprite, daylight: false), mix);
}

/// Every house and every lamp and post, to be drawn back to front: the houses of [houseSprites] (or the painted houses), then
/// the props of [props], each with its sort key. Sort them with [cityStillOrder].
List<CityStillItem> cityStillItems(
  CityStage stage,
  ToyLook look,
  CityPropSprites props, {
  required bool daylight,
  required double nightMix,
  CityHouseSprites? houseSprites,
}) => [
  for (final cornerId in cityDistrictBlocks.keys)
    for (var i = 0; i < cityHousesPerDistrict; i++)
      (
        id: 'house:$cornerId:$i',
        depth: cityDistrictHouseDepth(cornerId, i),
        afterPlaza: cityDistrictHouseDepth(cornerId, i) > cityPlazaDepth,
        paint: (canvas) =>
            paintCityDistrictSlot(canvas, stage, cornerId, i, look, daylight: daylight, houseSprites: houseSprites),
      ),
  for (final placement in cityStillProps(props))
    (
      id: placement.key,
      depth: cityPropDepth(placement),
      afterPlaza: placement.z > 0 || cityPropDepth(placement) > cityPlazaDepth,
      paint: (canvas) => paintCityProp(canvas, stage, props, placement, nightMix: nightMix),
    ),
];

/// [items] back to front: by depth, and by their place in the list when the depth is the same.
List<CityStillItem> cityStillOrder(Iterable<CityStillItem> items) {
  final indexed = items.toList().asMap().entries.toList()
    ..sort((a, b) {
      final byDepth = a.value.depth.compareTo(b.value.depth);
      return byDepth != 0 ? byDepth : a.key.compareTo(b.key);
    });
  return [for (final entry in indexed) entry.value];
}
