/// The built layer of the City Rush map's night paint: everything that only changes when a tile is built, a lamp goes
/// on or off, or the screen changes, baked once into one image.
///
/// The caller records the road pattern fills, the darker edge lines and the glow field into a canvas ([CityBuiltLayer.update]
/// hands it one that is already scaled to logical px); the layer rasterizes that picture asynchronously at device
/// pixels. Every other frame just draws [CityBuiltLayer.image]. A bake that ends after a newer one started is dropped.
library;

import 'dart:async';
import 'dart:ui' as ui;

/// The key that says whether the baked image is still right: the built tile set, the logical size, the device
/// pixel ratio and the daylight flag. The lit lamp set is no longer in it (the glow is drawn live; callers pass an empty
/// [lit]). Set order never matters.
String cityBuiltLayerKey({
  required Set<String> built,
  required Set<String> lit,
  required ui.Size size,
  required double devicePixelRatio,
  required bool daylight,
}) {
  final b = built.toList()..sort();
  final l = lit.toList()..sort();
  return '${b.join(',')}|${l.join(',')}|${size.width}x${size.height}|$devicePixelRatio|$daylight';
}

/// Rasterizes [picture] to an image of [width] by [height] device pixels.
typedef BuiltLayerRaster = Future<ui.Image> Function(ui.Picture picture, int width, int height);

Future<ui.Image> _defaultRaster(ui.Picture picture, int width, int height) => picture.toImage(width, height);

/// Owns the baked image. [update] rebakes only when the key changes.
class CityBuiltLayer {
  CityBuiltLayer({BuiltLayerRaster? raster}) : _raster = raster ?? _defaultRaster;

  final BuiltLayerRaster _raster;

  /// The newest finished image, or null before the first bake lands.
  ui.Image? image;

  /// How many bakes were started (each key change starts one).
  int bakeCount = 0;

  /// The milliseconds the latest finished bake took, recording plus rasterizing.
  double lastBakeMs = 0;

  /// Called after a newer image is installed.
  ui.VoidCallback? onChanged;

  String? _key;
  int _generation = 0;
  bool _disposed = false;

  /// Bakes when [key] differs from the last one. [record] draws in logical px; [size] is the logical size.
  Future<void> update({
    required String key,
    required ui.Size size,
    required double devicePixelRatio,
    required void Function(ui.Canvas canvas) record,
  }) async {
    if (_disposed || key == _key) return;
    _key = key;
    bakeCount++;
    final generation = ++_generation;
    final watch = Stopwatch()..start();
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder)..scale(devicePixelRatio);
    final ui.Picture picture;
    try {
      record(canvas);
      picture = recorder.endRecording();
    } catch (_) {
      // A throw while recording must not stick either: the next update with the same key bakes again.
      if (generation == _generation) _key = null;
      rethrow;
    }
    final ui.Image baked;
    try {
      baked = await _raster(picture, (size.width * devicePixelRatio).ceil(), (size.height * devicePixelRatio).ceil());
    } catch (_) {
      // A failed bake must not stick: the next update with the same key bakes again.
      if (generation == _generation) _key = null;
      rethrow;
    } finally {
      picture.dispose();
    }
    watch.stop();
    if (_disposed || generation != _generation) {
      baked.dispose();
      return;
    }
    lastBakeMs = watch.elapsedMicroseconds / Duration.microsecondsPerMillisecond;
    final old = image;
    image = baked;
    old?.dispose();
    onChanged?.call();
  }

  void dispose() {
    _disposed = true;
    image?.dispose();
    image = null;
  }
}
