/// The City Rush board as a widget (M17 map2b): the cached static map with the moving layer over
/// it, fitted to whatever room it is given, from a phone to a TV. It only draws the snapshot.
library;

import 'dart:async' show unawaited;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart' show Ticker;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderContainer, ProviderScope;
import 'package:toy_look/toy_look.dart';

import '../../look_providers.dart' show lookSettingsProvider;
import '../../providers.dart' show cityLifeProvider;
import '../../ui/host_frame.dart';
import '../../ui/opening_scrim.dart' show OpeningScrimPainter;
import '../board.dart';
import '../rules.dart';
import 'city_big_trees.dart' show CityBigTreeSprites;
import 'city_blocker_bake.dart';
import 'city_built_layer.dart';
import 'city_dusk_cutout.dart';
import 'city_glow_field.dart';
import 'city_grid.dart';
import 'city_house_sprites.dart';
import 'city_house_sprites_provider.dart';
import 'city_layout.dart';
import 'city_life_lamps.dart';
import 'city_life_painter.dart';
import 'city_opening_layer.dart';
import 'city_overlay_painter.dart';
import 'city_paint_spec.dart';
import 'city_painter.dart';
import 'city_pawn_sprites.dart' show CityPawnSprites;
import 'city_plan.dart';
import 'city_prop_sprites.dart' show CityPropSprites;
import 'city_road_patterns.dart';
import 'city_road_theme.dart';
import 'city_scene.dart';
import 'city_slot_map.dart' show CitySlotOf, citySeatSlots;
import 'city_sprite_follow.dart';
import 'city_sprite_target.dart' show citySpritePawnTargetPx, citySpriteTargetPx;
import 'city_structures_paint.dart' show CityStructureMark;
import 'city_token_glide.dart';

/// The smallest a token's head may be across, in real dp (device logical px): a thumb-sized mark that
/// stays readable on a phone where eight players crowd the board. The view converts it to frame px with
/// the frame scale; outside a HostFrame the scale is 1.
const cityMinTokenDiameterDp = 24.0;

/// How wide one tile is in stage units: what the stage's unit scales to a tile's width on screen.
const cityTileDesignUnits = 120.0;

/// The dusk tint's key and color: navy at half opacity, dark enough to read as evening, light enough to keep the map.
const cityDuskTintKey = ValueKey<String>('city-dusk-tint');
const cityDuskTint = ToyLight.nightTint;

/// A tile narrower than this, in physical px, means the phone host: the TV is 120 px wide, a tablet 80 and
/// a phone 40, and only the phone has no room for the four district names.
const cityPhoneTileMaxPx = 60.0;

/// Draws [snapshot] on the room it is given: the board, road tiles, characters and the Bolts strip. The
/// parent must give it a bounded width and height.
class CityMapView extends StatefulWidget {
  /// Creates a view of [snapshot].
  const CityMapView({
    required this.snapshot,
    this.colorOf,
    this.slotOf,
    this.opening,
    this.camera,
    this.plan,
    this.dusk = false,
    this.lampLit,
    this.daylight = false,
    this.showNames = true,
    this.tokenRise = const {},
    this.tokenGlide,
    this.spotlight,
    @visibleForTesting this.lights = true,
    @visibleForTesting this.builtLayerRaster,
    @visibleForTesting this.blockerRaster,
    super.key,
  });

  /// Whether the night lights are on (a test switch): off draws no pools and no halos; the lamp heads stay.
  final bool lights;

  /// Stands in for the real rasterizer of the baked day sun blockers, so a test can order the bakes. Null in the app.
  final BuiltLayerRaster? blockerRaster;

  /// Stands in for the real rasterizer of the baked built layer, so a test can count the bakes. Null in the app.
  final BuiltLayerRaster? builtLayerRaster;

  /// The tiles a night scrim leaves lit (polish C2): the map is dimmed everywhere else, under the tokens, tags and lit
  /// roads, which stay at full brightness. Null draws no scrim.
  final Set<CityCell>? spotlight;

  /// Tokens gliding from the tiles they stood on to their own (the opening's start from the map lobby). Null leaves
  /// every token on its tile.
  final CityTokenGlide? tokenGlide;

  /// How high above its tile each token's character is drawn, by player id, in head radii; a player not listed stands on
  /// the tile. Empty draws the map as it is.
  final Map<String, double> tokenRise;

  /// Whether the ground is the sunny palette: sky-blue backdrop, green grass, light grey roads, window lights off.
  /// Off draws the night map as it is.
  final bool daylight;

