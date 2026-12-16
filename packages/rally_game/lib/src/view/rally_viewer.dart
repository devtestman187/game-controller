/// The Wind-Up Rally on a screen: [RallyViewer] draws a [RallyFrame] as the board ([RallyBoard]) with
/// its HUD, toasts and start countdown over it.
library;

import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:game_kit/game_kit.dart';
import 'package:toy_look/toy_look.dart';

import '../sim/rally_ranking.dart' show SlotKind;
import '../sim/rally_view.dart';
import 'rally_camera.dart';
import 'rally_car_look.dart';
import 'rally_car_painter.dart';
import 'rally_clay_ground.dart';
import 'rally_clay_scenery.dart';
import 'rally_clay_scope.dart';
import 'rally_content_fit.dart';
import 'rally_detail.dart';
import 'rally_detail_scope.dart';
import 'rally_hud.dart';
import 'rally_item_painter.dart';
import 'rally_lighting.dart';
import 'rally_phone_hud.dart';
import 'rally_scenery.dart';
import 'rally_snapshot.dart';
import 'rally_stage.dart' show RallyStage;
import 'rally_toasts.dart';
import 'rally_track_painter.dart';

/// The body grey for a car with no look of its own; the viewer and the phone HUD minimap share it.
const rallyFallbackBody = Color(0xFF8A8A8A);

/// How long "Go!" stays up after the start, in seconds.
const _goSeconds = 0.8;

/// A gap in sim time longer than this (seconds) snaps the camera instead of easing.
const _cameraSnapSeconds = 1.0;

/// Draws the race from frames of [RallyFrame]. [detail] is the paint detail for slow screens.
final class RallyViewer implements GameViewer {
  const RallyViewer({this.detail = RallyDetail.normal});

  final RallyDetail detail;

  @override
  GameSnapshot decode(Map<String, Object?> json) => RallyFrame.fromJson(json);

  /// Draws [snapshot]. The HUD and the toasts keep clear of the app's own readouts ([ViewContext.hudRects]).
  @override
  Widget build(BuildContext context, GameSnapshot snapshot, ViewContext view) {
    if (snapshot is! RallyFrame) {
      throw ArgumentError.value(snapshot, 'snapshot', 'The rally viewer draws RallyFrame frames');
    }
    return RallyBoard(frame: snapshot, context: view, detail: detail);
  }
}

/// The board and everything over it, for one frame. It keeps what the frames before it left: skid
/// marks, the toasts and the "Go!".
class RallyBoard extends StatefulWidget {
  const RallyBoard({super.key, required this.frame, required this.context, this.detail = RallyDetail.normal});

  final RallyFrame frame;

  /// The roster and characters the cars and HUD are named and coloured from.
  final ViewContext context;

  final RallyDetail detail;

  @override
  State<RallyBoard> createState() => _RallyBoardState();
}

class _RallyBoardState extends State<RallyBoard> with SingleTickerProviderStateMixin {
  final _skids = <RallySkid>[];
  final _pools = RallyLightPools();

  /// The clay look's caches (ground tiles, scenery pictures); empty until a clay frame paints. Freed with the board.
  final _clayKit = RallyClayKit();

  final _toasts = RallyToastQueue();
  double _goLeft = 0;
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  /// Where the follow camera looks, in tile coordinates, or null for the whole-board fit.
  Offset? _focus;

  /// Whether the board was drawn as day when the round started. Latched once: a flip of the board's time in the middle
  /// of the round, or on the results screen, never repaints the board (lighting standard T2).
  late final bool _daylight;

  @override
  void initState() {
    super.initState();
    // Read once and not watched: [ToyBoardTime.maybeOf] would register a dependency, which initState may not do. No
    // scope above means night.
    _daylight = context.getInheritedWidgetOfExactType<ToyBoardTime>()?.time == ToyTime.day;
    // The pool image arrives a moment after the first paint: draw the board again then.
    _pools.onChanged = () {
      if (mounted) setState(() {});
    };
    _ticker = createTicker(_tick);
    _addSkids(widget.frame.view);
    _follow(null, widget.frame.view);
  }

