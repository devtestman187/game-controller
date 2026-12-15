/// The City Rush board drawn in the toy look (M17 map2a): the backdrop and its glow, the slab, the
/// districts, the trees and the Center Plaza, as a 2.5D sticker map. The board never changes during a night, so the
/// whole layer is drawn once per size into an image ([CityStaticCache]) and later frames only
/// copy that image.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:connection/connection.dart' show LogSink;
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:toy_look/toy_look.dart';

import '../board.dart';
import 'city_big_trees.dart';
import 'city_grid.dart';
import 'city_house_sprites.dart';
import 'city_layout.dart';
import 'city_life_plants.dart' show cityStaticTreeCells;
import 'city_pond.dart';
import 'city_prop_layer.dart';
import 'city_prop_sprites.dart';
import 'city_props.dart';
import 'city_tiles.dart';
import 'city_v7_ground.dart';

/// How far the backdrop's glow reaches, as a share of the stage's half diagonal: it fades out there, as a
/// CSS radial gradient does at 62% of its farthest corner.
const _glowRadiusShare = 0.62;

/// How deep the board's slab is in design units: the 8.4 units that make the flat board read as a slab.
const _boardDepthUnits = 8.4;

/// The ink outline of the board's slab, in design units.
const _boardOutlineUnits = 1.4;

/// How much darker the board's left and right faces are than its top, as a share toward black.
const _leftFaceDarkenShare = 0.30;
const _rightFaceDarkenShare = 0.46;

/// The longest side the cached map image may have, in physical px. An RGBA image of 4096x2304 is about
/// 38 MB, which bounds the memory a 4K TV or a DPR-3 tablet can ask for; 1920x1080 at ratio 1 (1920) or 2 (3840) stays
/// under it, so only the biggest screens are scaled down.
const cityMaxImageSidePx = 4096.0;

/// The day grass (map redesign 4d1): a fresh green, #5CCB5F, and a dark square whose gap to it is 25% of the old
/// checker's (old squares #7ACB5A and #63B94A), so the checker barely shows by day. Night keeps [CityPalette].
const _grassLightDay = Color(0xFF5CCB5F);
const _grassDarkDay = Color(0xFF56C65B);

/// The smallest pixel ratio the cache works with, so a zero or negative ratio never builds an empty image.
const _minPixelRatio = 0.01;

/// How far above a whole number a pixel size may be before it is rounded up: it absorbs the floating point
/// error of a size scaled to the cap, which would otherwise ask for one pixel more than the cap.
const _pixelRoundingSlackPx = 1e-6;

/// Draws one frame of the board, and the cached static layer behind it.
final class CityPainter extends CustomPainter {
  /// Paints [board] as [layout] places it, in [look]'s colours and shader. [cache] holds the
  /// finished static layer, built at [pixelRatio]; the painter repaints when it finishes a build.
  CityPainter({
    required this.layout,
    required this.board,
    required this.look,
    required this.cache,
    this.pixelRatio = 1.0,
    this.daylight = false,
    this.treesInLife = false,
    this.houseSprites,
    this.propSprites,
    this.nightMix,
    this.newLook = false,
  }) : super(repaint: cache);

  /// The prop images (lamps and posts): with [newLook] on and these loaded, the still layer draws them among the houses and the
  /// Plaza. Null (the default), or [newLook] off, draws none.
  final CityPropSprites? propSprites;

  /// How far the props have crossed from their day image (0) to their night image (1). Null follows [daylight].
  final double? nightMix;

  /// The New look switch: the ground is the v7 grass and the Plaza the v7 stone. Plain code, so it does not wait for
  /// [houseSprites] to load. Off (the default) draws the ground and Plaza as before the switch existed.
  final bool newLook;

  /// Pre-rendered house images drawn instead of the painted houses (the day set by day, the night set at night); null
  /// (the default) keeps the painter.
  final CityHouseSprites? houseSprites;

  /// Whether the life layer draws the big trees' canopies ([CityBigTreeSprites], map motion mo2): the static layer then
  /// keeps only their shadows and trunks. Off draws whole trees, for a static map painted on its own.
  final bool treesInLife;