  /// Whether the district and Center Plaza name pills are drawn. Off draws the map without names.
  final bool showNames;

  /// Whether a navy dusk tint lies over the static map, under the lamps, windows and the rest of the life. Off draws the
  /// map as it is.
  final bool dusk;

  /// How lit each street lamp is (0 to 1, fractions dim), in place of the built-count rule. The flare still plays when
  /// a lamp goes from 0 to lit. Null keeps the rule.
  final CityLampLit? lampLit;

  /// What to draw.
  final CitySnapshot snapshot;

  /// The color each player chose, by player id. Without it, or for a player it answers null for, a character,
  /// stud and strip card take the color of their seat.
  final CityColorOf? colorOf;

  /// The character colour slot (1 to 6) each player chose, by player id; a road takes the slot of its seat when this
  /// is null or answers null for its player. It picks the pattern and colors of the road's built tiles.
  final CitySlotOf? slotOf;

  /// What the opening draws over the map: name tags, landing rings, lit roads. Null is the map as it is.
  final CityOpeningMarks? opening;

  /// Where the stage sits on the screen. Null fits the whole board to the room, as the TV and the host phone draw it.
  final CityCamera? camera;

  /// The tiles the phone has planned. Null draws none.
  final CityPlan? plan;

  @override
  State<CityMapView> createState() => _CityMapViewState();
}

class _CityMapViewState extends State<CityMapView> with TickerProviderStateMixin {
  /// The map clock, present only while the corners live: [cityLifeProvider] is on and the system does not ask
  /// for less animation. It and its ticker go together.
  CityLifeClock? _clock;
  Ticker? _ticker;

  /// The house images while they are loaded (see [_followHouseSprites]); the painted houses are drawn without them.
  /// Each follows one member of its family: this view's time of day at the device's decode size. At dusk the old member is
  /// held until the new one has landed (see [CitySpriteFollow]).
  late final _houses = CitySpriteFollow<CityHouseSprites>(
    onChange: _spritesChanged,
    standIn: (held, daylight) => held.standingIn(daylight: daylight),
  );
  CityHouseSprites? get _houseSprites => _houses.valueFor(widget.daylight);

  /// The prop images (lamps and posts) while they are loaded, followed like the houses; null otherwise.
  late final _props = CitySpriteFollow<CityPropSprites>(
    onChange: _spritesChanged,
    standIn: (held, daylight) => held.standingIn(daylight: daylight),
  );
  CityPropSprites? get _propSprites => _props.valueFor(widget.daylight);

  /// The Toy Pawn images while they are loaded, followed like the props; null otherwise (the code characters are drawn).
  /// Both sets are held (the pawn eases between them), at the decode size of the token's head.
  late final _pawns = CitySpriteFollow<CityPawnSprites>(onChange: _spritesChanged);
  CityPawnSprites? get _pawnSprites => _pawns.valueFor(widget.daylight);

  /// The decode sizes of this device, measured once: the map's own zoom (the camera) never changes them.
  ({int house, int prop, int pawn})? _spriteTargets;

  void _spritesChanged() {
    if (mounted) setState(() {});
  }

  /// Where each player's token stood at the last snapshot, and the clock time at which a player's token last
  /// moved up a tile (their character cheers for a second). The map is replaced, never changed in place, so the
  /// painter can compare it with the last one.
  Map<String, int> _tiles = {};
  Map<String, double> _happySince = const {};

  /// The scene of the last snapshot, the drawn built count of each road ([cityLampBuilt]), which lamps were lit
  /// at the last snapshot, and the clock time at which a lamp turned lit after the map appeared (its flare starts
  /// then; lamps lit at mount have no entry). Replaced, never changed in place, like [_happySince].
  late CityScene _scene;
  Map<String, int> _built = const {};
  Set<String> _litLamps = const {};
  Map<String, double> _litSince = const {};

  /// The baked pattern fills and edge lines of the built tiles of seated roads: one async image per change of the built
  /// set, the lit lamps, the size, the pixel ratio or the daylight flag. The overlay draws just that image each frame.
  late final CityBuiltLayer _builtLayer = CityBuiltLayer(raster: widget.builtLayerRaster);
  final CityRoadPatterns _patterns = CityRoadPatterns();