  /// A phone's own view (not the whole match, with its player's car in [view]) follows that car.
  RallyCarView? _ownCar(RallyView view) {
    final id = widget.context.playerId;
    if (widget.context.wholeMatch || id == null) return null;
    for (final car in view.cars) {
      if (car.id == id) return car;
    }
    return null;
  }

  /// Moves the camera's focus toward a little ahead of the own car by the sim time between [prev]
  /// and [next]. It snaps on the first frame and across a gap of more than a second (or a rewind).
  void _follow(RallyView? prev, RallyView next) {
    final car = _ownCar(next);
    if (car == null) {
      _focus = null;
      return;
    }
    final target = rallyCameraTarget(car.x, car.y, car.heading);
    final dt = prev == null ? 0.0 : next.time - prev.time;
    final focus = _focus;
    _focus = (focus == null || dt > _cameraSnapSeconds || dt < 0) ? target : rallyCameraEase(focus, target, dt);
  }

  @override
  void didUpdateWidget(RallyBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _follow(oldWidget.frame.view, widget.frame.view);
    if (identical(oldWidget.frame, widget.frame)) return;
    final prev = oldWidget.frame.view;
    final next = widget.frame.view;
    _addSkids(next);
    final looks = rallyCarLooks(next, widget.context);
    final fresh = rallyToastsBetween(prev, next, _namesOf(next, looks), looks);
    if (fresh.isNotEmpty) _toasts.add(fresh);
    if (prev.phase == RallyPhase.countdown && next.phase == RallyPhase.racing) _goLeft = _goSeconds;
    _wake();
  }

  @override
  void dispose() {
    _pools.dispose();
    _clayKit.dispose();
    _ticker.dispose();
    super.dispose();
  }

  /// A skid mark for each drifting car in [view]; only the newest [rallyMaxSkids] are kept.
  void _addSkids(RallyView view) {
    for (final car in view.cars) {
      if (car.drifting) _skids.add(RallySkid(car.x, car.y, car.heading));
    }
    if (_skids.length > rallyMaxSkids) _skids.removeRange(0, _skids.length - rallyMaxSkids);
  }

  /// Runs the ticker while something has a clock to count down.
  void _wake() {
    final busy = !_toasts.isIdle || _goLeft > 0;
    if (busy && !_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    } else if (!busy && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _tick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / Duration.microsecondsPerSecond;
    _last = elapsed;
    setState(() {
      _toasts.tick(dt);
      _goLeft = math.max(0, _goLeft - dt);
      _wake();
    });
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.frame.view;
    final looks = rallyCarLooks(view, widget.context);
    final cpuNames = {
      for (final car in view.cars)
        if (looks[car.id]?.cpu ?? false) car.id: _colourName(looks[car.id]!),
    };
    final toyLook = ToyLookScope.maybeOf(context);
    // The light clock: pinned to 0 under calm (the system setting) and with effects off, so the sway, flicker, glow,
    // critter hop and the item and car bob hold a still pose. Sim time keeps the cars, skids, sparks and the rabbit.
    final lightTime = toyLightTime(context, view.time);
    final ownCar = _focus == null ? null : _ownCar(view);
    // The clay look is on while the host app's new-look switch is (a RallyClayScope above the board says so).
    final clay = RallyClayScope.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(
          painter: RallyBoardPainter(
            view: view,
            looks: looks,
            skids: List.of(_skids),
            // The low look when this board asks for it or a RallyDetailScope above it does (the hot host phone).
            detail: widget.detail == RallyDetail.low ? widget.detail : RallyDetailScope.of(context),
            toyLook: toyLook,
            lightTime: lightTime,
            pools: _pools,
            hudRects: widget.context.hudRects,
            cameraFocus: _focus,
            padRects: widget.context.padRects,
            daylight: _daylight,
            clay: clay,
            clayKit: clay ? _clayKit : null,
            devicePixelRatio: MediaQuery.maybeDevicePixelRatioOf(context) ?? 1,
          ),
        ),
        // The follow view's phone HUD replaces the clock, the places strip and the bottom toasts.
        if (ownCar != null)
          RallyPhoneHud(
            view: view,
            ownId: ownCar.id,
            looks: looks,
            toasts: _toasts.visible,
            hudRects: widget.context.hudRects,
            padRects: widget.context.padRects,
          )
        else ...[
          RallyHud(
            view: view,
            looks: looks,
            roster: {for (final e in widget.context.roster.entries) e.key: e.value.name},
            cpuNames: cpuNames,
            hudRects: widget.context.hudRects,
          ),
          RallyToastLayer(toasts: _toasts.visible, hudRects: widget.context.hudRects),
        ],
        RallyCountdownBanner(view: view, goRemaining: _goLeft > 0 ? _goLeft : null),
      ],
    );
  }

  /// Each car's name for a toast: the player's, or the colour and "CPU".
  Map<String, String> _namesOf(RallyView view, Map<String, RallyCarLook> looks) => {
    for (final car in view.cars)
      car.id: (looks[car.id]?.cpu ?? false)
          ? '${_colourName(looks[car.id]!)} $rallyCpuBadgeText'
          : widget.context.roster[car.id]?.name ?? car.id,
  };
}