  /// Whether the ground is the sunny palette ([CityDayPalette]): a sky backdrop and a green checker. Off is the night board.
  final bool daylight;

  /// Where everything sits.
  final CityLayout layout;

  /// The board this layer is for: the districts come from the fixed block table, so it only decides when a
  /// changed board repaints.
  final Board board;

  /// The colours, outline width and shader to draw in; no shader means the Canvas fallback.
  final ToyLook look;

  /// The image of the static layer, built on the first paint of a size.
  final CityStaticCache cache;

  /// Physical px per frame px the image is built at: the frame scale times the device's pixel ratio, so the
  /// copy stays sharp on a screen that shows a frame px as more than one device px.
  final double pixelRatio;

  /// Draws the board. The layout must have been built for the paint [size]: a layout for another
  /// size would misplace every tile, so that is refused rather than drawn wrong.
  @override
  void paint(Canvas canvas, Size size) {
    assert(size == layout.size, 'The layout is for ${layout.size}, but the paint size is $size');
    final image = cache.imageFor(layout.size, pixelRatio: pixelRatio, key: _cacheKey);
    if (image != null) {
      final source = Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
      // Medium quality: the image is drawn at a different scale when the cap or a fractional frame
      // scale makes it not match the paint size, and nearest-neighbour would show stair-steps.
      canvas.drawImageRect(image, source, Offset.zero & layout.size, Paint()..filterQuality = FilterQuality.medium);
      return;
    }
    // The first frame of a size has no image yet: draw the layer directly, once, and ask for
    // the image so the next frames don't.
    paintStatic(canvas);
    cache.request(layout.size, paintStatic, pixelRatio: pixelRatio, key: _cacheKey);
  }

  /// What the static layer is drawn from besides its size: the look's colours and the daylight ground. The
  /// board is left out on purpose: the layer draws the fixed block table, nothing of the board itself.
  Object get _cacheKey => newLook
      ? (look, daylight, treesInLife, houseSprites, newLook, propSprites, nightMix)
      : (look, daylight, treesInLife, houseSprites);

  /// Draws every static part of the board straight onto [canvas]: what the cache renders once.
  void paintStatic(Canvas canvas) {
    final stage = layout.stage;
    _paintBackdrop(canvas, stage);
    _paintBoard(canvas, stage);
    final districts = cityDistrictBlocks.entries.toList()
      ..sort((a, b) => (a.value.gx + a.value.gy).compareTo(b.value.gx + b.value.gy));
    final props = newLook ? propSprites : null;
    // With props the houses wait: they are drawn among the lamps, back to front. What stands in front of the Plaza's middle
    // (and the posts on the slab) is drawn after the Plaza and the pond, which would cover it.
    final items = props == null
        ? const <CityStillItem>[]
        : cityStillOrder(
            cityStillItems(
              stage,
              look,
              props,
              daylight: daylight,
              nightMix: nightMix ?? (daylight ? 0.0 : 1.0),
              houseSprites: houseSprites,
            ),
          );
    for (final district in districts) {
      paintCityDistrict(
        canvas,
        stage,
        district.key,
        look,
        daylight: daylight,
        houseSprites: houseSprites,
        houses: props == null,
      );
    }
    // The beds and the pond lie on the ground, under every prop and house.
    if (props != null) paintCityGroundProps(canvas, stage, props, nightMix: nightMix ?? (daylight ? 0.0 : 1.0));
    for (final item in items) {
      if (!item.afterPlaza) item.paint(canvas);
    }
    // The swaying trees are in the life layer; only a tree the Plaza was painted over stays here.
    // Batch 3A: with the props loaded, the old trees, the code fountain, the pond and the big-tree grounds are off.
    if (props == null) {
      for (final cell in cityStaticTreeCells()) {
        paintCityTree(canvas, stage, cell, look);
      }
    }
    paintCityPlaza(canvas, stage, look, newLook: newLook, daylight: daylight, fountain: props == null);
    if (props == null) paintCityPond(canvas, stage, look, daylight: daylight);
    for (final item in items) {
      if (item.afterPlaza) item.paint(canvas);
    }
    if (treesInLife) {
      if (props == null) paintCityBigTreeGrounds(canvas, stage, look, daylight: daylight);
    } else {
      paintCityBigTrees(canvas, stage, look, daylight: daylight);
    }
  }

