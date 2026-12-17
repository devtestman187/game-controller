/// The app-level owner of the house, prop and pawn sprites (City Rush, New look (test) switch): each group is a family keyed
/// by [CitySpriteKey] (which time of day, and the decode size). A member loads only its set at its size, is held while
/// something listens and the switch stays on, and is freed after the next frame once it is let go or the switch turns off.
///
/// The old plain providers ([cityHouseSpritesProvider] and its two siblings) are the member with the key
/// [citySpriteAllKey]: both sets at full size, kept alive. The map uses them (through [cityHouseSpriteKey] and its
/// siblings) only when a test has replaced the old zero-argument loader.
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

/// Which sprites a family member loads: the [daylight] set (null: both) decoded at [target] px per tile width (null: full
/// size).
typedef CitySpriteKey = ({bool? daylight, int? target});

/// The key of the old plain providers: both sets, full size.
const citySpriteAllKey = (daylight: null, target: null);

/// The tile widths, in px, of the bundled sprite sources: the cap of the decode size of each group.
const cityHouseManifestTilePx = 384;
const cityPropManifestTilePx = 384;
const cityPawnManifestTilePx = 256;

Future<CityHouseSprites> _loadAllHouses() => loadCityHouseSprites();
Future<CityPropSprites> _loadAllProps() => loadCityPropSprites();
Future<CityPawnSprites> _loadAllPawns() => loadCityPawnSprites();

/// Where the sprites come from, so a test can supply its own. The default reads the bundled manifest and decodes the
/// 32 images. A test that replaces this gets its loader for every member of [cityHouseSpritesFamily], and the map then
/// follows [cityHouseSpritesProvider] (see [cityHouseSpriteKey]).
final cityHouseSpriteLoaderProvider = Provider<Future<CityHouseSprites> Function()>((ref) => _loadAllHouses);

/// The per-key loader of the house sprites, used while the plain loader is the default: reads the bundled manifest and
/// decodes one set at the key's size.
final cityHouseSpriteKeyLoaderProvider = Provider<Future<CityHouseSprites> Function(CitySpriteKey)>(
  (ref) =>
      (key) => loadCityHouseSprites(daylight: key.daylight, targetTilePx: key.target),
);

/// The member of the house sprites for a time of day and a decode size: null while the switch is off, a value once its
/// set has loaded, an error when the load failed. Not kept alive: it is freed (after the next frame) when the last
/// listener lets go, so the map holds the old member until the new one has landed.
///
/// A failed load is not retried: the map keeps what it draws until the switch is turned off and on.
final cityHouseSpritesFamily = FutureProvider.autoDispose.family<CityHouseSprites?, CitySpriteKey>((ref, key) {
  final plain = ref.read(cityHouseSpriteLoaderProvider);
  final keyed = ref.read(cityHouseSpriteKeyLoaderProvider);
  return _held<CityHouseSprites>(
    ref,
    key,
    identical(plain, _loadAllHouses) ? () => keyed(key) : plain,
    (sprites) => sprites.dispose(),
  );
}, retry: (_, _) => null);

/// The sprites of both sets at full size: the member [citySpriteAllKey].
final cityHouseSpritesProvider = cityHouseSpritesFamily(citySpriteAllKey);

/// The key the map follows for [daylight] and the device's decode size [target]: [citySpriteAllKey] when a test has
/// replaced the plain loader.
CitySpriteKey cityHouseSpriteKey(ProviderContainer container, {required bool daylight, required int target}) =>
    identical(container.read(cityHouseSpriteLoaderProvider), _loadAllHouses)
    ? (daylight: daylight, target: target)
    : citySpriteAllKey;

/// Loads one member: null while the switch is off; the sprites once loaded, freed if the member was let go while decoding;
/// freed after the next frame when the member is let go later.
Future<T?> _held<T extends Object>(
  Ref ref,
  CitySpriteKey key,
  Future<T> Function() load,
  void Function(T sprites) free,
) async {
  if (!ref.watch(lookSettingsProvider.select((settings) => settings.newLook))) return null;
  if (key == citySpriteAllKey) ref.keepAlive();
  var disposed = false;
  ref.onDispose(() => disposed = true);
  final sprites = await load();
  if (disposed) {
    // The switch went off (or the member was let go, or the app closed) while the images were decoding: nothing will
    // ever draw them.
    free(sprites);
    return null;
  }
  ref.onDispose(() => _freeAfterFrame(() => free(sprites)));
  return sprites;
}

