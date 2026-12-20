/// The dusk tint of the City Rush map with the lit shapes cut out of it. The night sprites already carry their lighting, so
/// under the plain tint they would be darkened twice. This painter fills the tint in its own layer, then removes it where
/// something lit is drawn: the house sprites, and with the New look the lamp, post and fountain sprites (by their alpha, like
/// the houses) and the Plaza's slab. The other props (trees, bushes, flowers) are unlit: they stay under the tint. The things drawn under the tint (the lit shapes of the still layer) then show as they are.
///
/// A thing that is not lit but is drawn in front of a lit shape (a static tree) is taken out of the cut again, so it stays
/// under the tint. The shapes are walked in the order the still layer draws them: a later unlit shape subtracts from the
/// lit shapes before it, and a later lit shape cuts over the unlit shapes before it.
///
/// The tint is fixed to the screen but the shapes move with the camera, so the painter takes the same [CityLayout] as the
/// still layer and is made again whenever that changes.
///
/// Known gap, left on purpose until the picture check: the pond and the big trees' grounds are under this tint like the
/// ground, and where one of them lies inside a lit silhouette it loses its tint there.
library;

import 'package:flutter/widgets.dart';
import 'package:toy_look/toy_look.dart';

import 'city_grid.dart';
import 'city_house_sprites.dart';
import 'city_layout.dart';
import 'city_life_plants.dart';
import 'city_prop_layer.dart';
import 'city_prop_sprites.dart';
import 'city_props.dart';
import 'city_tiles.dart';
import 'city_v7_palette.dart' show cityV7DuskSlabWhite;

/// One shape of the cut: [lit] shapes are taken out of the tint, the others are put back into it. [depth] and [afterPlaza]
/// place it in the still layer's draw order, and [paint] draws its silhouette (any opaque colour; only alpha counts).
///
/// The painter calls [paint] for every shape and opens no layer per shape. So an unlit shape's [paint] takes its own
/// silhouette out of the cut: it draws with [BlendMode.dstOut] (a layer of its own, if it draws more than one thing). A
/// lit shape draws normally, which adds it to the cut.
typedef CityCutShape = ({double depth, bool afterPlaza, bool lit, void Function(Canvas canvas) paint});

/// Every shape of the night cut on [layout], in the order the still layer draws them: the houses and (with [newLook] and
/// [props]) the lamps and posts that lie behind the Plaza, then the static trees, then the Plaza slab (with [newLook]), then
/// what lies in front of the Plaza. [extraShapes] stand with the trees. A null [sprites] cuts no houses.
List<CityCutShape> cityDuskCutShapes({
  required CityLayout layout,
  required CityHouseSprites? sprites,
  required CityPropSprites? props,
  required bool newLook,
  required ToyLook? look,
  List<CityCutShape> extraShapes = const [],
}) {
  final stage = layout.stage;
  final cut = Paint()..filterQuality = FilterQuality.medium;
  // An unlit prop takes its silhouette out of the cut directly (one paint for them all, see [CityCutShape]).
  final unlitCut = Paint()
    ..filterQuality = FilterQuality.medium
    ..blendMode = BlendMode.dstOut;
  final shapes = <CityCutShape>[];
  if (sprites != null) {
    for (final cornerId in cityDistrictBlocks.keys) {
      for (var i = 0; i < cityHousesPerDistrict; i++) {
        final house = cityDistrictHouseSprite(stage, cornerId, i, sprites, daylight: false);
        if (house == null) continue;
        final depth = cityDistrictHouseDepth(cornerId, i);
        shapes.add((
          depth: depth,
          afterPlaza: depth > cityPlazaDepth,
          lit: true,
          paint: (canvas) {
            final image = house.sprite.image;
            canvas.drawImageRect(
              image,
              Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
              house.dst,
              cut,
            );
          },
        ));
      }
    }
  }
  final litProps = newLook ? props : null;
  if (litProps != null) {
    for (final placement in cityStillProps(litProps)) {
      final sprite = litProps.spriteFor(placement.sprite, daylight: false);
      if (sprite == null) continue;
      // Lamps, posts and the fountain are lit; trees, bushes and flowers are under the tint, and where one stands in
      // front of a lit shape it takes its own silhouette back out of the cut (the walk below).
      final lit = cityLitPropNames.contains(placement.sprite);
      shapes.add((
        depth: cityPropDepth(placement),
        afterPlaza: placement.z > 0 || cityPropDepth(placement) > cityPlazaDepth,
        lit: lit,
        paint: (canvas) {
          final image = sprite.image;
          canvas.drawImageRect(
            image,
            Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
            cityPropRect(litProps, stage, placement, sprite),
            lit ? cut : unlitCut,
          );
        },
      ));
    }
  }
  // Back to front like the still layer: by depth, and by place in the list when the depth is the same.
  final indexed = shapes.asMap().entries.toList()
    ..sort((a, b) {
      final byDepth = a.value.depth.compareTo(b.value.depth);
      return byDepth != 0 ? byDepth : a.key.compareTo(b.key);
    });
  final ordered = [for (final entry in indexed) entry.value];
  final before = ordered.where((s) => !s.afterPlaza);
  final after = ordered.where((s) => s.afterPlaza);
  return [
    ...before,
    // Batch 3A: with the props loaded, the static trees are off in the still layer, so they are not cut out either.
    if (look != null && litProps == null)
      for (final cell in cityStaticTreeCells())
        (
          depth: (cell.gx + cell.gy).toDouble(),
          afterPlaza: false,
          lit: false,
          // A tree is several draws that overlap, so it keeps one layer of its own, cut out in one step.
          paint: (Canvas canvas) {
            canvas.saveLayer(null, Paint()..blendMode = BlendMode.dstOut);
            paintCityTree(canvas, stage, cell, look);
            canvas.restore();
          },
        ),
    ...extraShapes,
    if (newLook)
      (
        depth: cityPlazaDepth,
        afterPlaza: false,
        lit: true,
        paint: (Canvas canvas) => canvas.drawPath(cityPlazaSlabPath(stage), Paint()..color = cityV7DuskSlabWhite),
      ),
    ...after,
  ];
}