  /// Fills the whole [canvas] with the backdrop, then the glow over the stage only, so the spare bands stay
  /// backdrop: a radial gradient from the glow at the stage's centre to the backdrop at [_glowRadiusShare].
  void _paintBackdrop(Canvas canvas, CityStage stage) {
    final backdrop = daylight ? CityDayPalette.backdrop : CityPalette.backdrop;
    final glowColour = daylight ? CityDayPalette.backdropGlow : CityPalette.backdropGlow;
    canvas.drawRect(Offset.zero & layout.size, Paint()..color = backdrop);
    final rect = stage.rect;
    final halfDiagonal = math.sqrt(rect.width * rect.width + rect.height * rect.height) / 2;
    final radius = halfDiagonal * _glowRadiusShare;
    final glow = ui.Gradient.radial(rect.center, radius, [glowColour, backdrop]);
    canvas.drawRect(rect, Paint()..shader = glow);
  }

  /// Draws the board's slab: the two side faces hanging from its bottom edges, then the top as a checker of
  /// board and tray tiles by the parity of gx + gy, outlined in ink.
  void _paintBoard(Canvas canvas, CityStage stage) {
    final boardColour = newLook
        ? cityV7BoardEdgeBase(daylight: daylight)
        : daylight
        ? _grassLightDay
        : CityPalette.board;
    final trayColour = daylight ? _grassDarkDay : CityPalette.tray;
    final depthTiles = _boardDepthUnits / cityTileUnits;
    final upper = _boardCorners(stage, 0);
    final lower = _boardCorners(stage, -depthTiles);
    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _boardOutlineUnits * stage.unit
      ..strokeJoin = StrokeJoin.round
      ..color = look.colors.ink;
    _fillOutlined(
      canvas,
      Path()..addPolygon([upper[3], upper[2], lower[2], lower[3]], true),
      cityDarken(boardColour, _leftFaceDarkenShare),
      ink,
    );
    _fillOutlined(
      canvas,
      Path()..addPolygon([upper[2], upper[1], lower[1], lower[2]], true),
      cityDarken(boardColour, _rightFaceDarkenShare),
      ink,
    );
    if (newLook) {
      paintCityV7Ground(canvas, stage, daylight: daylight);
    } else {
      final boardTiles = Path();
      final trayTiles = Path();
      for (var gx = 0; gx < cityGridSide; gx++) {
        for (var gy = 0; gy < cityGridSide; gy++) {
          final tiles = (gx + gy).isEven ? boardTiles : trayTiles;
          tiles.addPolygon(stage.diamond((gx: gx, gy: gy)), true);
        }
      }
      canvas.drawPath(boardTiles, Paint()..color = boardColour);
      canvas.drawPath(trayTiles, Paint()..color = trayColour);
    }
    canvas.drawPath(Path()..addPolygon(upper, true), ink);
  }

  /// The board's four corners raised [heightTiles] (negative lowers them), from the top corner clockwise:
  /// top, right, bottom, left.
  List<Offset> _boardCorners(CityStage stage, double heightTiles) {
    final last = cityGridSide.toDouble();
    return [
      stage.project(0, 0, heightTiles),
      stage.project(last, 0, heightTiles),
      stage.project(last, last, heightTiles),
      stage.project(0, last, heightTiles),
    ];
  }

  /// Fills [path] with [colour] and then outlines it with [outline].
  void _fillOutlined(Canvas canvas, Path path, Color colour, Paint outline) {
    canvas.drawPath(path, Paint()..color = colour);
    canvas.drawPath(path, outline);
  }

  @override
  bool shouldRepaint(CityPainter oldDelegate) =>
      oldDelegate.layout != layout ||
      oldDelegate.board != board ||
      oldDelegate.look != look ||
      oldDelegate.cache != cache ||
      oldDelegate.pixelRatio != pixelRatio ||
      oldDelegate.daylight != daylight ||
      oldDelegate.treesInLife != treesInLife ||
      oldDelegate.newLook != newLook ||
      oldDelegate.nightMix != nightMix ||
      !identical(oldDelegate.propSprites, propSprites) ||
      !identical(oldDelegate.houseSprites, houseSprites);
}