/// Frees held sprites after the next frame, not the moment the switch goes off: the map's painters of the frame on screen
/// may still hold them until the map has rebuilt without them.
void _freeAfterFrame(void Function() free) {
  final binding = WidgetsBinding.instance;
  binding.addPostFrameCallback((_) => free());
  binding.scheduleFrame();
}

/// Where the prop sprites come from, so a test can supply its own. The default reads the bundled manifest and decodes
/// the 49 images.
final cityPropSpriteLoaderProvider = Provider<Future<CityPropSprites> Function()>((ref) => _loadAllProps);

/// The per-key loader of the prop sprites, used while the plain loader is the default.
final cityPropSpriteKeyLoaderProvider = Provider<Future<CityPropSprites> Function(CitySpriteKey)>(
  (ref) =>
      (key) => loadCityPropSprites(daylight: key.daylight, targetTilePx: key.target),
);

/// The prop sprites, held under the same rules as the houses: null while the switch is off, loaded when it turns on,
/// held while something listens, freed when it goes off or is let go (and freed on arrival when that happened mid-load).
final cityPropSpritesFamily = FutureProvider.autoDispose.family<CityPropSprites?, CitySpriteKey>((ref, key) {
  final plain = ref.read(cityPropSpriteLoaderProvider);
  final keyed = ref.read(cityPropSpriteKeyLoaderProvider);
  return _held<CityPropSprites>(
    ref,
    key,
    identical(plain, _loadAllProps) ? () => keyed(key) : plain,
    (sprites) => sprites.dispose(),
  );
}, retry: (_, _) => null);

/// The prop sprites of both sets at full size: the member [citySpriteAllKey].
final cityPropSpritesProvider = cityPropSpritesFamily(citySpriteAllKey);

/// The key the map follows for the props; see [cityHouseSpriteKey].
CitySpriteKey cityPropSpriteKey(ProviderContainer container, {required bool daylight, required int target}) =>
    identical(container.read(cityPropSpriteLoaderProvider), _loadAllProps)
    ? (daylight: daylight, target: target)
    : citySpriteAllKey;

/// Where the pawn sprites come from, so a test can supply its own. The default reads the bundled manifest and decodes
/// the 45 images.
final cityPawnSpriteLoaderProvider = Provider<Future<CityPawnSprites> Function()>((ref) => _loadAllPawns);

/// The per-key loader of the pawn sprites, used while the plain loader is the default.
final cityPawnSpriteKeyLoaderProvider = Provider<Future<CityPawnSprites> Function(CitySpriteKey)>(
  (ref) =>
      (key) => loadCityPawnSprites(daylight: key.daylight, targetTilePx: key.target),
);

/// The pawn sprites, held under the same rules as the props. A failed load is an error value; the map keeps drawing the
/// code pawn. The map asks for both sets (the pawn eases between them), so only the decode size is in its key.
final cityPawnSpritesFamily = FutureProvider.autoDispose.family<CityPawnSprites?, CitySpriteKey>((ref, key) {
  final plain = ref.read(cityPawnSpriteLoaderProvider);
  final keyed = ref.read(cityPawnSpriteKeyLoaderProvider);
  return _held<CityPawnSprites>(
    ref,
    key,
    identical(plain, _loadAllPawns) ? () => keyed(key) : plain,
    (sprites) => sprites.dispose(),
  );
}, retry: (_, _) => null);

/// The pawn sprites of both sets at full size: the member [citySpriteAllKey].
final cityPawnSpritesProvider = cityPawnSpritesFamily(citySpriteAllKey);

/// The key the map follows for the pawns at the decode size [target]; see [cityHouseSpriteKey].
CitySpriteKey cityPawnSpriteKey(ProviderContainer container, {required int target}) =>
    identical(container.read(cityPawnSpriteLoaderProvider), _loadAllPawns)
    ? (daylight: null, target: target)
    : citySpriteAllKey;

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
