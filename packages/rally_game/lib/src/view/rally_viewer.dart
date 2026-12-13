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
import 'rally_car_look.dart';
import 'rally_car_painter.dart';
import 'rally_content_fit.dart';
import 'rally_detail.dart';
import 'rally_hud.dart';
import 'rally_item_painter.dart';
import 'rally_lighting.dart';
import 'rally_scenery.dart';
import 'rally_snapshot.dart';
import 'rally_stage.dart' show RallyStage;
import 'rally_toasts.dart';
import 'rally_track_painter.dart';

/// How long "Go!" stays up after the start, in seconds.
const _goSeconds = 0.8;

/// At most this many toasts show at once.
const _maxShown = 3;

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
  var _toasts = <RallyToast>[];
  double _goLeft = 0;
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    _addSkids(widget.frame.view);
  }

  @override
  void didUpdateWidget(RallyBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(oldWidget.frame, widget.frame)) return;
    final prev = oldWidget.frame.view;
    final next = widget.frame.view;
    _addSkids(next);
    final looks = rallyCarLooks(next, widget.context);
    final fresh = rallyToastsBetween(prev, next, _namesOf(next, looks), looks);
    if (fresh.isNotEmpty) {
      _toasts = [..._toasts, ...fresh];
      if (_toasts.length > _maxShown) _toasts = _toasts.sublist(_toasts.length - _maxShown);
    }
    if (prev.phase == RallyPhase.countdown && next.phase == RallyPhase.racing) _goLeft = _goSeconds;
    _wake();
  }

  @override
  void dispose() {
    _pools.dispose();
    _ticker.dispose();
    super.dispose();
  }

  /// A skid mark for each drifting car in [view]; only the newest [rallyMaxSkids] are kept.
  void _addSkids(RallyView view) {
    for (final car in view.cars) {
      if (car.driftTier > 0) _skids.add(RallySkid(car.x, car.y, car.heading));
    }
    if (_skids.length > rallyMaxSkids) _skids.removeRange(0, _skids.length - rallyMaxSkids);
  }

  /// Runs the ticker while something has a clock to count down.
  void _wake() {
    final busy = _toasts.isNotEmpty || _goLeft > 0;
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
      _toasts = [
        for (final t in _toasts)
          if (t.ttl - dt > 0) RallyToast(text: t.text, color: t.color, ttl: t.ttl - dt),
      ];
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
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(
          painter: RallyBoardPainter(
            view: view,
            looks: looks,
            skids: List.of(_skids),
            detail: widget.detail,
            toyLook: toyLook,
            lightTime: lightTime,
            pools: _pools,
            hudRects: widget.context.hudRects,
          ),
        ),
        RallyHud(
          view: view,
          looks: looks,
          roster: {for (final e in widget.context.roster.entries) e.key: e.value.name},
          cpuNames: cpuNames,
          hudRects: widget.context.hudRects,
        ),
        RallyToastLayer(toasts: _toasts, hudRects: widget.context.hudRects),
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
  });

  /// The app's own readouts over the board (the box's px): the places strip slides past them, and
  /// the map fit follows it.
  final List<Rect> hudRects;

  /// The map fit for a box of [size]: the stage the board is painted on.
  RallyStage stageFor(Size size) => rallyFitTrack(size, view.track, hudRects: hudRects);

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
    canvas.drawRect(Offset.zero & size, Paint()..color = rallyBackdropColor);
    // The map fills the screen below the pill row; the places strip may overlap it.
    final stage = stageFor(size);
    final time = view.time;
    final sceneryTime = lightTime ?? time;
    paintRallyBoardEdge(canvas, stage);
    paintRallyTrack(canvas, stage, view.track, skids: skids, cars: view.cars, detail: detail, time: time);
    final scenery = rallyScenery(view.track);
    if (detail == RallyDetail.normal) {
      pools?.paint(canvas, stage, scenery);
      paintRallyTreeShadows(canvas, stage, scenery, detail: detail);
    }
    paintRallyItems(canvas, stage, view, detail: detail, time: time, lightTime: sceneryTime);
    final cars = [...view.cars]..sort((a, b) => (a.x + a.y).compareTo(b.x + b.y));
    double? from;
    for (final car in cars) {
      // A scenery tile's foot is its centre, one deeper than its tile sum.
      final upTo = car.x + car.y - 1;
      paintRallyScenery(canvas, stage, scenery, time: sceneryTime, detail: detail, minSum: from, maxSum: upTo);
      paintRallySceneryGlow(canvas, stage, scenery, time: sceneryTime, detail: detail, minSum: from, maxSum: upTo);
      from = upTo;
      final look = looks[car.id] ?? const RallyCarLook(body: Color(0xFF8A8A8A));
      paintRallyCar(canvas, stage, car, look, detail: detail, time: time, lightTime: sceneryTime, toyLook: toyLook);
      if (car.kind == SlotKind.cpu) paintRallyCpuBadge(canvas, stage, car, detail: detail);
    }
    paintRallyScenery(canvas, stage, scenery, time: sceneryTime, detail: detail, minSum: from);
    paintRallySceneryGlow(canvas, stage, scenery, time: sceneryTime, detail: detail, minSum: from);
  }

  @override
  bool shouldRepaint(RallyBoardPainter oldDelegate) => true;
}
