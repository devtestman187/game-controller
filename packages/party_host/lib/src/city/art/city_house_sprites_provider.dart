/// The app-level owner of the house sprites (City Rush, New houses (test) switch): it loads both sets once when the
/// switch turns on, holds them while it stays on, and frees the images when it turns off.
library;

import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_assets/asset_manifest.dart' show assetPackage;

import '../../look_providers.dart' show lookSettingsProvider;
import 'city_house_sprites.dart';

/// Where the sprites come from, so a test can supply its own. The default reads the bundled manifest and decodes the
/// 32 images.
final cityHouseSpriteLoaderProvider = Provider<Future<CityHouseSprites> Function()>((ref) => loadCityHouseSprites);

/// The sprites: null while the switch is off, a value once both sets have loaded, an error when the load failed. The
/// map reads this and draws its own houses until there is a value (and when there is an error).
///
/// A failed load is not retried: the map stays on the painter until the switch is turned off and on.
final cityHouseSpritesProvider = FutureProvider<CityHouseSprites?>((ref) async {
  if (!ref.watch(lookSettingsProvider.select((settings) => settings.newHouses))) return null;
  final load = ref.read(cityHouseSpriteLoaderProvider);
  var disposed = false;
  ref.onDispose(() => disposed = true);
  final sprites = await load();
  if (disposed) {
    // The switch went off (or the app closed) while the images were decoding: nothing will ever draw them.
    sprites.dispose();
    return null;
  }
  ref.onDispose(sprites.dispose);
  return sprites;
}, retry: (_, _) => null);

/// Loads the manifest and the 32 images from the bundled assets.
Future<CityHouseSprites> loadCityHouseSprites() async {
  const folder = 'packages/$assetPackage/images/city/houses';
  final manifest = await rootBundle.loadString('$folder/manifest.json');
  return CityHouseSprites.fromManifest(manifest, (file) async {
    final data = await rootBundle.load('$folder/$file');
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  });
}
