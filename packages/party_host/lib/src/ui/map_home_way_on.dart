import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:toy_look/toy_look.dart';

import '../city/art/city_grid.dart';
import '../night/night_flow.dart';
import '../night/night_flow_controller.dart';
import '../text/map_home_text.dart';
import 'host_button.dart';
import 'map_home_header.dart';
import 'map_home_words.dart';
import 'night_footer_buttons.dart';

/// How often [MapHomeAtHowTo] looks at the flow again: the controller tells nobody when it moves, and a card is on screen
/// for seconds, so a tenth of a second is early enough.
const _pollEvery = Duration(milliseconds: 100);

/// The room of the way on, in stage units: the lower right where picture T1b puts "Start game N", ending 12 units above
/// the lower-right corner line of an 8-player night and 96 from the right edge. The stack is as tall as it needs, to
/// 200 units; a wider content (the two game buttons) takes the width to the left.
const _roomLeft = 700.0;
const _roomRight = 96.0;
const _roomBottom = 200.0;
const _roomHeight = 200.0;

/// The room's height on a TV: the round line at the TV text floor makes the stack taller, and the slot must not shrink it.
const _tvRoomHeight = 300.0;

/// How far the "Next" line moves right, in stage units. Centred in its card, its left edge sat 0.25 px (1280x800) and
/// 0.375 px (1920x1080) inside a road tile; 2 units clears both sizes by at least 1 px and leaves its size alone.
const _nextLineShift = 2.0;

/// Where a way-on widget stands: the lower right, in [stage]'s units, aligned to the corner.
class MapHomeWayOnSlot extends StatelessWidget {
  /// Puts [child] in the slot.
  const MapHomeWayOnSlot({super.key, required this.stage, required this.child, this.heightUnits = _roomHeight});

  /// How tall the slot is in stage units (the bottom edge stays; a taller slot grows upward).
  final double heightUnits;

  /// The stage the slot is placed on.
  final CityStage stage;

  /// What stands in the slot.
  final Widget child;

  @override
  Widget build(BuildContext context) => Positioned(
    left: stage.origin.dx + _roomLeft * stage.unit,
    right: stage.origin.dx + _roomRight * stage.unit,
    bottom: stage.origin.dy + _roomBottom * stage.unit,
    height: heightUnits * stage.unit,
    child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.bottomRight, child: child),
  );
}

/// Whether the way on shows: at a how-to card, or while the flow still has a round "in play" and this screen is the one
/// on top (no game covers it), which is a game that ended abandoned (the host was away): without a way on there the host
/// could not play the slot again. Never before the stop has ended (a way on there would skip the stop) and not while a
/// pause holds the stop.
bool mapHomeWaysOn(NightFlowController? flow, {required bool isOnTop}) {
  final stage = flow?.flow.stage;
  return stage == NightStage.howTo || (stage == NightStage.round && isOnTop);
}

/// How long the wait bar fills over: only the how-to card waits (6 s, then the game starts by itself); an abandoned
/// game's slot waits for the host, and a zero wait draws no bar.
Duration mapHomeWaitOf(NightFlowController? flow) =>
    flow?.flow.stage == NightStage.howTo ? flow!.pacing.howTo : Duration.zero;

/// Builds the way on only while [mapHomeWaysOn] says so: never before the stop has ended (a way on there would skip
/// the stop) and not while the stop is held by a pause (Start would do nothing, and the game would open anyway). It reads
/// the flow and never changes it; the controller has no change signal, so it looks again every [_pollEvery].
class MapHomeAtHowTo extends StatefulWidget {
  /// Creates the gate: [builder] makes the way on, a [MapHomeWayOnSlot] child of the stage's stack.
  const MapHomeAtHowTo({super.key, required this.flow, required this.builder});

  /// The night's flow, or null when none runs (nothing is built then).
  final NightFlowController? flow;

  /// Builds what shows at the how-to card.
  final WidgetBuilder builder;

  @override
  State<MapHomeAtHowTo> createState() => _MapHomeAtHowToState();
}

class _MapHomeAtHowToState extends State<MapHomeAtHowTo> {
  Timer? _poll;
  bool _shown = false;

  bool _looksShown() => mapHomeWaysOn(widget.flow, isOnTop: ModalRoute.of(context)?.isCurrent ?? false);

