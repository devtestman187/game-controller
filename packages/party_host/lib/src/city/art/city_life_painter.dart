/// The living corners of the City Rush map: window lights that warm up and flicker, tiny people carrying
/// lanterns on a short path, chimney smoke, (city_life_lamps.dart) the street lamps beside the built road
/// tiles, and (city_life_plants.dart) the swaying trees and bushes. [lifeFrame] is a pure function of time; [CityLifePainter]
/// paints it on top of the static map and repaints from one [CityLifeClock].
///
/// Everything is small, warm and low in contrast, for a TV seen from the couch. The colors are the map's
/// [CityPalette] with only an alpha on top.
library;

import 'dart:math' as math;
import 'dart:ui' show Canvas, Offset, Paint, Path, Size;

import 'package:flutter/foundation.dart' show ChangeNotifier, ValueListenable, mapEquals;
import 'package:flutter/rendering.dart' show CustomPainter;
import 'package:toy_look/toy_look.dart';

import 'city_grid.dart';
import 'city_layout.dart';
import 'city_life_lamps.dart';
import 'city_life_plants.dart';

/// The look the trees are drawn in when the painter is given none.
final ToyLook _fallbackLook = ToyLook.build(palette: ToyPalette.sunny, tv: true);

/// How often the map clock tells its listeners the time: about 20 Hz.
const cityLifeMinNotifyGap = Duration(milliseconds: 50);

/// How long one puff of chimney smoke takes from the chimney to gone; the smoke repeats at this period.
const cityLifeSmokePeriod = 4.0;

/// The map clock: elapsed seconds, throttled so a listener hears it at most every [cityLifeMinNotifyGap].
/// The map's ticker feeds it with [tick]; the life painter and, later, the characters repaint from it.
class CityLifeClock extends ChangeNotifier implements ValueListenable<double> {
  Duration? _lastNotified;
  double _seconds = 0;

  /// The elapsed time, in seconds, at the last notification.
  @override
  double get value => _seconds;

  /// Offers the ticker's [elapsed] time. It is kept and announced only when [cityLifeMinNotifyGap] has passed
  /// since the last announcement (the first offer is always announced).
  void tick(Duration elapsed) {
    final last = _lastNotified;
    if (last != null && elapsed - last < cityLifeMinNotifyGap) return;
    _lastNotified = elapsed;
    _seconds = elapsed.inMicroseconds / Duration.microsecondsPerSecond;
    notifyListeners();
  }
}

/// One lit window slit: its four corners and middle on the screen, and how warm its light is, 0 (dark) to 1.
typedef CityLifeWindow = ({Offset center, Offset p0, Offset p1, Offset p2, Offset p3, double warmth});

/// A tiny person on the ground, with the glow of their lantern from 0 to 1.
typedef CityLifeWalker = ({Offset pos, double glow});

/// A puff of smoke: where it is, its radius in px and its opacity from 0 to 1.
typedef CityLifePuff = ({Offset pos, double radius, double alpha});

/// What lives in one corner district at one moment.
final class CityDistrictLife {
  /// Creates the life of a district.
  const CityDistrictLife({required this.windows, required this.walkers, required this.puffs});

  /// The lit windows on the district's houses.
  final List<CityLifeWindow> windows;

  /// One or two people with lanterns.
  final List<CityLifeWalker> walkers;

  /// The smoke over the chimney.
  final List<CityLifePuff> puffs;

  @override
  bool operator ==(Object other) =>
      other is CityDistrictLife &&
      _same(windows, other.windows) &&
      _same(walkers, other.walkers) &&
      _same(puffs, other.puffs);

  @override
  int get hashCode => Object.hash(Object.hashAll(windows), Object.hashAll(walkers), Object.hashAll(puffs));
}

bool _same<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// The life of the four corner districts at one moment, by corner id.
final class CityLifeFrame {
  /// Creates a frame.
  const CityLifeFrame(this.districts);

  /// Each corner's life.
  final Map<String, CityDistrictLife> districts;

  @override
  bool operator ==(Object other) =>
      other is CityLifeFrame &&
      districts.length == other.districts.length &&
      districts.entries.every((e) => other.districts[e.key] == e.value);

  @override
  int get hashCode => Object.hashAllUnordered(districts.entries.map((e) => Object.hash(e.key, e.value)));
}