/// Paints [tint] over the whole area with every lit shape cut out of it.
final class CityDuskCutoutPainter extends CustomPainter {
  /// A tint of [tint] on [layout], cut at the night sprites of [sprites] and, with [newLook], of [props] and the Plaza.
  /// [look] draws the static trees, which stay tinted; [extraShapes] are more shapes of the cut, in the trees' place.
  const CityDuskCutoutPainter({
    required this.layout,
    required this.sprites,
    required this.tint,
    this.props,
    this.newLook = false,
    this.look,
    this.extraShapes = const [],
  });

  /// The layout the still layer is drawn with: its stage (camera included) places the shapes.
  final CityLayout layout;

  /// The house images; only the night set is used. Null cuts no houses.
  final CityHouseSprites? sprites;

  /// The lamp and post images; only the night set is used, and only with [newLook].
  final CityPropSprites? props;

  /// Whether the New look is on: the Plaza slab and the props are cut out too.
  final bool newLook;

  /// The look the static trees are drawn with; null leaves them out of the cut.
  final ToyLook? look;

  /// More shapes of the cut, drawn where the static trees are.
  final List<CityCutShape> extraShapes;

  /// The tint colour, with its own opacity.
  final Color tint;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    canvas.saveLayer(area, Paint());
    canvas.drawRect(area, Paint()..color = tint);
    // The cut is built in its own layer, then taken out of the tint in one step: a lit shape adds to it, an unlit one
    // drawn later takes its silhouette out of it again (each shape does its own blend, see [CityCutShape]).
    canvas.saveLayer(area, Paint()..blendMode = BlendMode.dstOut);
    for (final shape in cityDuskCutShapes(
      layout: layout,
      sprites: sprites,
      props: props,
      newLook: newLook,
      look: look,
      extraShapes: extraShapes,
    )) {
      shape.paint(canvas);
    }
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(CityDuskCutoutPainter oldDelegate) =>
      oldDelegate.layout != layout ||
      !identical(oldDelegate.sprites, sprites) ||
      !identical(oldDelegate.props, props) ||
      oldDelegate.newLook != newLook ||
      oldDelegate.look != look ||
      oldDelegate.tint != tint ||
      oldDelegate.extraShapes != extraShapes;
}
