/// Pre-rendered art for the Wind-Up Rally board under the new look: scenery sprites (the City props, by City prop
/// key) and, when the art exists, car sprites and item sprites. With no [RallyArt] the board is today's board.
///
/// Each group is read from a manifest of version 2, like the City manifests: `{"version":2,"tilePx":384,"sets":{
/// "day":{"lamp":{"file":..,"anchorX":..,"anchorY":..,"offsetX":..,"offsetY":..}, ...},"night":{...}}}`. Every
/// number is a whole number; the anchor is the pixel of the (cropped) image that sits on the object's ground point,
/// and anchor plus offset is the same pixel for every entry of the group (where the anchor sat on the uncropped canvas).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// One sprite and the pixel of it that sits on the object's ground point.
typedef RallySprite = ({ui.Image image, ui.Offset anchor});

/// The decoded sprites of one group (the scenery, the cars or the items): a day set and a night set by key, drawn at
/// [tilePx] pixels per tile width.
final class RallySpriteSet {
  RallySpriteSet({
    required Map<String, RallySprite> day,
    required Map<String, RallySprite> night,
    required this.tilePx,
    this.headings = 16,
  })
    // ignore: prefer_initializing_formals
    : _day = day,
       // ignore: prefer_initializing_formals
       _night = night;

