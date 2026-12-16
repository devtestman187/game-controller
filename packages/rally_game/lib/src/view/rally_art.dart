/// Pre-rendered art for the Wind-Up Rally board under the new look: scenery sprites (the City props, by City prop
/// key) and, when the art exists, car sprites and item sprites. With no [RallyArt] the board is today's board.
///
/// Each group is read from a manifest of version 2, like the City manifests: `{"version":2,"tilePx":384,"sets":{
/// "day":{"lamp":{"file":..,"anchorX":..,"anchorY":..,"offsetX":..,"offsetY":..}, ...},"night":{...}}}`. Every
/// number is a whole number; the anchor is the pixel of the (cropped) image that sits on the object's ground point,
/// and anchor plus offset is the same pixel for every entry of the group (where the anchor sat on the uncropped canvas).
library;

import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// One sprite and the pixel of it that sits on the object's ground point.
typedef RallySprite = ({ui.Image image, ui.Offset anchor});

/// The decoded sprites of one group (the scenery, the cars or the items): a day set and a night set by key, drawn at
/// [tilePx] pixels per tile width.
final class RallySpriteSet {
  RallySpriteSet({required Map<String, RallySprite> day, required Map<String, RallySprite> night, required this.tilePx})
    // ignore: prefer_initializing_formals
    : _day = day,
      // ignore: prefer_initializing_formals
      _night = night;

  /// Reads [manifest] and decodes each entry's image with [decode], called with the entry's file name. Throws a
  /// [FormatException] for a version other than 2, a number that is not whole, a missing field, or an entry whose anchor
  /// plus offset differs from the first entry's. A load that fails frees every image decoded so far and rethrows.
  ///
  /// With [only], other keys are not decoded: a sprite the board never draws costs no memory.
  static Future<RallySpriteSet> fromManifest(
    String manifest,
    Future<ui.Image> Function(String file) decode, {
    Set<String>? only,
  }) async {
    final json = jsonDecode(manifest) as Map<String, Object?>;
    if (json['version'] != 2) throw FormatException('Rally manifest version ${json['version']}, wanted 2');
    final sets = json['sets']! as Map<String, Object?>;
    final loaded = <String, Map<String, RallySprite>>{};
    ui.Offset? canvasAnchor;
    try {
      for (final set in const ['day', 'night']) {
        final entries = sets[set]! as Map<String, Object?>;
        final sprites = loaded[set] = <String, RallySprite>{};
        for (final entry in entries.entries) {
          final fields = entry.value! as Map<String, Object?>;
          final anchorX = _whole(fields, 'anchorX', set, entry.key);
          final anchorY = _whole(fields, 'anchorY', set, entry.key);
          final offsetX = _whole(fields, 'offsetX', set, entry.key);
          final offsetY = _whole(fields, 'offsetY', set, entry.key);
          final sum = ui.Offset((anchorX + offsetX).toDouble(), (anchorY + offsetY).toDouble());
          if (sum != (canvasAnchor ??= sum)) {
            throw FormatException('Rally sprite $set/${entry.key}: anchor + offset is $sum, not $canvasAnchor');
          }
          if (only != null && !only.contains(entry.key)) continue;
          final image = await decode(fields['file']! as String);
          sprites[entry.key] = (image: image, anchor: ui.Offset(anchorX.toDouble(), anchorY.toDouble()));
        }
      }
    } on Object {
      // Half a load is not kept: free what was decoded.
      _disposeAll(loaded.values.expand((sprites) => sprites.values.map((s) => s.image)));
      rethrow;
    }
    return RallySpriteSet(day: loaded['day']!, night: loaded['night']!, tilePx: (json['tilePx']! as num).toInt());
  }

  static int _whole(Map<String, Object?> fields, String name, String set, String key) {
    final value = fields[name];
    if (value is! int) throw FormatException('Rally sprite $set/$key: $name is $value, not a whole number');
    return value;
  }

  /// Pixels of one tile width in the images.
  final int tilePx;

  final Map<String, RallySprite> _day;
  final Map<String, RallySprite> _night;

  /// The sprite called [key] in the day set ([daylight]) or the night set, or null when the set has none.
  RallySprite? spriteFor(String key, {required bool daylight}) => (daylight ? _day : _night)[key];

  /// The bytes the decoded images take (width x height x 4, both sets summed).
  int get decodedBytes =>
      [..._day.values, ..._night.values].fold(0, (sum, s) => sum + s.image.width * s.image.height * 4);

  /// Frees the decoded images (an image shared by two entries is freed once). The sprites must not be drawn afterwards.
  void dispose() => _disposeAll([..._day.values, ..._night.values].map((s) => s.image));
}

void _disposeAll(Iterable<ui.Image> images) {
  final seen = <ui.Image>{};
  for (final image in images) {
    if (seen.add(image)) image.dispose();
  }
}

/// The art of the new look: the [scenery] sprites keyed by City prop key, and, when that art exists, the [cars] and
/// [items] groups. A null group means today's code car or items. The art owns its images: [dispose] frees them.
final class RallyArt {
  const RallyArt({required this.scenery, this.cars, this.items});

  /// Reads the manifests and decodes every image with [decode]. [sceneryOnly] limits the scenery to the keys Rally
  /// draws. If any group fails, the images of the groups before it are freed too and the error is rethrown.
  static Future<RallyArt> fromManifests({
    required String scenery,
    String? cars,
    String? items,
    required Future<ui.Image> Function(String file) decode,
    Future<ui.Image> Function(String file)? decodeCars,
    Future<ui.Image> Function(String file)? decodeItems,
    Set<String>? sceneryOnly,
  }) async {
    final loaded = <RallySpriteSet>[];
    try {
      final sceneryGroup = await RallySpriteSet.fromManifest(scenery, decode, only: sceneryOnly);
      loaded.add(sceneryGroup);
      RallySpriteSet? carGroup;
      if (cars != null) loaded.add(carGroup = await RallySpriteSet.fromManifest(cars, decodeCars ?? decode));
      RallySpriteSet? itemGroup;
      if (items != null) loaded.add(itemGroup = await RallySpriteSet.fromManifest(items, decodeItems ?? decode));
      return RallyArt(scenery: sceneryGroup, cars: carGroup, items: itemGroup);
    } on Object {
      for (final group in loaded) {
        group.dispose();
      }
      rethrow;
    }
  }

  /// The City props the scenery draws, by City prop key (`lamp`, `pine_light`, `fox`, ...).
  final RallySpriteSet scenery;

  /// The car sprites, or null for today's code car.
  final RallySpriteSet? cars;

  /// The item sprites, or null for today's code items.
  final RallySpriteSet? items;

  /// The bytes every group's decoded images take.
  int get decodedBytes => scenery.decodedBytes + (cars?.decodedBytes ?? 0) + (items?.decodedBytes ?? 0);

  /// Frees every image this art decoded. The art must not be drawn afterwards.
  void dispose() {
    scenery.dispose();
    cars?.dispose();
    items?.dispose();
  }
}

/// Hands the [RallyArt] to the board below it. No scope, or a scope holding null, is today's board.
class RallyArtScope extends InheritedWidget {
  const RallyArtScope({super.key, required this.art, required super.child});

  final RallyArt? art;

  /// The art at [context], or null with no scope (or a scope that holds none). Registers a dependency.
  static RallyArt? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<RallyArtScope>()?.art;

  @override
  bool updateShouldNotify(RallyArtScope oldWidget) => !identical(art, oldWidget.art);
}