// The houses as the static map draws them (city_props.dart): height in tile widths, back to front, and where
// each sits in the 2x2 block. Kept in step by eye: a window here is a glow over a gold slit there.
const _houseHeightsTw = [0.5, 0.38, 0.62, 0.5];
const _houseScale = 0.6;
const _houseOffsets = [(dx: 0, dy: 0), (dx: 1, dy: 0), (dx: 0, dy: 1), (dx: 1, dy: 1)];
const _slitCentres = [0.3, 0.7];
const _slitHalfWidth = 0.08;
const _slitBottomShare = 0.35;
const _slitTopShare = 0.65;

/// Windows light one after another: each starts between 1 and 5 s in and takes 3 s to warm.
const _warmStartBase = 1.0;
const _warmStartSpread = 4.0;
const _warmRampSeconds = 3.0;

/// The flicker: the light swings between 0.56 and 1 of its warmth, once every 5 to 8 s.
const _flickerDepth = 0.22;
const _flickerBase = 0.78;
const _flickerPeriodBase = 5.0;
const _flickerPeriodSpread = 3.0;

/// The walkers: a to-and-fro walk of this many seconds, along the block's front edges, inset from them.
const _walkPeriod = 36.0;
const _walkNear = 0.15;
const _walkFar = 1.85;

/// The chimney sits on the roof of the house at index [_chimneyHouse], this far into its tile.
const _chimneyHouse = 2;
const _chimneyInset = 0.3;
const _puffCount = 3;
const _puffRiseTiles = 0.55;
const _puffSwayTiles = 0.05;
const _puffMinRadiusTiles = 0.04;
const _puffGrowRadiusTiles = 0.07;
const _puffMaxAlpha = 0.3;

const _golden = 0.6180339887498949;

double _fract(double x) => x - x.floorToDouble();

double _clamp01(double x) => x < 0 ? 0 : (x > 1 ? 1 : x);

/// The life of the four corner districts at [t] seconds on [layout]'s stage. A pure function: the same time
/// and layout always give the same frame, and the smoke repeats every [cityLifeSmokePeriod].
CityLifeFrame lifeFrame(double t, CityLayout layout) {
  final stage = layout.stage;
  final result = <String, CityDistrictLife>{};
  var index = 0;
  for (final entry in cityDistrictBlocks.entries) {
    final block = entry.value;
    final seed = index * 8;
    final windows = <CityLifeWindow>[];
    for (var h = 0; h < _houseOffsets.length; h++) {
      final gx = (block.gx + _houseOffsets[h].dx).toDouble();
      final gy = (block.gy + _houseOffsets[h].dy).toDouble();
      final height = _houseHeightsTw[h] * _houseScale;
      for (var s = 0; s < _slitCentres.length; s++) {
        final phase = _fract((seed + h * 2 + s + 1) * _golden);
        Offset on(double u, double up) => stage.project(gx + 1, gy + u, height * up);
        final (u0, u1) = (_slitCentres[s] - _slitHalfWidth, _slitCentres[s] + _slitHalfWidth);
        final ramp = _clamp01((t - (_warmStartBase + _warmStartSpread * phase)) / _warmRampSeconds);
        final period = _flickerPeriodBase + _flickerPeriodSpread * _fract(phase * 7);
        final flicker = _flickerBase + _flickerDepth * math.sin(2 * math.pi * (t / period + phase));
        windows.add((
          center: on(_slitCentres[s], (_slitBottomShare + _slitTopShare) / 2),
          p0: on(u0, _slitBottomShare),
          p1: on(u1, _slitBottomShare),
          p2: on(u1, _slitTopShare),
          p3: on(u0, _slitTopShare),
          warmth: _clamp01(ramp * flicker),
        ));
      }
    }
    // One walker in the districts at even index, two in the others, on the right and front edges.
    final walkers = <CityLifeWalker>[];
    for (var w = 0; w < (index.isEven ? 1 : 2); w++) {
      final phase = _fract((seed + 5 + w) * _golden);
      final s = _fract(t / _walkPeriod + phase);
      final to = s < 0.5 ? 2 * s : 2 - 2 * s;
      final u = to * to * (3 - 2 * to);
      final along = _walkNear + (_walkFar - _walkNear) * u;
      final ground = w == 0
          ? stage.project(block.gx + _walkFar, block.gy + along)
          : stage.project(block.gx + along, block.gy + _walkFar);
      walkers.add((pos: ground, glow: 0.7 + 0.3 * math.sin(t * 2.1 + phase * 2 * math.pi)));
    }
    final house = (gx: block.gx + _houseOffsets[_chimneyHouse].dx, gy: block.gy + _houseOffsets[_chimneyHouse].dy);
    final roof = _houseHeightsTw[_chimneyHouse] * _houseScale;
    final chimney = stage.project(house.gx + _chimneyInset, house.gy + _chimneyInset, roof);
    final sway = _fract((seed + 3) * _golden) * 2 * math.pi;
    final tile = layout.tileSize;
    final puffs = <CityLifePuff>[
      for (var k = 0; k < _puffCount; k++)
        () {
          final age = _fract(t / cityLifeSmokePeriod + k / _puffCount);
          final drift = math.sin(age * 2 * math.pi + sway + k) * _puffSwayTiles * tile * age;
          return (
            pos: chimney + Offset(drift, -age * _puffRiseTiles * tile),
            radius: (_puffMinRadiusTiles + _puffGrowRadiusTiles * age) * tile,
            alpha: _puffMaxAlpha * (1 - age) * _clamp01(age * 8),
          );
        }(),
    ];
    result[entry.key] = CityDistrictLife(windows: windows, walkers: walkers, puffs: puffs);
    index++;
  }
  return CityLifeFrame(result);
}