  /// Reads [manifest] and decodes each entry's image with [decode], called with the entry's file name. Throws a
  /// [FormatException] for a version other than 2, a number that is not whole, a missing field, or an entry whose anchor
  /// plus offset differs from the first entry's. A load that fails frees every image decoded so far and rethrows.
  ///
  /// With [only], other keys are not decoded: a sprite the board never draws costs no memory. With [daylight] true
  /// only the day set is decoded, with false only the night set (the other set is empty); null decodes both.
  static Future<RallySpriteSet> fromManifest(
    String manifest,
    Future<ui.Image> Function(String file) decode, {
    Set<String>? only,
    bool? daylight,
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
        if (daylight != null && (set == 'day') != daylight) continue;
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
    return RallySpriteSet(
      day: loaded['day']!,
      night: loaded['night']!,
      tilePx: (json['tilePx']! as num).toInt(),
      headings: (json['headings'] as num?)?.toInt() ?? 16,
    );
  }

  static int _whole(Map<String, Object?> fields, String name, String set, String key) {
    final value = fields[name];
    if (value is! int) throw FormatException('Rally sprite $set/$key: $name is $value, not a whole number');
    return value;
  }

  /// Pixels of one tile width in the images.
  final int tilePx;

  /// How many baked headings the car sprites have (the manifest's `headings`; 16 when it names none): hNN is NN times
  /// 360 / [headings] degrees.
  final int headings;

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
  const RallyArt({required this.scenery, this.cars, this.items, this.carLights});

  /// Reads the manifests and decodes every image with [decode]. [sceneryOnly] limits the scenery to the keys Rally
  /// draws. If any group fails, the images of the groups before it are freed too and the error is rethrown.
  ///
  /// [cars] decodes both lights of cars now. [lightCars] instead decodes nothing now: it makes the per-light
  /// [carLights] source, which decodes one light at a time with [decodeLightCars] (else [decode]) and frees it through
  /// [scheduleFree].
  static Future<RallyArt> fromManifests({
    required String scenery,
    String? cars,
    String? lightCars,
    String? items,
    required Future<ui.Image> Function(String file) decode,
    Future<ui.Image> Function(String file)? decodeCars,
    Future<ui.Image> Function(String file)? decodeLightCars,
    Future<ui.Image> Function(String file)? decodeItems,
    Set<String>? sceneryOnly,
    RallyFreeScheduler? scheduleFree,
  }) async {
    final loaded = <RallySpriteSet>[];
    try {
      final sceneryGroup = await RallySpriteSet.fromManifest(scenery, decode, only: sceneryOnly);
      loaded.add(sceneryGroup);
      RallySpriteSet? carGroup;
      if (cars != null) loaded.add(carGroup = await RallySpriteSet.fromManifest(cars, decodeCars ?? decode));
      RallySpriteSet? itemGroup;
      if (items != null) loaded.add(itemGroup = await RallySpriteSet.fromManifest(items, decodeItems ?? decode));
      return RallyArt(
        scenery: sceneryGroup,
        cars: carGroup,
        items: itemGroup,
        carLights: lightCars == null
            ? null
            : RallyCarLights(
                load: (daylight) =>
                    RallySpriteSet.fromManifest(lightCars, decodeLightCars ?? decode, daylight: daylight),
                scheduleFree: scheduleFree,
              ),
      );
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

  /// The per-light car sprites (one light decoded at a time), or null when the cars are [cars] or today's code car.
  final RallyCarLights? carLights;

  /// This art with [cars] as its car sprites (the board's own: the light it latched, or none for the code car).
  RallyArt withCars(RallySpriteSet? cars) => RallyArt(scenery: scenery, cars: cars, items: items);

  /// The bytes every group's decoded images take (the car light now decoded, if any).
  int get decodedBytes =>
      scenery.decodedBytes + (cars?.decodedBytes ?? 0) + (items?.decodedBytes ?? 0) + (carLights?.decodedBytes ?? 0);

  /// Frees every image this art decoded. The art must not be drawn afterwards.
  void dispose() {
    scenery.dispose();
    cars?.dispose();
    items?.dispose();
    carLights?.dispose();
  }
}

/// Runs [free] after the next frame (or when a test says so).
typedef RallyFreeScheduler = void Function(void Function() free);

void _freeAfterNextFrame(void Function() free) {
  final binding = WidgetsBinding.instance;
  binding.addPostFrameCallback((_) => free());
  binding.scheduleFrame();
}

/// One board's hold on the car sprites of one light. [sprites] is null until that light is decoded (and after
/// [release] or the source's disposal); listeners are told when it arrives.
final class RallyCarsHandle extends ChangeNotifier {
  RallyCarsHandle._(this._lights, this.daylight);

  final RallyCarLights _lights;

  /// The light this hold is for.
  final bool daylight;
  bool _released = false;

  RallySpriteSet? get sprites => _released ? null : _lights._setOf(daylight);

  void _arrived() => notifyListeners();

  /// Drops the hold. A light nobody holds is freed after the next frame. Call it once; later calls do nothing.
  void release() {
    if (_released) return;
    _released = true;
    _lights._release(this);
    dispose();
  }
}

class _Light {
  RallySpriteSet? set;
  bool loading = false;
  bool failed = false;
  bool freePending = false;
  final handles = <RallyCarsHandle>[];

  bool get empty => set == null && !loading && !freePending;
}

/// The car sprites by light, with at most one light decoded at a time. A board takes a [RallyCarsHandle] for its light
/// ([acquire]); the coming game's light is decoded ahead ([prefetch]) once the other light is neither held nor still
/// decoded. A light is kept while a board holds it, or while it is the coming light and the other is not held; any
/// other decoded light is freed after the next frame ([scheduleFree]). A light whose decode fails stays undecoded.
final class RallyCarLights {
  RallyCarLights({required this.load, RallyFreeScheduler? scheduleFree})
    : _scheduleFree = scheduleFree ?? _freeAfterNextFrame;

  /// Decodes the cars of one light (true: day).
  final Future<RallySpriteSet> Function(bool daylight) load;
  final RallyFreeScheduler _scheduleFree;
  final _day = _Light();
  final _night = _Light();
  bool? _coming;
  bool _disposed = false;

  _Light _of(bool daylight) => daylight ? _day : _night;

  RallySpriteSet? _setOf(bool daylight) => _of(daylight).set;

  /// The bytes of the car light decoded now.
  int get decodedBytes => (_day.set?.decodedBytes ?? 0) + (_night.set?.decodedBytes ?? 0);

  /// Holds [daylight]'s cars for one board.
  RallyCarsHandle acquire(bool daylight) {
    final handle = RallyCarsHandle._(this, daylight);
    _of(daylight).handles.add(handle);
    _reconcile();
    return handle;
  }

  void _release(RallyCarsHandle handle) {
    _of(handle.daylight).handles.remove(handle);
    _reconcile();
  }

  /// Says which light the coming game draws; its cars decode ahead when the other light allows it.
  void prefetch(bool daylight) {
    if (_coming == daylight) return;
    _coming = daylight;
    _reconcile();
  }

  bool _needed(bool daylight) =>
      _of(daylight).handles.isNotEmpty || (_coming == daylight && _of(!daylight).handles.isEmpty);

  void _reconcile() {
    if (_disposed) return;
    for (final daylight in const [true, false]) {
      final light = _of(daylight);
      if (light.set != null && !light.freePending && !_needed(daylight)) {
        light.freePending = true;
        _scheduleFree(() => _free(daylight));
      }
    }
    for (final daylight in const [true, false]) {
      final light = _of(daylight);
      if (_needed(daylight) && light.set == null && !light.loading && !light.failed && _of(!daylight).empty) {
        _start(daylight);
      }
    }
  }

  void _free(bool daylight) {
    final light = _of(daylight);
    light.freePending = false;
    if (_disposed) return;
    if (light.set != null && !_needed(daylight)) {
      light.set!.dispose();
      light.set = null;
    }
    _reconcile();
  }

  void _start(bool daylight) {
    final light = _of(daylight);
    light.loading = true;
    unawaited(
      load(daylight).then<void>(
        (set) {
          light.loading = false;
          if (_disposed) {
            set.dispose();
            return;
          }
          light.set = set;
          for (final handle in List.of(light.handles)) {
            handle._arrived();
          }
          _reconcile();
        },
        onError: (Object _) {
          light.loading = false;
          light.failed = true;
          if (!_disposed) _reconcile();
        },
      ),
    );
  }

  /// Frees everything now. Holds, loads and frees in flight do nothing afterwards.
  void dispose() {
    _disposed = true;
    for (final light in [_day, _night]) {
      light.set?.dispose();
      light.set = null;
    }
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
