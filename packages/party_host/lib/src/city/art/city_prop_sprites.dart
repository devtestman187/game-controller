/// Pre-rendered prop images for the City Rush map (lamps, posts, trees, flowers, the plaza, clouds, the moon) and the
/// list of where each one stands.
///
/// The contract is manifest version 2 (assets/images/city/props/manifest.json): `{"version":2,"tilePx":384,
/// "canvasPx":1280,"sets":{"day":{"lamp":{"file":..,"anchorX":..,"anchorY":..,"offsetX":..,"offsetY":..}, ...},
/// "night":{...}},"placements":[{"key":..,"sprite":..,"gx":..,"gy":..,"z":..,"layer":?,"space":?,"dx":?,"dy":?,
/// "scale":?,"nightOnly":?,"glow":?}, ...]}`. Anchor plus offset is the same pixel (640, 800) for every entry.
library;

import 'dart:convert';
import 'dart:ui' as ui;

import 'city_sprite_target.dart';

/// One prop image and the pixel of it that sits on the prop's spot.
typedef CityPropSprite = ({ui.Image image, ui.Offset anchor});

/// The soft halo drawn behind a night-only prop (the moon).
final class CityPropGlow {
  /// A glow of [color] (red, green, blue, 0 to 255), [alpha] at the centre falling off by [power], [diameterPx] wide.
  const CityPropGlow({required this.color, required this.alpha, required this.power, required this.diameterPx});

  final List<int> color;
  final double alpha;
  final double power;
  final double diameterPx;
}

/// One prop standing on the map: which sprite, where, and how it is drawn.
final class CityPropPlacement {
  const CityPropPlacement({
    required this.key,
    required this.sprite,
    required this.gx,
    required this.gy,
    required this.z,
    this.layer,
    this.space,
    this.dx = 0,
    this.dy = 0,
    this.scale = 1,
    this.nightOnly = false,
    this.glow,
  });

  factory CityPropPlacement.fromJson(Map<String, Object?> json) {
    final glow = json['glow'] as Map<String, Object?>?;
    return CityPropPlacement(
      key: json['key']! as String,
      sprite: json['sprite']! as String,
      gx: (json['gx']! as num).toDouble(),
      gy: (json['gy']! as num).toDouble(),
      z: (json['z']! as num).toDouble(),
      layer: json['layer'] as String?,
      space: json['space'] as String?,
      dx: (json['dx'] as num? ?? 0).toDouble(),
      dy: (json['dy'] as num? ?? 0).toDouble(),
      scale: (json['scale'] as num? ?? 1).toDouble(),
      nightOnly: json['nightOnly'] as bool? ?? false,
      glow: glow == null
          ? null
          : CityPropGlow(
              color: [for (final channel in glow['color']! as List<Object?>) (channel! as num).toInt()],
              alpha: (glow['alpha']! as num).toDouble(),
              power: (glow['power']! as num).toDouble(),
              diameterPx: (glow['diameterPx']! as num).toDouble(),
            ),
    );
  }

  /// Unique name, like `lamp_0`.
  final String key;

  /// The sprite's name in the sets.
  final String sprite;

  /// Tile coordinates (fractions allowed) and height above the ground.
  final double gx;
  final double gy;
  final double z;

  /// `ground` or `sky`, or null for an upright prop.
  final String? layer;

  /// `screen` for a placement given in screen pixels (dx, dy), or null for the grid.
  final String? space;

  final double dx;
  final double dy;
  final double scale;

  /// Drawn at night only.
  final bool nightOnly;

  final CityPropGlow? glow;
}

/// The decoded prop images of the day set and the night set, and the placements.
final class CityPropSprites {
  CityPropSprites({
    required Map<String, CityPropSprite> day,
    required Map<String, CityPropSprite> night,
    required this.placements,
    this.tilePx = 384,
    this.canvasPx = 1280,
    // ignore: prefer_initializing_formals
  }) : _day = day,
       // ignore: prefer_initializing_formals
       _night = night,
       _borrowed = false;

  CityPropSprites._view(Map<String, CityPropSprite> set, this.placements, this.tilePx, this.canvasPx)
    : _day = set,
      _night = set,
      _borrowed = true;

