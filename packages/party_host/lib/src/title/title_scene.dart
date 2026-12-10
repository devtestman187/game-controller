/// The title scene (startseq slice 2): the City Rush map, empty, under a slow camera drift, with the app name over it.
/// The sunny look gives T1 (day: clouds crossing, sun rays) and the night look T2 (dusk: lamps lighting one by one).
/// The splash and the home screen each draw one; both read the same clock origin, so they show the same phase.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:toy_look/toy_look.dart';

import '../city/art/city_grid.dart';
import '../city/art/city_life_lamps.dart' show CityLampLit;
import '../city/art/city_map_view.dart';
import '../city/art/map_drift.dart';
import '../city/city_demo_snapshot.dart';
import '../look_providers.dart';
import '../ui/lobby_music.dart';
import 'title_clock.dart';
import 'title_lamps.dart';
import 'title_sky.dart';

/// Which part of the start sequence the scene is in: the title centered (the splash), or eased up and small to leave
/// room for the home buttons.
enum TitleStage {
  /// The title large and centered.
  intro,

  /// The title near the top at 0.6 of its size.
  home,
}

/// The key of the transform that scales the title: 1.0 at the intro, 0.6 at home.
const titleScaleKey = ValueKey<String>('title-scale');

/// The app name the scene shows.
const titleText = 'Thumb Party';

/// How long the title takes to move between the stages, in seconds, and the size it has at home.
const titleStageSeconds = 0.4;
const titleHomeScale = 0.6;

/// The key of the soft backing behind the title: clear at the intro, about a third opaque at home.
const titleBackingKey = ValueKey<String>('title-backing');

/// The backing's strongest alpha, at home: low enough that the map shows through as a soft glow.
const _backingAlpha = 0.3;

/// The camera drift's loop, in seconds, and how far the map moves as a share of the frame.
/// (Shared with the lobby's map: map_drift.dart.)
const titleDriftShare = mapDriftShare;

/// How many times the map is zoomed past a fit to the frame. At this zoom the whole board shows: the four corner
/// districts (their trees and houses) stay inside the frame at every drift extreme, and only the outer edge of the
/// diamond is cropped. Past about 1.21 the north-east and south-west districts would leave the frame sideways.
const titleMapZoom = 1.2;

/// The title's bob: its loop in seconds and its height as a share of the frame's height.
const _bobSeconds = 4.0;
const _bobShare = 0.008;

/// The title's size as a share of the frame's height, and where its middle is (the share of the frame's height) at
/// each stage.
const _fontShare = 0.16;

/// The most the title's size may be, as a share of the frame's width, so "Thumb Party" stays on one line.
const _fontWidthShare = 0.11;
const _introMiddle = 0.40;
const _homeMiddle = 0.12;

/// The empty snapshot the title shows: the board with nothing built and no tokens.
final _emptyBoard = cityDemoSnapshot();

/// The title scene: fills the room it is given. See the library comment.
class TitleScene extends ConsumerStatefulWidget {
  /// Creates the scene at [stage].
  const TitleScene({required this.stage, this.music = true, super.key});

  /// Where the title is: center, or up at home.
  final TitleStage stage;

  /// Whether the title plays the lobby's loop. A joined phone's launch splash passes false: joined phones never play it.
  final bool music;

  @override
  ConsumerState<TitleScene> createState() => _TitleSceneState();
}

class _TitleSceneState extends ConsumerState<TitleScene> with SingleTickerProviderStateMixin {
  /// The title time in seconds since the clock origin. In the still frame it is [titleSkyStillT] and never changes.
  final _time = ValueNotifier<double>(0);
  Ticker? _ticker;
  double _offset = 0;
  bool _calm = false;

  /// Where the title was when the stage last changed (0 intro, 1 home), and the time it changed.
  late double _from = _homeOf(widget.stage);
  double _changedAt = 0;

  /// The lamp levels of T2 until every lamp is lit.
  CityLampLit _lampLit = titleAllLit;

  static double _homeOf(TitleStage stage) => stage == TitleStage.home ? 1 : 0;

