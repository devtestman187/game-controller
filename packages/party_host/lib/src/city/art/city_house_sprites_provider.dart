/// The app-level owner of the house, prop and pawn sprites (City Rush, New look (test) switch): each group loads
/// both sets once when the switch turns on, is held while it stays on, and is freed after the next frame once it turns off.
library;

import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart' show WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_assets/asset_manifest.dart' show assetPackage;

import '../../look_providers.dart' show lookSettingsProvider;
import 'city_house_sprites.dart';
import 'city_pawn_sprites.dart';
import 'city_prop_sprites.dart';

/// Where the sprites come from, so a test can supply its own. The default reads the bundled manifest and decodes the
/// 32 images.
final cityHouseSpriteLoaderProvider = Provider<Future<CityHouseSprites> Function()>((ref) => loadCityHouseSprites);

/// The sprites: null while the switch is off, a value once both sets have loaded, an error when the load failed. The
/// map reads this and draws its own houses until there is a value (and when there is an error).
///
/// A failed load is not retried: the map stays on the painter until the switch is turned off and on.
final cityHouseSpritesProvider = FutureProvider<CityHouseSprites?>((ref) async {
  if (!ref.watch(lookSettingsProvider.select((settings) => settings.newLook))) return null;
  final load = ref.read(cityHouseSpriteLoaderProvider);
  var disposed = false;
  ref.onDispose(() => disposed = true);
  final sprites = await load();
  if (disposed) {
    // The switch went off (or the app closed) while the images were decoding: nothing will ever draw them.
    sprites.dispose();
    return null;
  }
  ref.onDispose(() => _freeAfterFrame(sprites.dispose));
  return sprites;
}, retry: (_, _) => null);

/// Frees held sprites after the next frame, not the moment the switch goes off: the map's painters of the frame on screen
/// may still hold them until the map has rebuilt without them.
void _freeAfterFrame(void Function() free) {
  final binding = WidgetsBinding.instance;
  binding.addPostFrameCallback((_) => free());
  binding.scheduleFrame();
}

/// Where the prop sprites come from, so a test can supply its own. The default reads the bundled manifest and decodes
/// the 49 images.
final cityPropSpriteLoaderProvider = Provider<Future<CityPropSprites> Function()>((ref) => loadCityPropSprites);

/// The prop sprites, held under the same rules as the houses: null while the switch is off, loaded when it turns on,
/// held while it stays on, freed when it goes off (and freed on arrival when it went off mid-load).
final cityPropSpritesProvider = FutureProvider<CityPropSprites?>((ref) async {
  if (!ref.watch(lookSettingsProvider.select((settings) => settings.newLook))) return null;
  final load = ref.read(cityPropSpriteLoaderProvider);
  var disposed = false;
  ref.onDispose(() => disposed = true);
  final sprites = await load();
  if (disposed) {
    sprites.dispose();
    return null;
  }
  ref.onDispose(() => _freeAfterFrame(sprites.dispose));
  return sprites;
}, retry: (_, _) => null);

/// Where the pawn sprites come from, so a test can supply its own. The default reads the bundled manifest and decodes
/// the 45 images.
final cityPawnSpriteLoaderProvider = Provider<Future<CityPawnSprites> Function()>((ref) => loadCityPawnSprites);

/// The pawn sprites, held under the same rules as the props: null while the switch is off, loaded when it turns on,
/// held while it stays on, freed when it goes off (and freed on arrival when it went off mid-load). A failed load is an
/// error value; the map keeps drawing the code pawn.
final cityPawnSpritesProvider = FutureProvider<CityPawnSprites?>((ref) async {
  if (!ref.watch(lookSettingsProvider.select((settings) => settings.newLook))) return null;
  final load = ref.read(cityPawnSpriteLoaderProvider);
  var disposed = false;
  ref.onDispose(() => disposed = true);
  final sprites = await load();
  if (disposed) {
    sprites.dispose();
    return null;
  }
  ref.onDispose(() => _freeAfterFrame(sprites.dispose));
  return sprites;
}, retry: (_, _) => null);

/// Loads the manifest and the 32 images from the bundled assets. With [daylight] only that set's 16 images are decoded;
/// with a [targetTilePx] below the manifest's tile width they are decoded smaller (see [CityHouseSprites.fromManifest]).
/// The defaults load both sets at full size.
Future<CityHouseSprites> loadCityHouseSprites({bool? daylight, int? targetTilePx}) async {
  const folder = 'packages/$assetPackage/images/city/houses';
  final manifest = await rootBundle.loadString('$folder/manifest.json');
  return CityHouseSprites.fromManifest(
    manifest,
    (file) => _decode('$folder/$file'),
    daylight: daylight,
    targetTilePx: targetTilePx,
    decodeScaled: (file, scale) => _decodeScaled('$folder/$file', scale),
  );
}

/// The prop sprites the map never draws, so they are not decoded: the plaza slab (the code slab stays).
const cityPropSkippedSprites = {'plaza_slab'};

/// Loads the manifest and the images from the bundled assets, except [cityPropSkippedSprites]. [decode] reads one image by
/// its asset path; tests pass their own.
Future<CityPropSprites> loadCityPropSprites({
  Future<ui.Image> Function(String path)? decode,
  bool? daylight,
  int? targetTilePx,
}) async {
  const folder = 'packages/$assetPackage/images/city/props';
  final manifest = await rootBundle.loadString('$folder/manifest.json');
  final read = decode ?? _decode;
  return CityPropSprites.fromManifest(
    manifest,
    (file) => read('$folder/$file'),
    skip: cityPropSkippedSprites,
    daylight: daylight,
    targetTilePx: targetTilePx,
    // A test's own [decode] is full size: only the bundled decode can be scaled.
    decodeScaled: decode == null ? (file, scale) => _decodeScaled('$folder/$file', scale) : null,
  );
}

/// Loads the pawn manifest and its images from the bundled assets. [decode] reads one image by its asset path; tests
/// pass their own.
Future<CityPawnSprites> loadCityPawnSprites({
  Future<ui.Image> Function(String path)? decode,
  bool? daylight,
  int? targetTilePx,
}) async {
  const folder = 'packages/$assetPackage/images/city/pawns';
  final manifest = await rootBundle.loadString('$folder/manifest.json');
  final read = decode ?? _decode;
  return CityPawnSprites.fromManifest(
    manifest,
    (file) => read('$folder/$file'),
    daylight: daylight,
    targetTilePx: targetTilePx,
    decodeScaled: decode == null ? (file, scale) => _decodeScaled('$folder/$file', scale) : null,
  );
}

/// Decodes the bundled image at [path] at [scale] of its size: the width is round(source width x [scale]), the height
/// follows. The codec is told the target width, so the full-size pixels are never held.
Future<ui.Image> _decodeScaled(String path, double scale) async {
  final data = await rootBundle.load(path);
  final buffer = await ui.ImmutableBuffer.fromUint8List(data.buffer.asUint8List());
  try {
    final descriptor = await ui.ImageDescriptor.encoded(buffer);
    try {
      final codec = await descriptor.instantiateCodec(targetWidth: (descriptor.width * scale).round());
      try {
        return (await codec.getNextFrame()).image;
      } finally {
        codec.dispose();
      }
    } finally {
      descriptor.dispose();
    }
  } finally {
    buffer.dispose();
  }
}

/// Full-size decode of the bundled image at [path].
Future<ui.Image> _decode(String path) async {
  final data = await rootBundle.load(path);
  final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
}
