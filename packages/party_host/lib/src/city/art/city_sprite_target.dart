/// How big the sprites are decoded: one size per device, in whole-tile-width buckets.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'city_character.dart' show cityPawnHeadRadiusPx;
import 'city_grid.dart' show cityStageHeight, cityStageWidth, cityTileUnits;
import 'city_map_view.dart' show cityMinTokenDiameterDp;
import 'city_overlay_painter.dart' show cityTokenHeadUnits;
import 'map_drift.dart' show mapCoverZoom;

/// Decodes the image of [file] at [scale] (0 to 1) of its own size: the width is round(source width x [scale]).
typedef CitySpriteScaledDecode = Future<ui.Image> Function(String file, double scale);

/// The decode sizes (pixels per tile width) a device can get, smallest first.
const citySpriteBuckets = [128, 192, 256, 384, 512];

/// The tile width, in logical px, of the map screen's camera on its wide zoom (map_shop_camera.dart `_zoomTilePx`; the
/// compact size is 60). The wide value is used for every screen: the larger need, so no view is ever upscaled.
const cityMapScreenTilePx = 80.0;

/// The smallest bucket that holds [neededPx] pixels per tile width, never more than [manifestTilePx] (the source has
/// no more pixels than that).
int citySpriteBucket(double neededPx, int manifestTilePx) {
  var bucket = citySpriteBuckets.last;
  for (final candidate in citySpriteBuckets) {
    if (candidate >= neededPx) {
      bucket = candidate;
      break;
    }
  }
  return math.min(bucket, manifestTilePx);
}

/// The pixels per tile width to decode the sprites at on a device with a [screen] (logical px) and [devicePixelRatio].
///
/// The tile width is measured in physical pixels at the largest zoom any of the device's map views uses, so none of
/// them draws a sprite larger than its pixels: the title and lobby map is the cover fit of the 1920 x 1080 stage onto the
/// screen (the larger of the two ratios, as the title scene and the night lobby draw it), zoomed [mapCoverZoom]; the map
/// screen's camera is an absolute [cityMapScreenTilePx] logical px per tile. The larger of the two decides, rounded up to
/// a bucket (capped at [manifestTilePx]).
int citySpriteTargetPx({required ui.Size screen, required double devicePixelRatio, required int manifestTilePx}) {
  final unit = math.max(screen.width / cityStageWidth, screen.height / cityStageHeight);
  final cover = cityTileUnits * unit * devicePixelRatio * mapCoverZoom;
  final mapScreen = cityMapScreenTilePx * devicePixelRatio;
  return citySpriteBucket(math.max(cover, mapScreen), manifestTilePx);
}

/// The pixels per tile width to decode the pawn sprites at: sized by the token's own head, not by the tile. A pawn is
/// drawn with its head [cityPawnHeadRadiusPx] source px in radius at a head diameter of [cityTokenHeadUnits] x 2 stage
/// units (never under [cityMinTokenDiameterDp] logical px), so the source holds [manifestTilePx] / (2 x
/// [cityPawnHeadRadiusPx]) tile-width px per head-diameter px. The larger of the title zoom (at the cover fit, like
/// [citySpriteTargetPx]) and the map screen decides.
int citySpritePawnTargetPx({required ui.Size screen, required double devicePixelRatio, required int manifestTilePx}) {
  final unit = math.max(screen.width / cityStageWidth, screen.height / cityStageHeight);
  double headDiameter(double logicalPxPerUnit) =>
      math.max(2 * cityTokenHeadUnits * logicalPxPerUnit, cityMinTokenDiameterDp);
  final head = math.max(headDiameter(unit * mapCoverZoom), headDiameter(cityMapScreenTilePx / cityTileUnits));
  return citySpriteBucket(head * devicePixelRatio * manifestTilePx / (2 * cityPawnHeadRadiusPx), manifestTilePx);
}

/// The tile width the images really get: [targetTilePx] when it is smaller than the manifest's [tilePx] and a scaled
/// decode is available, otherwise [tilePx]. The scale of every pixel measure (anchors, rects, canvas) is this over
/// [tilePx].
int citySpriteEffectiveTilePx(int tilePx, int? targetTilePx, {required bool canScale}) =>
    targetTilePx == null || !canScale ? tilePx : math.min(tilePx, targetTilePx);
