import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:toy_look/toy_look.dart' show toyLightClamp;

import 'city_big_trees.dart';
import 'city_glow_field.dart' show cityLightsAtPeak;
import 'city_grid.dart';
import 'city_pond.dart';

/// Map sparkles (map-redesign 3d): two small stars over each big tree and three over the pond. They are drawn with
/// one drawAtlas call from a star sprite built once, and they twinkle in 0.5 s steps, so the state changes at most
/// twice a second. With no clock the life painter paints bucket 0 only: one still frame.
const _bucketsPerSecond = 2;

/// The twinkle phases: a sparkle is bright for two buckets of every four, offset by its phase.
const _phases = 4;
const _brightAlpha = 1.0;
const _dimAlpha = 0.35;

/// Night halo: the landmark's colour at 6 % (the flower colour, or the pond's glint), kept to 235 a channel.
const citySparkleHaloShare = 0.06;

const _starDay = ui.Color(0xFFFFF8D6);
const _starNight = ui.Color(0xFFFFFFFF);
const _pondGlint = ui.Color(0xFF3CE0FF);

/// The flower colours of the big trees at night (the halo colour of a tree's sparkles).
const _treeHalos = [ui.Color(0xFFFF5FA2), ui.Color(0xFFFFD23F), ui.Color(0xFFFF6B4A), ui.Color(0xFFFFFFFF)];

/// Sprite cells: the star in the left 16 px square, the soft halo disc in the right one.
const _cell = 16.0;
const _starRect = ui.Rect.fromLTWH(0, 0, _cell, _cell);
const _haloRect = ui.Rect.fromLTWH(_cell, 0, _cell, _cell);

/// Star and halo radius, in tiles.
const _starTiles = 0.06;
const _haloTiles = 0.16;

/// Big trees first (index 0 to 3), then the pond (index 4).
const _pondLandmark = 4;

/// Which flower of a big tree gets a sparkle.
const _treeFlowers = [1, 5];

/// One sparkle: where it sits (canvas px), its landmark (0 to 3 big trees, 4 pond), its twinkle phase and its halo.
class CitySparkle {
  const CitySparkle({required this.centre, required this.landmark, required this.phase, required this.halo});

  final ui.Offset centre;
  final int landmark;
  final int phase;
  final ui.Color halo;
}

/// The sparkles of every landmark on [stage]: 2 over each big tree, 3 over the pond.
List<CitySparkle> citySparkles(CityStage stage) {
  final out = <CitySparkle>[];
  final trees = cityBigTreeCells();
  for (var i = 0; i < trees.length; i++) {
    final flowers = cityBigTreeFlowerCentres(stage, trees[i]);
    for (final k in _treeFlowers) {
      out.add(
        CitySparkle(
          centre: flowers[k],
          landmark: i,
          phase: out.length % _phases,
          halo: _treeHalos[(k + i) % _treeHalos.length],
        ),
      );
    }
  }
  for (final cell in cityPondCells().take(3)) {
    out.add(
      CitySparkle(
        centre: stage.project(cell.gx + 0.5, cell.gy + 0.5),
        landmark: _pondLandmark,
        phase: out.length % _phases,
        halo: _pondGlint,
      ),
    );
  }
  return out;
}

/// One drawn state: each sparkle's twinkle alpha (0 to 1), in [citySparkles] order.
class CitySparkleFrame {
  const CitySparkleFrame(this.alphas);

  final List<double> alphas;
}

/// The sparkle state of a map. It is worked out once per 0.5 s bucket and kept until the bucket changes.
class CitySparkleField {
  CitySparkleField(CityStage stage) : sparkles = citySparkles(stage);

  final List<CitySparkle> sparkles;

  /// How many times the state was worked out (once per bucket that was asked for).
  int recomputes = 0;

  int _bucket = -1;
  CitySparkleFrame _frame = const CitySparkleFrame([]);

  /// The state at time [t] seconds.
  CitySparkleFrame at(double t) {
    final bucket = (t * _bucketsPerSecond).floor();
    if (bucket != _bucket) {
      _bucket = bucket;
      recomputes++;
      _frame = CitySparkleFrame([
        for (final s in sparkles) cityLightsAtPeak || (bucket + s.phase) % _phases < 2 ? _brightAlpha : _dimAlpha,
      ]);
    }
    return _frame;
  }
}

ui.Image? _spriteImage;

/// The star and halo sprite, built once.
ui.Image _sprite() {
  final cached = _spriteImage;
  if (cached != null) return cached;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder, const ui.Rect.fromLTWH(0, 0, _cell * 2, _cell));
  final star = ui.Path();
  for (var k = 0; k < 8; k++) {
    final radius = k.isEven ? _cell / 2 : 2.5;
    final angle = k * math.pi / 4 - math.pi / 2;
    final p = ui.Offset(_cell / 2 + radius * math.cos(angle), _cell / 2 + radius * math.sin(angle));
    if (k == 0) {
      star.moveTo(p.dx, p.dy);
    } else {
      star.lineTo(p.dx, p.dy);
    }
  }
  star.close();
  canvas.drawPath(star, ui.Paint()..color = const ui.Color(0xFFFFFFFF));
  const centre = ui.Offset(_cell * 1.5, _cell / 2);
  canvas.drawCircle(
    centre,
    _cell / 2,
    ui.Paint()..shader = ui.Gradient.radial(centre, _cell / 2, const [ui.Color(0xFFFFFFFF), ui.Color(0x00FFFFFF)]),
  );
  final image = recorder.endRecording().toImageSync((_cell * 2).toInt(), _cell.toInt());
  _spriteImage = image;
  return image;
}

/// Paints the sparkles of [field] at time [t] with one drawAtlas call: stars by day; at night a halo under each star.
void paintCitySparkles(
  ui.Canvas canvas,
  CitySparkleField field,
  double t, {
  required bool daylight,
  required double tile,
  bool halo = true,
}) {
  final sparkles = field.sparkles;
  if (sparkles.isEmpty) return;
  final alphas = field.at(t).alphas;
  final starScale = tile * _starTiles / (_cell / 2);
  final haloScale = tile * _haloTiles / (_cell / 2);
  final transforms = <ui.RSTransform>[];
  final rects = <ui.Rect>[];
  final colours = <ui.Color>[];
  for (var i = 0; i < sparkles.length; i++) {
    final s = sparkles[i];
    final alpha = alphas[i];
    if (!daylight && halo) {
      transforms.add(_transform(s.centre, haloScale));
      rects.add(_haloRect);
      colours.add(toyLightClamp(s.halo).withValues(alpha: citySparkleHaloShare * alpha));
    }
    transforms.add(_transform(s.centre, starScale));
    rects.add(_starRect);
    colours.add((daylight ? _starDay : _starNight).withValues(alpha: alpha));
  }
  canvas.drawAtlas(_sprite(), transforms, rects, colours, ui.BlendMode.modulate, null, ui.Paint());
}

ui.RSTransform _transform(ui.Offset centre, double scale) => ui.RSTransform.fromComponents(
  rotation: 0,
  scale: scale,
  anchorX: _cell / 2,
  anchorY: _cell / 2,
  translateX: centre.dx,
  translateY: centre.dy,
);