/// Paints the map's life at the time [clock] says, over the static map, on the same [layout]: the street lamps
/// ([cityLampFrame], lit by [built]) and [lifeFrame]. With no [clock] (the life switch off, or reduced motion) it
/// paints one still frame at t = 0: lamps lit from the built counts with no flare or flicker, nothing moving.
class CityLifePainter extends CustomPainter {
  /// Creates a painter that repaints each time [clock] notifies, or never when [clock] is null. [built] is each
  /// road's drawn built count ([cityLampBuilt]); [litSince] is the clock time each lamp turned lit, by [cityLampKey].
  CityLifePainter({required this.layout, this.clock, this.built = const {}, this.litSince = const {}, this.look})
    : super(repaint: clock);

  /// The geometry the static map was drawn with.
  final CityLayout layout;

  /// The look the trees are drawn in (their ink); null draws them in the sunny TV look.
  final ToyLook? look;

  /// The map clock; its value is the time in seconds. Null paints the still frame at t = 0.
  final CityLifeClock? clock;

  /// The built tile count of each road: tile i is built, and its lamp lit, when i is below the count.
  final Map<String, int> built;

  /// The clock time at which each lamp turned lit after the map appeared, by [cityLampKey]; a lamp with no entry
  /// shows no flare.
  final Map<String, double> litSince;

  @override
  void paint(Canvas canvas, Size size) {
    final t = clock?.value ?? 0.0;
    // The trees and bushes first, back to front, so the lamps and the rest of the life stay above them.
    paintCityPlants(canvas, layout, look ?? _fallbackLook, cityPlantFrame(t, layout));
    paintCityLamps(canvas, layout, cityLampFrame(t, layout, built, litSince));
    final frame = lifeFrame(t, layout);
    final tile = layout.tileSize;
    for (final life in frame.districts.values) {
      for (final window in life.windows) {
        final light = cityMix(CityPalette.warn, CityPalette.paper, window.warmth * 0.5);
        canvas.drawCircle(window.center, tile * 0.06, Paint()..color = light.withValues(alpha: 0.1 * window.warmth));
        final path = Path()..addPolygon([window.p0, window.p1, window.p2, window.p3], true);
        canvas.drawPath(path, Paint()..color = light.withValues(alpha: 0.6 * window.warmth));
      }
      for (final walker in life.walkers) {
        final lantern = walker.pos + Offset(tile * 0.035, -tile * 0.05);
        canvas.drawCircle(
          lantern,
          tile * 0.07,
          Paint()..color = CityPalette.gold.withValues(alpha: 0.18 * walker.glow),
        );
        canvas.drawCircle(lantern, tile * 0.02, Paint()..color = CityPalette.gold.withValues(alpha: 0.8 * walker.glow));
        canvas.drawCircle(
          walker.pos + Offset(0, -tile * 0.035),
          tile * 0.026,
          Paint()..color = CityPalette.ink.withValues(alpha: 0.75),
        );
      }
      for (final puff in life.puffs) {
        canvas.drawCircle(puff.pos, puff.radius, Paint()..color = CityPalette.paper.withValues(alpha: puff.alpha));
      }
    }
  }

  @override
  bool shouldRepaint(CityLifePainter oldDelegate) =>
      oldDelegate.layout != layout ||
      oldDelegate.look != look ||
      oldDelegate.clock != clock ||
      !mapEquals(oldDelegate.built, built) ||
      !mapEquals(oldDelegate.litSince, litSince);
}
