/// Pre-rendered Toy Pawn layers for the City Rush map (shadow, body, face, accessory, and the night lantern), cropped
/// and placed on one shared canvas.
///
/// The contract is manifest version 1 (assets/images/city/pawns/manifest.json): `{"version":1,"tilePx":256,
/// "canvasPx":384,"anchor":[192,300],"colors":[..],"accessories":[..],"faces":[..],"sets":{"day":{"shadow":{"file":..,
/// "x":..,"y":..,"w":..,"h":..}, ...},"night":{...}}}`. Every layer is a crop of the same square canvas: (x, y, w, h)
/// is where the cropped image sits on it, and [CityPawnSprites.anchor] is the pixel of the canvas that stands on the
/// pawn's spot. Layer names: `shadow`, `body_<color>`, `face_<face>`, `acc_<accessory>` (`acc_ears_<color>` for the
/// ears), and `lantern` (night only).
library;

import 'dart:convert';
import 'dart:ui' as ui;

/// One pawn layer: its image and the rectangle it covers on the shared canvas, in image pixels.
typedef CityPawnSprite = ({ui.Image image, ui.Rect rect});

/// The decoded pawn layers of the day set and the night set.
final class CityPawnSprites {
  CityPawnSprites({
    required Map<String, CityPawnSprite> day,
    required Map<String, CityPawnSprite> night,
    required this.colors,
    required this.accessories,
    required this.faces,
    this.tilePx = 256,
    this.canvasPx = 384,
    this.anchor = const ui.Offset(192, 300),
    // ignore: prefer_initializing_formals
  }) : _day = day,
       // ignore: prefer_initializing_formals
       _night = night;

  /// Reads [manifest] (the JSON above) and decodes each listed image with [decode], called with the entry's file name.
  /// Anything wrong with the manifest, or a decode that throws, frees what was decoded so far and throws.
  static Future<CityPawnSprites> fromManifest(String manifest, Future<ui.Image> Function(String file) decode) async {
    final loaded = <String, Map<String, CityPawnSprite>>{};
    try {
      final json = jsonDecode(manifest) as Map<String, Object?>;
      if (json['version'] != 1) throw FormatException('Pawn manifest version ${json['version']}, wanted 1');
      final sets = json['sets']! as Map<String, Object?>;
      final anchor = json['anchor']! as List<Object?>;
      final result = (
        tilePx: (json['tilePx']! as num).toInt(),
        canvasPx: (json['canvasPx']! as num).toInt(),
        anchor: ui.Offset((anchor[0]! as num).toDouble(), (anchor[1]! as num).toDouble()),
        colors: _names(json['colors']),
        accessories: _names(json['accessories']),
        faces: _names(json['faces']),
      );
      for (final set in const ['day', 'night']) {
        final entries = sets[set]! as Map<String, Object?>;
        final sprites = loaded[set] = <String, CityPawnSprite>{};
        for (final entry in entries.entries) {
          final fields = entry.value! as Map<String, Object?>;
          final image = await decode(fields['file']! as String);
          sprites[entry.key] = (
            image: image,
            rect: ui.Rect.fromLTWH(
              (fields['x']! as num).toDouble(),
              (fields['y']! as num).toDouble(),
              (fields['w']! as num).toDouble(),
              (fields['h']! as num).toDouble(),
            ),
          );
        }
      }
      return CityPawnSprites(
        day: loaded['day']!,
        night: loaded['night']!,
        colors: result.colors,
        accessories: result.accessories,
        faces: result.faces,
        tilePx: result.tilePx,
        canvasPx: result.canvasPx,
        anchor: result.anchor,
      );
    } on Object {
      final seen = <ui.Image>{};
      for (final sprites in loaded.values) {
        for (final sprite in sprites.values) {
          if (seen.add(sprite.image)) sprite.image.dispose();
        }
      }
      rethrow;
    }
  }

  static List<String> _names(Object? list) => [for (final name in list! as List<Object?>) name! as String];

  /// Pixels of one tile width in the images.
  final int tilePx;

  /// The side of the square canvas every layer is placed on, in pixels.
  final int canvasPx;

  /// The pixel of the canvas that stands on the pawn's spot.
  final ui.Offset anchor;

  /// Body colors in protocol slot order.
  final List<String> colors;

  /// Accessories in protocol order.
  final List<String> accessories;

  /// Face names (`smile`, `blink`, `happy`, `oops`).
  final List<String> faces;

  final Map<String, CityPawnSprite> _day;
  final Map<String, CityPawnSprite> _night;

  /// The layer called [name] in the day set ([daylight]) or the night set, or null when the set has none.
  CityPawnSprite? spriteFor(String name, {required bool daylight}) => (daylight ? _day : _night)[name];

  /// The bytes the decoded images take (width x height x 4, both sets summed).
  int get decodedBytes =>
      [..._day.values, ..._night.values].fold(0, (sum, s) => sum + s.image.width * s.image.height * 4);

  /// Frees the decoded images (an image shared by two entries is freed once). The sprites must not be drawn afterwards.
  void dispose() {
    final seen = <ui.Image>{};
    for (final sprite in [..._day.values, ..._night.values]) {
      if (seen.add(sprite.image)) sprite.image.dispose();
    }
  }
}