  double _sinceOrigin() =>
      ref.read(titleClockProvider)().difference(ref.read(titleClockOriginProvider)).inMicroseconds / 1e6;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _calm = MediaQuery.disableAnimationsOf(context);
    if (_calm) {
      _ticker?.dispose();
      _ticker = null;
      _time.value = titleSkyStillT;
      _lampLit = titleAllLit;
    } else if (_ticker == null) {
      _offset = _sinceOrigin();
      _time.value = _offset;
      _changedAt = _offset;
      _lampLit = _offset >= titleLampsDone ? titleAllLit : titleLampLit(_offset);
      _ticker = createTicker(_tick)..start();
    }
  }

  void _tick(Duration elapsed) {
    final t = _offset + elapsed.inMicroseconds / 1e6;
    _time.value = t;
    if (!identical(_lampLit, titleAllLit)) {
      setState(() => _lampLit = t >= titleLampsDone ? titleAllLit : titleLampLit(t));
    }
  }

  @override
  void didUpdateWidget(TitleScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stage == widget.stage) return;
    _from = _calm ? _homeOf(widget.stage) : _progress(_time.value, oldWidget.stage);
    _changedAt = _time.value;
  }

  @override
  void dispose() {
    _ticker?.dispose();
    _time.dispose();
    super.dispose();
  }

  /// How far toward home the title is at time [t] when the scene is heading for [stage]: 0 to 1.
  double _progress(double t, TitleStage stage) {
    final to = _homeOf(stage);
    if (_calm) return to;
    final k = ((t - _changedAt) / titleStageSeconds).clamp(0.0, 1.0);
    return _from + (to - _from) * Curves.easeInOut.transform(k);
  }

  @override
  Widget build(BuildContext context) {
    final look = ref.watch(toyLookProvider);
    final night = look.palette == ToyPalette.night;
    // The title plays the lobby's loop (polish A4): a hold, so the lobby that follows carries on the same loop.
    final scene = LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        return ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              _map(size, night),
              if (!night)
                IgnorePointer(
                  child: CustomPaint(painter: TitleSkyPainter(time: _time)),
                ),
              AnimatedBuilder(animation: _time, builder: (context, _) => _title(size, look, night)),
            ],
          ),
        );
      },
    );
    return widget.music ? LobbyHold(child: scene) : scene;
  }

  /// The map, drawn a little larger than the frame and moved in a slow loop.
  Widget _map(Size size, bool night) {
    // The canvas is a little larger than the frame, so the drift never shows its edge; the zoom is of the frame's fit.
    final big = size * mapCanvasOversize;
    final unit = math.max(size.width / cityStageWidth, size.height / cityStageHeight) * titleMapZoom;
    final camera = CityCamera(
      tileWidth: unit * cityTileUnits,
      focus: const Offset(cityStageWidth / 2, cityStageHeight / 2),
      at: big.center(Offset.zero),
    );
    final map = OverflowBox(
      minWidth: big.width,
      maxWidth: big.width,
      minHeight: big.height,
      maxHeight: big.height,
      child: CityMapView(
        snapshot: _emptyBoard,
        camera: camera,
        dusk: night,
        lampLit: night ? _lampLit : null,
        daylight: !night,
        showNames: false,
      ),
    );
    return ValueListenableBuilder<double>(
      valueListenable: _time,
      child: map,
      builder: (context, t, child) {
        return Transform.translate(
          offset: mapDriftOffset(seconds: t, size: size, calm: _calm),
          child: child,
        );
      },
    );
  }

  /// The title: its text with an ink outline, bobbing over a soft shadow that shrinks as the text rises.
  Widget _title(Size size, ToyLook look, bool night) {
    final t = _time.value;
    final home = _progress(t, widget.stage);
    final scale = 1 + (titleHomeScale - 1) * home;
    final middle = _introMiddle + (_homeMiddle - _introMiddle) * home;
    final rise = _calm ? 0.0 : (math.sin(2 * math.pi * t / _bobSeconds) + 1) / 2;
    // Never wider than the frame can hold on one line: a landscape frame is limited by its height as before, a narrow
    // one (a portrait test frame, a split-screen window) by its width.
    final fontSize = math.min(size.height * _fontShare, size.width * _fontWidthShare);
    final style = look.type.title.copyWith(fontSize: fontSize, height: 1.1, decoration: TextDecoration.none);
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = fontSize * 0.14
      ..strokeJoin = StrokeJoin.round
      ..color = look.colors.ink;
    final fill = night ? CityPalette.gold : CityPalette.paper;
    final lines = IntrinsicWidth(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Transform.translate(
            offset: Offset(0, -rise * _bobShare * size.height),
            child: Semantics(
              header: true,
              label: titleText,
              child: ExcludeSemantics(
                child: Stack(
                  children: [
                    Text(titleText, style: style.copyWith(foreground: outline)),
                    Text(titleText, style: style.copyWith(color: fill)),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(height: fontSize * 0.08),
          FractionallySizedBox(
            widthFactor: 0.62 - 0.12 * rise,
            child: Container(
              height: fontSize * 0.1,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(fontSize),
                color: CityPalette.shadow.withValues(alpha: 0.3 - 0.1 * rise),
              ),
            ),
          ),
        ],
      ),
    );
    // A soft rounded backing in the look's sky (the dusk navy at night), clear at the intro and about half opaque at home,
    // so the title reads over the busy art it sits on there.
    final sky = night ? cityDuskTint.withValues(alpha: 1) : CityPalette.sky;
    final backing = sky.withValues(alpha: _backingAlpha * home);
    return Align(
      alignment: Alignment(0, 2 * middle - 1),
      child: Transform.scale(
        key: titleScaleKey,
        scale: scale,
        child: DecoratedBox(
          key: titleBackingKey,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(fontSize),
            color: backing,
            boxShadow: [BoxShadow(color: backing, blurRadius: fontSize * 0.6, spreadRadius: fontSize * 0.05)],
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: fontSize * 0.5, vertical: fontSize * 0.2),
            child: lines,
          ),
        ),
      ),
    );
  }
}
