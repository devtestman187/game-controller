/// Pre-rendered house images for the City Rush map. A house can be drawn from an image instead of the painter: a day
/// set by day and a night set at night. With no [CityHouseSprites] given, the map is unchanged.
///
/// The contract is manifest version 2 (assets/images/city/houses/manifest.json): `{"version":2,"tilePx":384,
/// "canvasPx":640,"sets":{"day":{"cog_0":{"file":..,"anchorX":..,"anchorY":..,"offsetX":..,"offsetY":..}, ...},
/// "night":{...}}}`. Each image is cropped to its alpha box; the anchor is the pixel of the cropped image that sits on
/// the projected centre of the house's tile at height 0, and anchor plus offset is the same (320, 468) for every entry
/// (where the anchor sat on the uncropped canvas). Images are [tilePx] px per tile width.
library;

import 'dart:convert';
import 'dart:ui' as ui;

import 'package:toy_look/toy_look.dart';

import 'city_grid.dart';
import 'city_props.dart';
import 'city_sprite_target.dart';

/// The pixels one tile width takes in the placeholder sprites.
const citySpriteTilePx = 512;

/// Where the anchor sits on the source canvas of every real sprite: anchor plus offset.
const citySpriteCanvasAnchor = ui.Offset(320, 468);

/// The placeholder sprite canvas side and where its anchor sits: the house's tile centre, low enough that the
/// tallest house fits above it.
const _placeholderSidePx = 512;
const _placeholderAnchor = ui.Offset(256, 330);

/// One house image and the pixel of it that sits on the tile centre.
typedef CityHouseSprite = ({ui.Image image, ui.Offset anchor});

/// The decoded house images of the day set and the night set, by district and height index.
final class CityHouseSprites {
  /// Holds the [day] and [night] sets by key (`<district>_<index>`, like `cog_0`), rendered at [tilePx] px per tile
  /// width.
  CityHouseSprites({
    required Map<String, CityHouseSprite> day,
    required Map<String, CityHouseSprite> night,
    this.tilePx = citySpriteTilePx,
    // ignore: prefer_initializing_formals
  }) : _day = day,
       // ignore: prefer_initializing_formals
       _night = night,
       _borrowed = false;

  CityHouseSprites._view(Map<String, CityHouseSprite> set, this.tilePx) : _day = set, _night = set, _borrowed = true;

  /// A view that answers with this object's [daylight] set whichever time of day is asked for, so a map whose time of
  /// day has changed keeps drawing this set until the new one has loaded. It owns no images: [dispose] does nothing, and
  /// it must not be drawn after this object is disposed.
  CityHouseSprites standingIn({required bool daylight}) => CityHouseSprites._view(daylight ? _day : _night, tilePx);

  final bool _borrowed;

  /// Reads [manifest] (the JSON above) and decodes each listed image with [decode], called with the entry's file name.
  ///
  /// With [daylight] given only that set is read (the other stays empty: [spriteFor] has none, so the painter draws);
  /// with it null both sets load, as before. With a [targetTilePx] below the manifest's tile width, and a [decodeScaled]
  /// to do it, each image is decoded at s = target / manifest tile width of its size, and the anchors and [tilePx] are
  /// scaled by s, so the draw code (one tile width of the image = one tile width on screen) is unchanged. Without a
  /// [decodeScaled] the images stay at full size.
  ///
  /// Throws a [FormatException] for an entry that is not whole numbers, or whose anchor plus offset is not
  /// [citySpriteCanvasAnchor]: a load that fails leaves the map on the painter.
  static Future<CityHouseSprites> fromManifest(
    String manifest,
    Future<ui.Image> Function(String file) decode, {
    bool? daylight,
    int? targetTilePx,
    CitySpriteScaledDecode? decodeScaled,
  }) async {
    final json = jsonDecode(manifest) as Map<String, Object?>;
    if (json['version'] != 2) throw FormatException('House manifest version ${json['version']}, wanted 2');
    final sets = json['sets']! as Map<String, Object?>;
    final loaded = <String, Map<String, CityHouseSprite>>{};
    final sourceTilePx = (json['tilePx']! as num).toInt();
    final tilePx = citySpriteEffectiveTilePx(sourceTilePx, targetTilePx, canScale: decodeScaled != null);
    final s = tilePx / sourceTilePx;
    try {
      for (final set in daylight == null ? const ['day', 'night'] : [if (daylight) 'day' else 'night']) {
        final entries = sets[set]! as Map<String, Object?>;
        final sprites = loaded[set] = <String, CityHouseSprite>{};
        for (final entry in entries.entries) {
          final fields = entry.value! as Map<String, Object?>;
          final anchorX = _whole(fields, 'anchorX', set, entry.key);
          final anchorY = _whole(fields, 'anchorY', set, entry.key);
          final offsetX = _whole(fields, 'offsetX', set, entry.key);
          final offsetY = _whole(fields, 'offsetY', set, entry.key);
          if (ui.Offset((anchorX + offsetX).toDouble(), (anchorY + offsetY).toDouble()) != citySpriteCanvasAnchor) {
            throw FormatException('House sprite $set/${entry.key}: anchor + offset is not $citySpriteCanvasAnchor');
          }
          final file = fields['file']! as String;
          final image = s < 1 ? await decodeScaled!(file, s) : await decode(file);
          sprites[entry.key] = (image: image, anchor: ui.Offset(anchorX * s, anchorY * s));
        }
      }
    } on Object {
      // Half a load is not kept: free what was decoded (an image shared by two entries is freed once).
      final seen = <ui.Image>{};
      for (final sprites in loaded.values) {
        for (final sprite in sprites.values) {
          if (seen.add(sprite.image)) sprite.image.dispose();
        }
      }
      rethrow;
    }
    return CityHouseSprites(day: loaded['day'] ?? const {}, night: loaded['night'] ?? const {}, tilePx: tilePx);
  }

