/// Pre-rendered house images for the City Rush map (Blender spike). By day a house can be drawn from an image instead
/// of the painter; with no [CityHouseSprites] given, the map is unchanged.
///
/// The contract: one image per (district, height index), rendered at [citySpriteTilePx] px per tile width, and a
/// manifest `{"tilePx":512,"sprites":{"cog_0":{"anchorX":..,"anchorY":..}, ...}}`. The anchor is the pixel of the
/// image that sits on the projected centre of the house's tile, at height 0.
library;

import 'dart:convert';
import 'dart:ui' as ui;

import 'package:toy_look/toy_look.dart';

import 'city_grid.dart';
import 'city_props.dart';

/// The pixels one tile width takes in a sprite image.
const citySpriteTilePx = 512;

/// The placeholder sprite canvas side and where its anchor sits: the house's tile centre, low enough that the
/// tallest house fits above it.
const _placeholderSidePx = 512;
const _placeholderAnchor = ui.Offset(256, 330);

/// One house image and the pixel of it that sits on the tile centre.
typedef CityHouseSprite = ({ui.Image image, ui.Offset anchor});

/// The decoded house images, by district and height index.
final class CityHouseSprites {
  /// Holds [sprites] by key (`<district>_<index>`, like `cog_0`), rendered at [tilePx] px per tile width.
  CityHouseSprites(this._sprites, {this.tilePx = citySpriteTilePx});

  /// Reads [manifest] (the JSON above) and decodes each listed image with [decode], called with the sprite key.
  static Future<CityHouseSprites> fromManifest(String manifest, Future<ui.Image> Function(String key) decode) async {
    final json = jsonDecode(manifest) as Map<String, Object?>;
    final entries = json['sprites']! as Map<String, Object?>;
    final sprites = <String, CityHouseSprite>{};
    for (final entry in entries.entries) {
      final anchor = entry.value! as Map<String, Object?>;
      sprites[entry.key] = (
        image: await decode(entry.key),
        anchor: ui.Offset((anchor['anchorX']! as num).toDouble(), (anchor['anchorY']! as num).toDouble()),
      );
    }
    return CityHouseSprites(sprites, tilePx: (json['tilePx']! as num).toInt());
  }

  /// Sprites made from today's painter, by day, so the anchor and scale math can be checked without Blender.
  static Future<CityHouseSprites> placeholders(ToyLook look) async {
    final stage = CityStage.fit(const ui.Size(cityStageWidth, cityStageHeight));
    final scale = citySpriteTilePx / (cityTileUnits * stage.unit);
    const cell = (gx: 0, gy: 0);
    final centre = stage.centreOf(cell);
    final sprites = <String, CityHouseSprite>{};
    for (final corner in cityDistrictBlocks.keys) {
      for (var i = 0; i < cityHousesPerDistrict; i++) {
        final recorder = ui.PictureRecorder();
        final canvas = ui.Canvas(recorder)
          ..scale(scale)
          ..translate(_placeholderAnchor.dx / scale - centre.dx, _placeholderAnchor.dy / scale - centre.dy);
        paintCityDistrictHouse(canvas, stage, corner, i, cell, look, daylight: true);
        final picture = recorder.endRecording();
        final image = await picture.toImage(_placeholderSidePx, _placeholderSidePx);
        picture.dispose();
        sprites[_key(corner, i)] = (image: image, anchor: _placeholderAnchor);
      }
    }
    return CityHouseSprites(sprites);
  }

  /// Pixels of one tile width in the images.
  final int tilePx;

  final Map<String, CityHouseSprite> _sprites;

  static String _key(String cornerId, int index) => '${cornerId.split('-').first}_$index';

  /// The sprite for the house [index] of district [cornerId], or null when there is none (the painter then draws it).
  CityHouseSprite? spriteFor(String cornerId, int index) => _sprites[_key(cornerId, index)];

  /// The bytes the decoded images take (width x height x 4, summed).
  int get decodedBytes => _sprites.values.fold(0, (sum, s) => sum + s.image.width * s.image.height * 4);

  /// Where [sprite] is drawn on [stage] for the house on [cell]: its anchor on the projected centre of the tile,
  /// scaled so one tile width of the image is one tile width on screen.
  ui.Rect destinationFor(CityHouseSprite sprite, CityStage stage, CityCell cell) {
    final scale = cityTileUnits * stage.unit / tilePx;
    final centre = stage.centreOf(cell);
    return ui.Rect.fromLTWH(
      centre.dx - sprite.anchor.dx * scale,
      centre.dy - sprite.anchor.dy * scale,
      sprite.image.width * scale,
      sprite.image.height * scale,
    );
  }
}