/// The colour name of a car's body, or empty when it is not one of the six player colours.
String _colourName(RallyCarLook look) {
  for (var slot = ToyCharacter.firstSlot; slot <= ToyCharacter.lastSlot; slot++) {
    if (ToyColors.sunny.player(slot) == look.body) return ToyCharacter.colourNames[slot - ToyCharacter.firstSlot];
  }
  return '';
}

/// The TV backdrop behind the board: the City board's deep indigo.
const rallyBackdropColor = CityPalette.backdrop;

/// Paints the whole board: backdrop, ground, road, skids and sparks, the items and the rabbit, then the scenery and cars back to front
/// (scenery nearer the screen than a car covers it), each computer car's badge over its car.
class RallyBoardPainter extends CustomPainter {
  const RallyBoardPainter({
    required this.view,
    required this.looks,
    this.skids = const [],
    this.detail = RallyDetail.normal,
    this.toyLook,
    this.lightTime,
    this.pools,
    this.hudRects = const [],
    this.cameraFocus,
    this.padRects = const [],
    this.daylight = false,
    this.clay = false,
    this.clayKit,
    this.devicePixelRatio = 1,
  });

  /// Whether the board draws the clay look (new look, from the host app's switch): the cached clay ground in place of the
  /// board edge and track paths, clay scenery, items and cars in place of the code ones. False is today's board.
  final bool clay;

  /// The caches the clay look draws from, owned by the board ([RallyBoard]). Null with [clay] on makes the painter use
  /// caches of its own for one frame and free them after it.
  final RallyClayKit? clayKit;

  /// Device pixels per logical pixel: the clay pictures are built at it.
  final double devicePixelRatio;

  /// Whether the board is drawn as day (lighting standard T2): the sky-blue backdrop, no lamp pools or glow halos, and
  /// City's day trunk, leaves and flowers. The round latches it once, when it starts ([RallyBoard]).
  final bool daylight;

  /// The app's own readouts over the board (the box's px): the places strip slides past them, and
  /// the map fit follows it.
  final List<Rect> hudRects;

  /// The tile point the follow camera looks at, or null for the whole-board fit (tablet, TV, spectators).
  final Offset? cameraFocus;

  /// The app's pads (the box's px): with [hudRects] they bound the camera's free area.
  final List<Rect> padRects;

  /// The stage the board is painted on in a box of [size]: the follow camera's when there is a
  /// [cameraFocus], else the map fit.
  RallyStage stageFor(Size size) {
    final focus = cameraFocus;
    if (focus == null) return rallyFitTrack(size, view.track, hudRects: hudRects);
    return rallyCameraStage(size, rallyFreeArea(size, padRects, hudRects), focus);
  }

  final RallyView view;
  final Map<String, RallyCarLook> looks;
  final List<RallySkid> skids;
  final RallyDetail detail;