  /// A view that answers with this object's [daylight] set whichever time of day is asked for, so a map whose time of
  /// day has changed keeps drawing this set until the new one has loaded. It owns no images: [dispose] does nothing, and
  /// it must not be drawn after this object is disposed.
  CityPropSprites standingIn({required bool daylight}) =>
      CityPropSprites._view(daylight ? _day : _night, placements, tilePx, canvasPx);

  final bool _borrowed;

  /// Reads [manifest] (the JSON above) and decodes each listed image with [decode], called with the entry's file name.
  /// A decode that throws frees what was decoded so far and rethrows.
  ///
  /// [daylight], [targetTilePx] and [decodeScaled] work as for the house sprites: one set only (null: both), images
  /// decoded at s = target / manifest tile width, and the anchors, [tilePx] and [canvasPx] scaled by s.
  ///
  /// Entries named in [skip] are not decoded (their placements stay in the list, and [spriteFor] has none for them): a sprite
  /// the map never draws costs no memory.
  static Future<CityPropSprites> fromManifest(
    String manifest,
    Future<ui.Image> Function(String file) decode, {
    Set<String> skip = const {},
    bool? daylight,
    int? targetTilePx,
    CitySpriteScaledDecode? decodeScaled,
  }) async {
    final json = jsonDecode(manifest) as Map<String, Object?>;
    if (json['version'] != 2) throw FormatException('Prop manifest version ${json['version']}, wanted 2');
    final sets = json['sets']! as Map<String, Object?>;
    final loaded = <String, Map<String, CityPropSprite>>{};
    final sourceTilePx = (json['tilePx']! as num).toInt();
    final tilePx = citySpriteEffectiveTilePx(sourceTilePx, targetTilePx, canScale: decodeScaled != null);
    final s = tilePx / sourceTilePx;
    try {
      for (final set in daylight == null ? const ['day', 'night'] : [if (daylight) 'day' else 'night']) {
        final entries = sets[set]! as Map<String, Object?>;
        final sprites = loaded[set] = <String, CityPropSprite>{};
        for (final entry in entries.entries) {
          if (skip.contains(entry.key)) continue;
          final fields = entry.value! as Map<String, Object?>;
          final file = fields['file']! as String;
          final image = s < 1 ? await decodeScaled!(file, s) : await decode(file);
          sprites[entry.key] = (
            image: image,
            anchor: ui.Offset((fields['anchorX']! as num) * s, (fields['anchorY']! as num) * s),
          );
        }
      }
    } on Object {
      final seen = <ui.Image>{};
      for (final sprites in loaded.values) {
        for (final sprite in sprites.values) {
          if (seen.add(sprite.image)) sprite.image.dispose();
        }
      }
      rethrow;
    }
    return CityPropSprites(
      day: loaded['day'] ?? const {},
      night: loaded['night'] ?? const {},
      placements: [
        for (final placement in json['placements']! as List<Object?>)
          CityPropPlacement.fromJson(placement! as Map<String, Object?>),
      ],
      tilePx: tilePx,
      canvasPx: ((json['canvasPx']! as num) * s).round(),
    );
  }

  /// Pixels of one tile width in the images.
  final int tilePx;

  /// The side of the square source canvas, in pixels.
  final int canvasPx;

  /// Every prop on the map, in drawing order.
  final List<CityPropPlacement> placements;

  final Map<String, CityPropSprite> _day;
  final Map<String, CityPropSprite> _night;

  /// The sprite called [name] in the day set ([daylight]) or the night set, or null when the set has none.
  CityPropSprite? spriteFor(String name, {required bool daylight}) => (daylight ? _day : _night)[name];

  /// The bytes the decoded images take (width x height x 4, both sets summed).
  int get decodedBytes =>
      [..._day.values, if (!_borrowed) ..._night.values].fold(0, (sum, s) => sum + s.image.width * s.image.height * 4);

  /// Frees the decoded images (an image shared by two entries is freed once). The sprites must not be drawn afterwards.
  /// A [standingIn] view frees nothing.
  void dispose() {
    if (_borrowed) return;
    final seen = <ui.Image>{};
    for (final sprite in [..._day.values, ..._night.values]) {
      if (seen.add(sprite.image)) sprite.image.dispose();
    }
  }
}
