/// The app-level owner of the Wind-Up Rally art (New look (test) switch): it loads once when the switch turns on, is
/// held while it stays on, and is freed after the next frame once it turns off. It decodes its own images from the City
/// props files: it never shares, clones or frees an image of the City props provider.
library;

import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:game_assets/asset_manifest.dart' show assetPackage;
import 'package:rally_game/rally_game.dart' show RallyArt, RallyArtScope, RallyClayScope;
import 'package:toy_look/toy_look.dart' show ToyBoardTime, ToyTime;

import 'look_providers.dart' show lookSettingsProvider;

/// The City prop keys the Rally board draws; the other props are not decoded.
const rallySceneryKeys = {
  'lamp',
  'pine_light',
  'pine_dark',
  'ball_light',
  'ball_dark',
  'bush_light',
  'bush_dark',
  'flower_pink',
  'flower_yellow',
  'flower_white',
  'flower_lavender',
  'hen',
  'fox',
};

/// Where the art comes from, so a test can supply its own. The default reads the bundled City props manifest and
/// decodes the images Rally draws.
final rallyArtLoaderProvider = Provider<Future<RallyArt> Function()>((ref) => loadRallyArt);

/// The art: null while the switch is off, a value once it has loaded, an error when the load failed. The board draws
/// today's art until there is a value (and when there is an error). A failed load is not retried.
final rallyArtProvider = FutureProvider<RallyArt?>((ref) async {
  if (!ref.watch(lookSettingsProvider.select((settings) => settings.newLook))) return null;
  final load = ref.read(rallyArtLoaderProvider);
  var disposed = false;
  ref.onDispose(() => disposed = true);
  final art = await load();
  if (disposed) {
    // The switch went off (or the app closed) while the images were decoding: nothing will ever draw them.
    art.dispose();
    return null;
  }
  ref.onDispose(() => _freeAfterFrame(art.dispose));
  return art;
}, retry: (_, _) => null);

/// Frees held art after the next frame, not the moment the switch goes off: the board of the frame on screen may still
/// hold it until the board has rebuilt without it.
void _freeAfterFrame(void Function() free) {
  final binding = WidgetsBinding.instance;
  binding.addPostFrameCallback((_) => free());
  binding.scheduleFrame();
}

/// Loads the City props manifest and decodes the [rallySceneryKeys] images from the bundled assets. [readText] reads
/// the manifests and [decode] one image, both by asset path; tests pass their own. The item sprites (every key, day and
/// night) load with the scenery under one rule: if either group fails, the whole load fails and the board stays today's.
/// The car sprites are not decoded here: the art holds a per-light source that decodes one light of cars at a time (a
/// board holds its light, [RallyArtScopeRoot] decodes the coming game's light ahead) and frees it through
/// [scheduleFree] (after the next frame by default).
Future<RallyArt> loadRallyArt({
  Future<String> Function(String path)? readText,
  Future<ui.Image> Function(String path)? decode,
  void Function(void Function() free)? scheduleFree,
}) async {
  const folder = 'packages/$assetPackage/images/city/props';
  const carsFolder = 'packages/$assetPackage/images/rally/cars';
  const itemsFolder = 'packages/$assetPackage/images/rally/items';
  final readManifest = readText ?? rootBundle.loadString;
  final manifest = await readManifest('$folder/manifest.json');
  final carsManifest = await readManifest('$carsFolder/manifest.json');
  final itemsManifest = await readManifest('$itemsFolder/manifest.json');
  final read = decode ?? _decode;
  return RallyArt.fromManifests(
    scenery: manifest,
    lightCars: carsManifest,
    items: itemsManifest,
    decode: (file) => read('$folder/$file'),
    decodeLightCars: (file) => read('$carsFolder/$file'),
    decodeItems: (file) => read('$itemsFolder/$file'),
    sceneryOnly: rallySceneryKeys,
    scheduleFree: scheduleFree ?? _freeAfterFrame,
  );
}

Future<ui.Image> _decode(String path) async {
  final data = await rootBundle.load(path);
  final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
}

/// Gives the Rally board below it the art of [rallyArtProvider]: no art while the switch is off, while it loads and
/// when the load failed, so the board is today's board. It also tells the art's car source which light the coming game
/// draws ([ToyBoardTime]), so that light's cars decode before the board asks for them.
class RallyArtScopeRoot extends ConsumerWidget {
  const RallyArtScopeRoot({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final art = ref.watch(rallyArtProvider).value;
    final time = ToyBoardTime.maybeOf(context);
    // Idempotent: the source ignores the light it already knows.
    if (art != null && time != null) art.carLights?.prefetch(time == ToyTime.day);
    return RallyArtScope(art: art, child: child);
  }
}

/// Tells the Rally board below it whether the clay look is on: it follows the New look switch alone (it watches only
/// [lookSettingsProvider] newLook), so it neither waits for the sprite art to load nor goes off when that load fails.
class RallyClayScopeRoot extends ConsumerWidget {
  const RallyClayScopeRoot({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final switchOn = ref.watch(lookSettingsProvider.select((settings) => settings.newLook));
    return RallyClayScope(clay: switchOn, child: child);
  }
}