  /// The settled day sun blockers baked into one small image (by day only). [_blockerAsked] is what the latest bake was
  /// asked for, [_blockers] the finished bake that is shown, and only while its key is the current one. [_settleAt] is the
  /// clock time the newest lighting-up lamp finishes its flare, when the bake must be looked at again. [_lastCamera] and
  /// [_cameraMoving] keep the blockers live while the camera moves (the map shop eases it).
  late final CityBuiltLayer _blockerLayer = CityBuiltLayer(raster: widget.blockerRaster);
  ({String key, ui.Offset offset, double pixelRatio, Set<String> covered})? _blockerAsked;
  CityBakedBlockers? _blockers;
  double? _settleAt;
  CityCamera? _lastCamera;
  bool _cameraMoving = false;

  void _onBlockersBaked() {
    final asked = _blockerAsked;
    final image = _blockerLayer.image;
    if (!mounted || asked == null || image == null) return;
    final previous = _blockers;
    _blockers = CityBakedBlockers(
      image: image.clone(),
      offset: asked.offset,
      pixelRatio: asked.pixelRatio,
      key: asked.key,
      covered: asked.covered,
    );
    // The painter of this frame still holds the old image: it goes after the next frame.
    if (previous != null) WidgetsBinding.instance.addPostFrameCallback((_) => previous.image.dispose());
    setState(() {});
  }

  /// A lamp that is lit, or that lit more than [cityLampFlareSeconds] ago, is settled; one still in its flare is not.
  bool _settled(CityLampShape lamp, double now) {
    final since = _litSince[cityLampKey(lamp.roadId, lamp.tileIndex)];
    return since == null || now >= since + cityLampFlareSeconds;
  }

  /// The settled blocker lamps of the day board and the key of their bake; null by night or when none is settled.
  ({String key, List<CityLampShape> lamps})? _blockerPlan(CityLayout layout, double pixelRatio) {
    if (!widget.daylight || _propSprites != null) return null;
    final themes = cityRoadThemes(citySeatSlots(widget.snapshot, slotOf: widget.slotOf));
    final now = _clock?.value ?? 0.0;
    final lamps = [
      for (final lamp in cityLampFrame(0, layout, _built, const {}, lampLit: widget.lampLit, themes: themes))
        if (cityLampIsBlocker(lamp) && _settled(lamp, now)) lamp,
    ];
    if (lamps.isEmpty) return null;
    final key = cityBlockerBakeKey(
      lamps: [
        for (final lamp in lamps)
          '${cityLampKey(lamp.roadId, lamp.tileIndex)}:${lamp.theme!.slot}:${lamp.theme!.blocker.name}',
      ],
      cameraHash: layout.camera?.hashCode,
      size: layout.size,
      devicePixelRatio: pixelRatio,
    );
    return (key: key, lamps: lamps);
  }

  void _bakeBlockers(CityLayout layout, double pixelRatio, ({String key, List<CityLampShape> lamps}) plan) {
    final bounds = cityBlockerBounds(layout, plan.lamps);
    if (bounds == null) return;
    // The image starts on a whole device pixel, so drawing it at its offset never resamples.
    final left = (bounds.left * pixelRatio).floorToDouble() / pixelRatio;
    final top = (bounds.top * pixelRatio).floorToDouble() / pixelRatio;
    final origin = ui.Offset(left, top);
    final size = ui.Size(bounds.right - left, bounds.bottom - top);
    _blockerAsked = (
      key: plan.key,
      offset: origin,
      pixelRatio: pixelRatio,
      covered: {for (final lamp in plan.lamps) cityLampKey(lamp.roadId, lamp.tileIndex)},
    );
    unawaited(
      _blockerLayer
          .update(
            key: plan.key,
            size: size,
            devicePixelRatio: pixelRatio,
            record: (canvas) {
              canvas.translate(-origin.dx, -origin.dy);
              for (final lamp in plan.lamps) {
                paintCityBlockerLamp(canvas, layout, lamp);
              }
            },
          )
          // A failed bake leaves the blockers painting live; the layer forgets the key, so the next build tries again.
          .catchError((Object _) {}),
    );
  }

  /// Watches the clock for the moment the newest flaring lamp settles, then rebuilds so it can join the bake.
  void _onClockTick() {
    final at = _settleAt;
    final clock = _clock;
    if (at == null || clock == null || clock.value < at) return;
    _settleAt = null;
    if (mounted) setState(() {});
  }

  /// The ground pools of the lit lamps, one small image that the overlay draws live (it is not part of the built layer's
  /// bake or its key). It is rebuilt only when the lit set (or a lamp's hue) changes. [_glowShown] is our own handle of
  /// the field's image (the field disposes its image when a newer one lands, while the painter of the frame may still
  /// hold it); [_glowOn] is whether the lit set has any pool to draw now.
  final GlowFieldImage _glow = GlowFieldImage();
  ui.Image? _glowShown;
  bool _glowOn = false;