  @override
  void initState() {
    super.initState();
    _poll = Timer.periodic(_pollEvery, (_) {
      if (mounted && _looksShown() != _shown) setState(() {});
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _shown = _looksShown();
    return _shown ? widget.builder(context) : const SizedBox.shrink();
  }
}

/// The way on after a stop, when the night picks the next game (T1b): the "Next: game" line, the wait bar that fills over
/// [wait], the how-to card's wait, and "Start game N". Put it in a [MapHomeAtHowTo].
class MapHomeWayOn extends StatelessWidget {
  /// Creates the way on to round [round], whose game [nextText] names ([MapHomeText.nextVoteWinner] while it is not
  /// settled).
  const MapHomeWayOn({
    super.key,
    required this.stage,
    required this.pixelRatio,
    required this.wait,
    required this.round,
    required this.nextText,
    required this.onStart,
  });

  /// The stage the stack is placed on.
  final CityStage stage;

  /// Physical px per frame px, for the text floor.
  final double pixelRatio;

  /// How long the how-to card waits before the game starts by itself.
  final Duration wait;

  /// The round the button starts, counting from 1.
  final int round;

  /// The "Next: game" line, or null while a vote has not picked the game.
  final String? nextText;

  /// Starts the round now.
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final unit = stage.unit;
    final label = MapHomeText.startGame(round);
    // On a TV the round line keeps the TV text floor (with a hair to spare); elsewhere the old 12 px floor.
    final tvFloorLp = mapHomeTvFloorLp(context);
    return MapHomeWayOnSlot(
      stage: stage,
      heightUnits: tvFloorLp == null ? _roomHeight : _tvRoomHeight,
      child: SizedBox(
        width: nightFooterButtonWidthFor(context, label),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              key: const Key('howToTitleCard'),
              decoration: mapHomeSticker(stage, CityPalette.paper, 28),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16 * unit, vertical: 12 * unit),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      MapHomeText.roundLine(round),
                      style: mapHomeStyle(
                        math.max(26 * unit, (tvFloorLp == null ? 12 : tvFloorLp * 1.02) / pixelRatio),
                      ),
                      maxLines: 1,
                      softWrap: false,
                    ),
                    Transform.translate(
                      offset: Offset(_nextLineShift * unit, 0),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          nextText ?? MapHomeText.nextVoteWinner,
                          key: const Key('mapHomeNext'),
                          style: mapHomeStyle(math.max(52 * unit, 12 / pixelRatio)),
                          maxLines: 1,
                          softWrap: false,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 8 * unit),
            MapHomeWaitBar(key: ValueKey(round), wait: wait, unit: unit),
            SizedBox(height: 8 * unit),
            HostButton(
              key: const Key('mapHomeStartGame'),
              label: label,
              icon: Icons.play_arrow,
              autofocus: true,
              onPressed: onStart,
            ),
          ],
        ),
      ),
    );
  }
}

/// The wait bar: a pale track and the part of it that has filled since the how-to card came, over [wait]. The fill has
/// the key `mapHomeWaitBar`. The TV draws the bar alone; the host phone's card also says how long is left.
class MapHomeWaitBar extends StatefulWidget {
  /// Creates the bar, [unit] stage units tall at 8 (never under 3 px).
  const MapHomeWaitBar({super.key, required this.wait, required this.unit, this.secondsLabel});

  /// How long the bar takes to fill.
  final Duration wait;

  /// The stage's unit, for the bar's height.
  final double unit;

  /// Words for the seconds left, drawn over the bar and counted down with it ("Starts in 6 s"); null draws the bar alone.
  final String Function(int seconds)? secondsLabel;

  @override
  State<MapHomeWaitBar> createState() => _WaitBarState();
}

class _WaitBarState extends State<MapHomeWaitBar> with SingleTickerProviderStateMixin {
  late final AnimationController _fill = AnimationController(vsync: this, duration: widget.wait)..forward();

  @override
  void dispose() {
    _fill.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.wait == Duration.zero) return const SizedBox.shrink();
    final height = math.max(8 * widget.unit, 3.0);
    final label = widget.secondsLabel;
    final bar = _bar(height);
    if (label == null) return bar;
    final look = ToyLookScope.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedBuilder(
          animation: _fill,
          builder: (context, _) => Text(
            label(mapHomeSecondsLeft(widget.wait, _fill.value)),
            key: const Key('mapHomeStartsIn'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: look.type.button.copyWith(fontSize: 14.5, color: look.colors.inkSoft),
          ),
        ),
        const SizedBox(height: 4),
        bar,
      ],
    );
  }

  Widget _bar(double height) {
    return SizedBox(
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: CityPalette.ink.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(height / 2),
        ),
        child: Align(
          alignment: Alignment.centerLeft,
          child: AnimatedBuilder(
            animation: _fill,
            builder: (context, _) => FractionallySizedBox(
              key: const Key('mapHomeWaitBar'),
              widthFactor: _fill.value,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: ToyLookScope.of(context).colors.focus,
                  borderRadius: BorderRadius.circular(height / 2),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