  /// The host's look: its shade program reaches the car accessories. Null draws them with no shader.
  final ToyLook? toyLook;

  /// The light clock (toyLightTime of the sim time) for the scenery, glow, critter hop and the item and car bob; null
  /// reads the sim time. Car motion, skids, sparks and the rabbit always use the sim time.
  final double? lightTime;

  /// The cached ground light pools under the lamps; null draws none. The board owns them.
  final RallyLightPools? pools;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = daylight ? CityDayPalette.backdrop : rallyBackdropColor);
    // The map fills the screen below the pill row; the places strip may overlap it.
    final stage = stageFor(size);
    final time = view.time;
    final sceneryTime = lightTime ?? time;
    final ownKit = clay && clayKit == null ? RallyClayKit() : null;
    final kit = clay ? (clayKit ?? ownKit)! : null;
    kit?.devicePixelRatio = devicePixelRatio;
    // The clay ground's tiles carry the board's rim.
    if (!clay) paintRallyBoardEdge(canvas, stage, daylight: daylight);
    paintRallyTrack(
      canvas,
      stage,
      view.track,
      skids: skids,
      cars: view.cars,
      detail: detail,
      time: time,
      daylight: daylight,
      carSize: view.carSize,
      clay: kit?.ground,
    );
    final scenery = rallyScenery(view.track);
    if (detail == RallyDetail.normal) {
      if (!daylight) pools?.paint(canvas, stage, scenery);
      paintRallyTreeShadows(canvas, stage, scenery, detail: detail, daylight: daylight);
    }
    paintRallyItems(
      canvas,
      stage,
      view,
      detail: detail,
      time: time,
      lightTime: sceneryTime,
      daylight: daylight,
      carSize: view.carSize,
      clay: kit?.scenery,
    );
    final cars = [...view.cars]..sort((a, b) => (a.x + a.y).compareTo(b.x + b.y));
    double? from;
    for (final car in cars) {
      // A scenery tile's foot is its centre, one deeper than its tile sum.
      final upTo = car.x + car.y - 1;
      paintRallyScenery(
        canvas,
        stage,
        scenery,
        time: sceneryTime,
        detail: detail,
        minSum: from,
        maxSum: upTo,
        withGlow: true,
        daylight: daylight,
        clay: kit?.scenery,
      );
      from = upTo;
      final look = looks[car.id] ?? const RallyCarLook(body: rallyFallbackBody);
      paintRallyCar(
        canvas,
        stage,
        car,
        look,
        detail: detail,
        time: time,
        lightTime: sceneryTime,
        toyLook: toyLook,
        daylight: daylight,
        scale: view.carSize,
        clay: clay,
      );
      if (car.kind == SlotKind.cpu) paintRallyCpuBadge(canvas, stage, car, detail: detail);
    }
    paintRallyScenery(
      canvas,
      stage,
      scenery,
      time: sceneryTime,
      detail: detail,
      minSum: from,
      withGlow: true,
      daylight: daylight,
      clay: kit?.scenery,
    );
    ownKit?.dispose();
  }

  @override
  bool shouldRepaint(RallyBoardPainter oldDelegate) => true;
}

/// The clay look's caches: the ground tiles and the scenery pictures (shared by the scenery and the items). Hold ui
/// images: the board that owns a kit calls [dispose] when it goes away.
class RallyClayKit {
  final ground = RallyClayGround();
  final scenery = RallyClayScenery();

  /// Sets the pixel ratio both caches build at; a change rebuilds them on their next draw.
  set devicePixelRatio(double value) {
    ground.devicePixelRatio = value;
    scenery.devicePixelRatio = value;
  }

  /// How many times the ground's key changed (see [RallyClayGround.keyRebuilds]).
  int get groundRebuilds => ground.keyRebuilds;

  /// How many times the scenery's key changed (see [RallyClayScenery.keyRebuilds]).
  int get sceneryRebuilds => scenery.keyRebuilds;

  void dispose() {
    ground.dispose();
    scenery.dispose();
  }
}