  /// How many times the glow field was recomputed (a lit-set change each).
  @visibleForTesting
  int get glowRebuildCount => _glow.rebuildCount;

  /// The [glowRebuildCount] when the glow image was last installed.
  int _glowInstalledAt = 0;

  /// True when the newest glow rebuild that was started has landed its image (or none was started).
  @visibleForTesting
  bool get glowBakeFinished => _glowInstalledAt == _glow.rebuildCount;

  /// The crossfade from the previous baked image to the new one: 0 to 1 over [_crossfadeDuration]. [_shown] is our own
  /// handle of the image the layer shows now (the layer disposes its image on the next bake); [_fadeFrom] is the
  /// handle of the one before, kept only during the fade.
  late final AnimationController _fade = AnimationController(vsync: this, duration: _crossfadeDuration)
    ..addListener(() {
      if (mounted) setState(() {});
    })
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) _endFade();
    });
  ui.Image? _shown;
  ui.Image? _fadeFrom;
  bool _calm = false;

  void _endFade({bool rebuild = true}) {
    final old = _fadeFrom;
    if (old == null) return;
    _fadeFrom = null;
    // The overlay painter of this frame still holds it: it goes after the next frame.
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    if (rebuild && mounted) setState(() {});
  }

  void _onBaked() {
    if (!mounted) return;
    final image = _builtLayer.image;
    final previous = _shown;
    _shown = image?.clone();
    if (previous != null && !_calm) {
      // The first bake just appears; a later one fades in over the old one.
      final older = _fadeFrom;
      if (older != null) WidgetsBinding.instance.addPostFrameCallback((_) => older.dispose());
      _fadeFrom = previous;
      _fade.forward(from: 0);
    } else {
      if (previous != null) WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
    }
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _builtLayer.onChanged = _onBaked;
    _blockerLayer.onChanged = _onBlockersBaked;
    _glow.onChanged = () {
      final previous = _glowShown;
      _glowShown = _glow.image?.clone();
      // The painter of this frame still holds the old handle: it goes after the next frame.
      if (previous != null) WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
      _glowInstalledAt = _glow.rebuildCount;
      if (mounted) setState(() {});
    };
    _tiles = _tilesOf(widget.snapshot);
    _scene = CityScene.from(widget.snapshot);
    _built = cityLampBuilt(_scene);
    _litLamps = _litLampsOf(_built);
  }

  @override
  void didUpdateWidget(CityMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.daylight != widget.daylight) {
      _followHouseSprites();
      // The static image holds the ground colors: build a new one.
      final old = _cache;
      _cache = CityStaticCache();
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
    final now = _tilesOf(widget.snapshot);
    final clock = _clock;
    if (clock != null) {
      Map<String, double>? cheered;
      for (final MapEntry(key: id, value: tile) in now.entries) {
        final before = _tiles[id];
        if (before != null && tile > before) (cheered ??= {..._happySince})[id] = clock.value;
      }
      if (cheered != null) _happySince = cheered;
    }
    _tiles = now;
    _scene = CityScene.from(widget.snapshot);
    _built = cityLampBuilt(_scene);
    final lit = _litLampsOf(_built);
    if (clock != null) {
      Map<String, double>? flaring;
      for (final key in lit) {
        if (!_litLamps.contains(key)) (flaring ??= {..._litSince})[key] = clock.value;
      }
      if (flaring != null) {
        _litSince = flaring;
        // The lamps in their flare stay live; when the newest one has settled the view looks at the bake again.
        if (widget.daylight) _settleAt = clock.value + cityLampFlareSeconds;
      }
    }
    _litLamps = lit;
  }

  Set<String> _litLampsOf(Map<String, int> built) {
    final override = widget.lampLit;
    return {
      for (final spot in cityLampSpots())
        if (override == null ? (built[spot.roadId] ?? 0) > spot.tileIndex : override(spot.roadId, spot.tileIndex) > 0)
          cityLampKey(spot.roadId, spot.tileIndex),
    };
  }

  Map<String, int> _tilesOf(CitySnapshot snapshot) => {
    for (final token in snapshot.tokens) token.playerId: token.tilePosition,
  };

  /// The four big canopies as images for the life layer, with what they were recorded for. They are rebuilt only when
  /// that changes (the stage's size and placement, the look, daylight, dusk or the pixel ratio), as the static cache is.
  CityBigTreeSprites? _treeSprites;
  Object? _treeSpritesKey;
  int _treeSpriteBuilds = 0;

  /// How many times the canopy images were recorded.
  @visibleForTesting
  int get treeSpriteBuildCount => _treeSpriteBuilds;

  CityBigTreeSprites _spritesFor(CityLayout layout, ToyLook look, double pixelRatio, {required bool newLook}) {
    // The canopies are drawn from the stage alone, so the key is the stage's geometry, not the layout object: a new board
    // object of the same shape makes a new layout and keeps the images. The New look switch is in the key too.
    final stage = layout.stage;
    final w = widget;
    final key = (
      stage.size,
      stage.unit,
      stage.origin,
      stage.hasCamera,
      look,
      w.daylight,
      w.dusk,
      w.lights,
      pixelRatio,
      newLook,
    );
    final kept = _treeSprites;
    if (kept != null && _treeSpritesKey == key) return kept;
    if (kept != null) {
      // The painter that draws the old images is replaced in this build; they go after it.
      WidgetsBinding.instance.addPostFrameCallback((_) => kept.dispose());
    }
    _treeSpriteBuilds++;
    _treeSpritesKey = key;
    return _treeSprites = CityBigTreeSprites.record(
      layout.stage,
      look,
      daylight: widget.daylight,
      pixelRatio: pixelRatio,
      tint: widget.dusk ? cityDuskTint : null,
      glow: widget.lights,
    );
  }

  CityStaticCache _cache = CityStaticCache();
  CityCamera? _cacheCamera;
  CityLayout? _layout;
  Board? _layoutBoard;
  CityRules? _layoutRules;

  /// The static image is for one placement of the stage: a new camera gets a new cache.
  void _keepCacheFor(CityCamera? camera) {
    if (camera == _cacheCamera) return;
    final old = _cache;
    _cache = CityStaticCache();
    _cacheCamera = camera;
    // The painter that listens to the old cache is replaced in this build; the old image goes after it.
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _followHouseSprites();
    // A map outside any ProviderScope (a plain widget test) has no life, as with the provider's default.
    final alive = _lifeSwitchOn(context);
    final calm = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    _calm = calm;
    if (calm && _fadeFrom != null) {
      _fade.stop();
      _endFade(rebuild: false);
    }
    if (alive && !calm && _effectsOn(context)) {
      if (_ticker == null) {
        final clock = CityLifeClock();
        _clock = clock..addListener(_onClockTick);
        _ticker = createTicker(clock.tick)..start();
      }
    } else {
      _stopLife();
    }
  }

  /// Follows the house, prop and pawn sprite members for this view's time of day and the device's decode size, for as
  /// long as this view lives: [_houseSprites] is the loaded set, the old one while a new time of day loads, and null
  /// before the first load, when the load failed, and when the New look switch is off. A map outside any ProviderScope
  /// has none.
  void _followHouseSprites() {
    final ProviderContainer container;
    try {
      container = ProviderScope.containerOf(context, listen: false);
    } on StateError {
      return;
    }
    final view = View.of(context);
    final targets = _spriteTargets ??= () {
      final screen = view.physicalSize / view.devicePixelRatio;
      final ratio = view.devicePixelRatio;
      return (
        house: citySpriteTargetPx(screen: screen, devicePixelRatio: ratio, manifestTilePx: cityHouseManifestTilePx),
        prop: citySpriteTargetPx(screen: screen, devicePixelRatio: ratio, manifestTilePx: cityPropManifestTilePx),
        pawn: citySpritePawnTargetPx(screen: screen, devicePixelRatio: ratio, manifestTilePx: cityPawnManifestTilePx),
      );
    }();
    // The value now is taken without a rebuild: this runs inside a build. A change of time of day moves to the member
    // for it and keeps drawing the old sprites until the new ones land.
    final pawnKey = cityPawnSpriteKey(container, target: targets.pawn);
    _pawns.follow(container, pawnKey, cityPawnSpritesFamily(pawnKey));
    final propKey = cityPropSpriteKey(container, daylight: widget.daylight, target: targets.prop);
    _props.follow(container, propKey, cityPropSpritesFamily(propKey));
    final houseKey = cityHouseSpriteKey(container, daylight: widget.daylight, target: targets.house);
    _houses.follow(container, houseKey, cityHouseSpritesFamily(houseKey));
  }

  /// The New look switch, read without a listen: it changes the sprites, and the build that follows them reads it again.
  bool _newLookOn(BuildContext context) {
    try {
      return ProviderScope.containerOf(context, listen: false).read(lookSettingsProvider).newLook;
    } on StateError {
      return false;
    }
  }

  /// The life switch; the switch is fixed for the life of a scope, so it is read once, not watched.
  bool _lifeSwitchOn(BuildContext context) {
    try {
      return ProviderScope.containerOf(context, listen: false).read(cityLifeProvider);
    } on StateError {
      return false;
    }
  }

  /// The Effects setting (the look's own switch, kept on this device): off, the map stands still like the system's ask.
  bool _effectsOn(BuildContext context) =>
      ProviderScope.containerOf(context, listen: false).read(lookSettingsProvider).effects;

  void _stopLife() {
    _ticker?.dispose();
    _ticker = null;
    _clock?.dispose();
    _clock = null;
    _happySince = const {};
    _litSince = const {};
    _settleAt = null;
  }

  @override
  void dispose() {
    _houses.close();
    _props.close();
    _pawns.close();
    _stopLife();
    _cache.dispose();
    _treeSprites?.dispose();
    _fade.dispose();
    _fadeFrom?.dispose();
    _shown?.dispose();
    _builtLayer.dispose();
    _blockerLayer.dispose();
    _blockers?.image.dispose();
    _glow.dispose();
    _glowShown?.dispose();
    _patterns.clear();
    super.dispose();
  }

  /// Rebakes the built layer when its key changed: the key is the built tiles of seated roads (with their themes), the
  /// stage's placement, the size, the pixel ratio and the daylight flag. The lit lamps are not in it: their glow is drawn
  /// live by the overlay, so lighting a lamp rebuilds the glow field and bakes nothing.
  void _bakeIfNeeded(CityLayout layout, double pixelRatio, {required bool newLook}) {
    final themes = cityRoadThemes(citySeatSlots(widget.snapshot, slotOf: widget.slotOf));
    final roads = [
      for (final road in _scene.roads)
        if (road.isSeated && road.builtTiles > 0 && themes[road.seat] != null) road,
    ];
    // The ground pools of the lit lamps of seated roads, in each road's lamp hue. The field is rebuilt only when this set
    // changes. By day there are no pools, so no lamps.
    // With the New look and the props loaded the v7 pools replace them: every lamp, every plaza post and the plaza glow,
    // all lit at night, a fixed set (the field is built once, not per frame). The overlay draws them above the dusk
    // tint, so the tint never dims them.
    final v7Pools = newLook && _propSprites != null && !widget.daylight && widget.lights;
    final glowLamps = [
      if (v7Pools) ...cityV7GlowLamps(_propSprites!.placements),
      for (final spot
          in widget.daylight || !widget.lights || _propSprites != null ? const <CityLampSpot>[] : cityLampSpots())
        if (_litLamps.contains(cityLampKey(spot.roadId, spot.tileIndex)) && themes[citySeatOf(spot.roadId)] != null)
          GlowLamp(
            gx: spot.gx,
            gy: spot.gy,
            hue: themes[citySeatOf(spot.roadId)]!.lampHex,
            seat: citySeatOf(spot.roadId),
            tileIndex: spot.tileIndex,
          ),
    ];
    // The glow is drawn live by the overlay, so the bake neither waits for it nor carries it. The field's own change
    // rebuilds the view when its new image lands.
    if (glowLamps.isNotEmpty) {
      unawaited(_glow.update(glowLamps, (tx, ty) => cityPaleCells.contains((gx: tx, gy: ty))));
    }
    if (_glowOn != glowLamps.isNotEmpty) setState(() => _glowOn = glowLamps.isNotEmpty);
    final key = cityBuiltLayerKey(
      built: {
        for (final road in roads)
          for (var i = 0; i < road.builtTiles && i < cityRoadTileCount; i++)
            '${road.seat}:$i:${themes[road.seat]!.slot}:${themes[road.seat]!.pattern.name}',
        if (layout.camera != null) 'camera:${layout.camera.hashCode}',
      },
      lit: const {},
      size: layout.size,
      devicePixelRatio: pixelRatio,
      daylight: widget.daylight,
    );
    final shaders = <ui.Shader>[];
    unawaited(
      _builtLayer
          .update(
            key: key,
            size: layout.size,
            devicePixelRatio: pixelRatio,
            record: (canvas) => _recordBuiltTiles(canvas, layout.stage, roads, themes, _patterns, shaders),
          )
          .whenComplete(() {
            for (final shader in shaders) {
              shader.dispose();
            }
          })
          // A failed bake leaves the cream tiles showing; the layer forgets the key, so the next build tries again.
          .catchError((Object _) {}),
    );
  }

  OpeningScrimPainter? _scrim;

  /// The scrim painter for [stage] and [lit], kept while both are the same so its path is built once per beat.
  OpeningScrimPainter _scrimFor(CityStage stage, Set<CityCell> lit) {
    final kept = _scrim;
    if (kept != null &&
        kept.stage.size == stage.size &&
        kept.stage.unit == stage.unit &&
        kept.stage.origin == stage.origin &&
        kept.lit.length == lit.length &&
        kept.lit.containsAll(lit)) {
      return kept;
    }
    return _scrim = OpeningScrimPainter(stage: stage, lit: lit);
  }

  /// The layout for [size], kept while the size, board and rules are the same.
  CityLayout _layoutFor(Size size, CitySnapshot snapshot) {
    final kept = _layout;
    if (kept != null &&
        kept.size == size &&
        kept.camera == widget.camera &&
        identical(_layoutBoard, snapshot.board) &&
        identical(_layoutRules, snapshot.rules)) {
      return kept;
    }
    final layout = CityLayout.compute(size: size, board: snapshot.board, rules: snapshot.rules, camera: widget.camera);
    _layout = layout;
    _layoutBoard = snapshot.board;
    _layoutRules = snapshot.rules;
    return layout;
  }

  /// Each structure with its winner's color: the chosen color, else the seat color of the road their token stands on.
  List<CityStructureMark> _structureMarks(CitySnapshot snapshot) => [
    for (final structure in snapshot.structures)
      (
        structure: structure,
        color:
            widget.colorOf?.call(structure.ownerId) ??
            cityPlayerColour(
              citySeatOf(
                snapshot.tokens.where((token) => token.playerId == structure.ownerId).firstOrNull?.roadId ??
                    cityRoadIds.first,
              ),
            ),
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final snapshot = widget.snapshot;
    final clock = _clock;
    _keepCacheFor(widget.camera);
    // Device dp per frame px; the layout and the painter work in frame px, the thresholds are in dp.
    final scale = HostFrameInfo.maybeOf(context)?.scale ?? 1.0;
    // The frame's MediaQuery says 1.0, so the real device ratio comes from the view itself.
    final pixelRatio = scale * View.of(context).devicePixelRatio;
    final newLook = _newLookOn(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedWidth || !constraints.hasBoundedHeight) {
          throw FlutterError(
            'CityMapView needs a bounded size, but its parent gave it unbounded constraints: $constraints',
          );
        }
        final size = constraints.biggest;
        final layout = _layoutFor(size, snapshot);
        // The camera counts as moving while it differs from the one the last build had (the map shop eases it): the
        // settled blockers stay live then, and the view looks again next frame.
        _cameraMoving = layout.camera != _lastCamera;
        _lastCamera = layout.camera;
        final moving = _cameraMoving;
        final treeSprites = _spritesFor(layout, look, pixelRatio, newLook: newLook);
        final blockerPlan = moving ? null : _blockerPlan(layout, pixelRatio);
        final shownBlockers = _blockers != null && blockerPlan != null && _blockers!.key == blockerPlan.key
            ? _blockers
            : null;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _bakeIfNeeded(layout, pixelRatio, newLook: newLook);
          if (blockerPlan != null) _bakeBlockers(layout, pixelRatio, blockerPlan);
          if (moving) setState(() {});
        });
        return SizedBox.fromSize(
          size: size,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: CityPainter(
                  layout: layout,
                  board: snapshot.board,
                  look: look,
                  cache: _cache,
                  pixelRatio: pixelRatio,
                  daylight: widget.daylight,
                  treesInLife: true,
                  houseSprites: _houseSprites,
                  propSprites: _propSprites,
                  newLook: newLook,
                ),
              ),
              // Dusk: the navy tint sits over the static map and under the life layer, so lamps and windows glow on it.
              // At night with the sprites loaded the tint has the houses cut out (their night art is already lit); the
              // painter is made from this build's layout, so it follows every camera step.
              if (widget.dusk)
                IgnorePointer(
                  key: cityDuskTintKey,
                  child: !widget.daylight && (_houseSprites != null || newLook)
                      ? RepaintBoundary(
                          child: CustomPaint(
                            painter: CityDuskCutoutPainter(
                              layout: layout,
                              sprites: _houseSprites,
                              tint: cityDuskTint,
                              // The New look also cuts the lamps, the posts and the Plaza out of the tint; the static trees
                              // in front of them stay tinted.
                              props: newLook ? _propSprites : null,
                              newLook: newLook,
                              look: newLook ? look : null,
                            ),
                          ),
                        )
                      : const ColoredBox(color: cityDuskTint),
                ),
              // Always mounted: with no clock it paints one still frame (lamps lit from the built counts).
              RepaintBoundary(
                child: CustomPaint(
                  painter: CityLifePainter(
                    layout: layout,
                    clock: clock,
                    built: _built,
                    litSince: _litSince,
                    look: look,
                    lampLit: widget.lampLit,
                    themes: cityRoadThemes(citySeatSlots(snapshot, slotOf: widget.slotOf)),
                    daylight: widget.daylight,
                    lights: widget.lights,
                    baked: shownBlockers,
                    bigTrees: treeSprites,
                    spritesLoaded: _houseSprites != null,
                    propsLoaded: _propSprites != null,
                    props: newLook ? _propSprites : null,
                    structures: _structureMarks(snapshot),
                  ),
                ),
              ),
              RepaintBoundary(
                child: CustomPaint(
                  painter: CityOverlayPainter(
                    layout: layout,
                    scene: _scene,
                    look: look,
                    colorOf: widget.colorOf,
                    opening: widget.opening,
                    plan: widget.plan,
                    daylight: widget.daylight,
                    newLook: newLook,
                    pawns: newLook ? _pawnSprites : null,
                    builtImage: _builtLayer.image,
                    glow: _glowOn ? _glowShown : null,
                    glowMatrix: _glowOn && _glowShown != null
                        ? _groundOf(layout.stage)
                              .multiplied(Matrix4.diagonal3Values(1 / _glow.texelsPerTile, 1 / _glow.texelsPerTile, 1))
                        : null,
                    fadeFrom: _fadeFrom,
                    fade: _fadeFrom == null ? 1 : _fade.value,
                    showNames: widget.showNames,
                    tokenRise: widget.tokenRise,
                    tokenGlide: widget.tokenGlide,
                    scrim: widget.spotlight == null ? null : _scrimFor(layout.stage, widget.spotlight!),
                    clock: clock,
                    themes: cityRoadThemes(citySeatSlots(snapshot, slotOf: widget.slotOf)),
                    happySince: _happySince,
                    paint: CityPaintSpec(
                      minTokenDiameter: cityMinTokenDiameterDp / scale,
                      phone: cityTileDesignUnits * CityStage.fit(size).unit * pixelRatio < cityPhoneTileMaxPx,
                      pixelRatio: pixelRatio,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// The pattern image's side in px, and how many grid units one copy of it covers.
const _patternImagePx = 64.0;
const _patternGridUnits = 2.0;

/// The ground-plane transform: grid units to screen px. The stage projection is affine on the ground.
Matrix4 _groundOf(CityStage stage) {
  final o = stage.project(0, 0);
  final ex = stage.project(1, 0) - o;
  final ey = stage.project(0, 1) - o;
  return Matrix4(ex.dx, ex.dy, 0, 0, ey.dx, ey.dy, 0, 0, 0, 0, 1, 0, o.dx, o.dy, 0, 1);
}

/// Records the built layer once: the pattern fill and a darker edge line of every built tile diamond of the seated
/// [roads]. The pattern shaders made on the way are added to [shaders]; the caller disposes them after the bake.
void _recordBuiltTiles(
  ui.Canvas canvas,
  CityStage stage,
  List<CityRoadScene> roads,
  Map<int, CityRoadTheme?> themes,
  CityRoadPatterns patterns,
  List<ui.Shader> shaders,
) {
  final ground = _groundOf(stage)
      .multiplied(Matrix4.diagonal3Values(_patternGridUnits / _patternImagePx, _patternGridUnits / _patternImagePx, 1));
  final fill = ui.Paint();
  final edge = ui.Paint()
    ..style = ui.PaintingStyle.stroke
    ..strokeJoin = ui.StrokeJoin.round
    ..strokeWidth = stage.tileWidth * 0.04;
  for (final road in roads) {
    final theme = themes[road.seat]!;
    final shader = patterns.shaderFor(theme.pattern, theme, _patternImagePx, ground);
    shaders.add(shader);
    fill.shader = shader;
    edge.color = theme.dark;
    final cells = cityRoadCells[road.roadId]!;
    for (var i = 0; i < road.builtTiles && i < cityRoadTileCount && i < cells.length; i++) {
      final diamond = ui.Path()..addPolygon(stage.diamond(cells[i]), true);
      canvas.drawPath(diamond, fill);
      canvas.drawPath(diamond, edge);
    }
  }
}

/// How long a new baked image takes to fade in over the old one.
const _crossfadeDuration = Duration(milliseconds: 300);
