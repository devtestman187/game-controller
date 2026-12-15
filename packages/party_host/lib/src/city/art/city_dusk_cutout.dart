/// The dusk tint of the City Rush map with the house sprites cut out of it. The night sprites already carry their
/// lighting, so under the plain tint they would be darkened twice. This painter fills the tint in its own layer, then
/// draws the same house images at the same screen rects with [BlendMode.dstOut]: the tint is gone where a house is, and
/// the houses (drawn by the still layer underneath) show as they are.
///
/// The tint is fixed to the screen but the houses move with the camera, so the painter takes the same [CityLayout] as
/// the still layer and is made again whenever that changes.
///
/// Known gap, left on purpose until the picture check: what the still layer draws after the districts (the static
/// trees, the plaza, the pond and the big trees' grounds) is under this tint like the ground. Where one of them lies
/// inside a house's silhouette it loses its tint there, because the cut takes the tint off the whole silhouette.
library;

import 'package:flutter/widgets.dart';

import 'city_grid.dart';
import 'city_house_sprites.dart';
import 'city_layout.dart';
import 'city_props.dart';

/// Paints [tint] over the whole area with every house of [sprites]' night set cut out of it.
final class CityDuskCutoutPainter extends CustomPainter {
  /// A tint of [tint] on [layout], cut at the night sprites of [sprites].
  const CityDuskCutoutPainter({required this.layout, required this.sprites, required this.tint});

  /// The layout the still layer is drawn with: its stage (camera included) places the houses.
  final CityLayout layout;

  /// The house images; only the night set is used.
  final CityHouseSprites sprites;

  /// The tint colour, with its own opacity.
  final Color tint;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    canvas.saveLayer(area, Paint());
    canvas.drawRect(area, Paint()..color = tint);
    final cut = Paint()
      ..blendMode = BlendMode.dstOut
      ..filterQuality = FilterQuality.medium;
    for (final cornerId in cityDistrictBlocks.keys) {
      for (var i = 0; i < cityHousesPerDistrict; i++) {
        final house = cityDistrictHouseSprite(layout.stage, cornerId, i, sprites, daylight: false);
        if (house == null) continue;
        final image = house.sprite.image;
        canvas.drawImageRect(
          image,
          Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
          house.dst,
          cut,
        );
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(CityDuskCutoutPainter oldDelegate) =>
      oldDelegate.layout != layout || !identical(oldDelegate.sprites, sprites) || oldDelegate.tint != tint;
}