  static int _whole(Map<String, Object?> fields, String name, String set, String key) {
    final value = fields[name];
    if (value is! int) throw FormatException('House sprite $set/$key: $name is $value, not a whole number');
    return value;
  }

  /// Sprites made from today's painter, so the anchor and scale math can be checked without Blender: the day set from
  /// the day houses, the night set from the night houses.
  static Future<CityHouseSprites> placeholders(ToyLook look) async {
    final stage = CityStage.fit(const ui.Size(cityStageWidth, cityStageHeight));
    final scale = citySpriteTilePx / (cityTileUnits * stage.unit);
    const cell = (gx: 0, gy: 0);
    final centre = stage.centreOf(cell);
    Future<Map<String, CityHouseSprite>> record({required bool daylight}) async {
      final sprites = <String, CityHouseSprite>{};
      for (final corner in cityDistrictBlocks.keys) {
        for (var i = 0; i < cityHousesPerDistrict; i++) {
          final recorder = ui.PictureRecorder();
          final canvas = ui.Canvas(recorder)
            ..scale(scale)
            ..translate(_placeholderAnchor.dx / scale - centre.dx, _placeholderAnchor.dy / scale - centre.dy);
          paintCityDistrictHouse(canvas, stage, corner, i, cell, look, daylight: daylight);
          final picture = recorder.endRecording();
          final image = await picture.toImage(_placeholderSidePx, _placeholderSidePx);
          picture.dispose();
          sprites[_key(corner, i)] = (image: image, anchor: _placeholderAnchor);
        }
      }
      return sprites;
    }

    return CityHouseSprites(day: await record(daylight: true), night: await record(daylight: false));
  }

  /// Pixels of one tile width in the images.
  final int tilePx;

  final Map<String, CityHouseSprite> _day;
  final Map<String, CityHouseSprite> _night;

  static String _key(String cornerId, int index) => '${cornerId.split('-').first}_$index';

  /// The sprite for the house [index] of district [cornerId] in the day set ([daylight]) or the night set, or null when
  /// there is none (the painter then draws it).
  CityHouseSprite? spriteFor(String cornerId, int index, {required bool daylight}) =>
      (daylight ? _day : _night)[_key(cornerId, index)];

  /// The bytes the decoded images take (width x height x 4, both sets summed).
  int get decodedBytes =>
      [..._day.values, if (!_borrowed) ..._night.values].fold(0, (sum, s) => sum + s.image.width * s.image.height * 4);

  /// Frees the decoded images. The sprites must not be drawn afterwards. A [standingIn] view frees nothing.
  void dispose() {
    if (_borrowed) return;
    final seen = <ui.Image>{};
    for (final sprite in [..._day.values, ..._night.values]) {
      if (seen.add(sprite.image)) sprite.image.dispose();
    }
  }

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