/// Renders the board's static layer once per size into a [ui.Image] and keeps it.
///
/// The image comes from a [ui.PictureRecorder]; the [ui.Picture] is disposed as soon as it is
/// rendered, never kept. A new size or pixel ratio builds a new image and drops the old one.
class CityStaticCache extends ChangeNotifier {
  /// A cache that reports a failed build to [log], when given.
  CityStaticCache({LogSink? log}) : _log = log ?? ((_) {});

  final LogSink _log;
  ui.Image? _image;
  Size? _imageSize;
  double? _imageRatio;
  Object? _imageKey;
  Size? _wantedSize;
  double? _wantedRatio;
  Object? _wantedKey;
  int _buildCount = 0;
  bool _isDisposed = false;

  /// How many times the static layer has been drawn into an image: one per size, for tests.
  int get buildCount => _buildCount;

  /// The pixel ratio an image of [size] is really built at: [ratio], lowered so that neither side passes
  /// [cityMaxImageSidePx]. Two ratios the cap lowers to the same value share one image.
  static double effectiveRatio(Size size, double ratio) {
    final wanted = math.max(ratio, _minPixelRatio);
    final longSide = math.max(size.width, size.height);
    return longSide <= 0 ? wanted : math.min(wanted, cityMaxImageSidePx / longSide);
  }

  static int _pixels(double side, double ratio) =>
      math.min((side * ratio - _pixelRoundingSlackPx).ceil(), cityMaxImageSidePx.toInt());

  /// The cached image when it was built for [size] at [pixelRatio] (after the cap) and the same [key], else null.
  /// The [key] stands for what else the image shows (the look and the daylight flag); equal keys share an image.
  /// No [key] asks for the image whatever it shows, as a test that only waits for a build does.
  ui.Image? imageFor(Size size, {double pixelRatio = 1.0, Object? key}) =>
      _imageSize == size && _imageRatio == effectiveRatio(size, pixelRatio) && (key == null || _imageKey == key)
      ? _image
      : null;

  /// Builds the image for [size] at [pixelRatio] and [key] unless it is built or already being built. The build
  /// is started here and finishes later; [addListener] callbacks run when it has.
  void request(Size size, void Function(Canvas canvas) draw, {double pixelRatio = 1.0, Object? key}) {
    final ratio = effectiveRatio(size, pixelRatio);
    if ((_imageSize == size && _imageRatio == ratio && _imageKey == key) ||
        (_wantedSize == size && _wantedRatio == ratio && _wantedKey == key)) {
      return;
    }
    unawaited(build(size, draw, pixelRatio: pixelRatio, key: key));
  }

  /// Draws [draw] into a new image of [size] x [pixelRatio] physical px and keeps it, replacing the one
  /// before. A build that a later size or ratio has overtaken is thrown away. Completes when the image is
  /// kept, or when the build failed: the failure is logged, no image is kept and a later [request] retries.
  Future<void> build(Size size, void Function(Canvas canvas) draw, {double pixelRatio = 1.0, Object? key}) async {
    final ratio = effectiveRatio(size, pixelRatio);
    _wantedSize = size;
    _wantedRatio = ratio;
    _wantedKey = key;
    _buildCount++;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(ratio);
    draw(canvas);
    final picture = recorder.endRecording();
    final ui.Image image;
    try {
      image = await picture.toImage(_pixels(size.width, ratio), _pixels(size.height, ratio));
    } on Object catch (error) {
      // The engine can refuse an image (empty or too big a size); the board stays drawn directly.
      _log('City map image for $size failed: $error');
      if (_wantedSize == size && _wantedRatio == ratio && _wantedKey == key) _wantedSize = null;
      return;
    } finally {
      picture.dispose();
    }
    if (_isDisposed || _wantedSize != size || _wantedRatio != ratio || _wantedKey != key) {
      image.dispose();
      return;
    }
    _image?.dispose();
    _image = image;
    _imageSize = size;
    _imageRatio = ratio;
    _imageKey = key;
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _image?.dispose();
    _image = null;
    super.dispose();
  }
}
