import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:toy_look/toy_look.dart';

import '../city/art/city_map_view.dart';
import '../city/art/city_scene.dart';
import '../city/stop_cards.dart';
import '../city/stop_reveal_steps.dart';
import 'city_hud.dart';
import 'city_hud_info.dart';
import 'frame_rate_gate.dart';
import 'host_frame.dart';
import 'stop_countdown_overlay.dart';
import 'stop_reveal_map.dart';
import 'stop_seat_column.dart';

/// The body width, in frame px, under which the seat column goes under the map instead of beside it.
const _narrowBodyPx = 640.0;

/// The seat column's width beside the map, in frame px: room for "Name: Build 2 = 6 Bolts (by default)".
const _seatColumnPx = 360.0;

/// The local shop panel's width, in frame px: room for a card's title, detail and cost.
const _localPanelPx = 300.0;

/// The share of a narrow body the map takes beside the shop panel, as a flex weight; the seats take
/// [_narrowSeatsFlex].
const _narrowMapFlex = 3;

/// The share of a narrow body the seats take beside the shop panel, as a flex weight.
const _narrowSeatsFlex = 2;

/// The least share of the body's height the map keeps when the seats take the height they measure (owner, Nov 29:
/// 4 to 8 seat rows must all show), as a fraction.
const _minMapShare = 0.35;

/// One player's place at a stop: who they are and whether they have locked in their choice.
class StopSeat {
  /// Creates the seat of player [id], shown as [name].
  const StopSeat({required this.id, required this.name, required this.locked});

  /// The player's id; the row's key is `stopSeat-<id>`.
  final String id;

  /// The name shown on the row.
  final String name;

  /// Whether the player has locked in their choice.
  final bool locked;
}

/// The TV's stop screen body (M17 stop3a): the city map with its HUD (title, timer dial, legend, locked-in count)
/// and who has locked in. Once the stop is over the
/// map plays the reveal tile by tile when [before] and [revealSteps] are set, else it shows the static map. Mounted
/// inside the host frame's body; it takes the room it is given.
///
/// The seat column stands right of the map, or under it in a narrow body or beside a shop panel; under the map it
/// takes the height its rows measure, and the map keeps at least 35% of the body. While [reveal] is null a row
/// reads "locked in" or "choosing..."; with it, each row reads that player's choice and the timer reads "Time is
/// up".
class CityStopView extends StatelessWidget {
  /// Creates the view of [snapshot] with [secondsLeft] on the timer, one row per [seats] and, once the stop
  /// is over, every player's choice in [reveal]; with [before] and [revealSteps] the map plays that reveal tile by
  /// tile.
  const CityStopView({
    super.key,
    required this.snapshot,
    required this.secondsLeft,
    required this.seats,
    this.reveal,
    this.before,
    this.revealSteps,
    this.nameOf,
    this.colorOf,
    this.localPanel,
    this.banner,
    this.gateLines = const [],
    this.game = 1,
    this.games = 5,
    this.totalSeconds = 30,
    this.holdSeconds,
    this.onRevealStep,
  });

  /// The city to draw.
  final CitySnapshot snapshot;

  /// The seconds left to choose.
  final int secondsLeft;

  /// The players, one row each.
  final List<StopSeat> seats;

  /// What each player did, or null while the stop is still open.
  final List<StopReveal>? reveal;

  /// The board before the stop, from which the reveal starts, or null for the static map.
  final CitySnapshot? before;

  /// The tiles the map reveals one by one. While [reveal], [before], [revealSteps], [nameOf] and [colorOf] are all
  /// set, the map slot plays them; otherwise it shows the static [snapshot].
  final List<RevealStep>? revealSteps;

  /// The display name of a player id, for the overtake callout.
  final String Function(String id)? nameOf;

  /// The color of a player id, for the overtake callout.
  final Color Function(String id)? colorOf;

  /// The host phone's own shop, drawn 300 frame px wide in the right column (key `stopLocalPanel`), or null when no
  /// player sits on the host phone. The map, the timer and the seats then stand in the left column.
  final Widget? localPanel;

  /// A banner stood in the left column above the map, in the layout rather than over it, so its right edge never
  /// passes the left column and it hides no map tile; null for none.
  final Widget? banner;

  /// What the gate did at the reveal, one line each, shown in the seat list; empty for none.
  final List<String> gateLines;

  /// The stop's game number in the night, from 1, for the HUD's title.
  final int game;

  /// The games in the night, for the HUD's title.
  final int games;

  /// The seconds the pick lasts in all, the dial ring's full circle.
  final int totalSeconds;

  /// The seconds of the lock-in hold, 5 down to 1, shown as "Building in" over the map; null when no hold runs.
  final int? holdSeconds;

  /// Called as the reveal shows each tile, for its sound, or null for none.
  final void Function(RevealStep step)? onRevealStep;

  @override
  Widget build(BuildContext context) {
    final start = before;
    final steps = revealSteps;
    final names = nameOf;
    final colors = colorOf;
    final isRevealing = reveal != null && start != null && steps != null && names != null && colors != null;
    final hud = CityHudInfo(
      secondsLeft: secondsLeft,
      totalSeconds: totalSeconds,
      game: game,
      games: games,
      locked: seats.where((s) => s.locked).length,
      seats: seats.length,
      isReveal: reveal != null,
    );
    Widget map(double bodyPx) => KeyedSubtree(
      key: const Key('stopMap'),
      child: Stack(
        children: [
          Positioned.fill(
            child: FrameRateGate(
              child: isRevealing
                  ? StopRevealMap(steps: steps, before: start, nameOf: names, colorOf: colors, onStep: onRevealStep)
                  : CityMapView(snapshot: snapshot, colorOf: colors),
            ),
          ),
          Positioned.fill(child: CityHud(info: hud)),
          // Drawn last and outside the frame-rate gate: nothing covers it, and it repaints each second.
          if (holdSeconds != null)
            Positioned.fill(
              child: ClipRect(
                child: IgnorePointer(
                  child: StopCountdownOverlay(key: const Key('stopCountdown'), seconds: holdSeconds!, bodyPx: bodyPx),
                ),
              ),
            ),
        ],
      ),
    );
    final column = StopSeatColumn(
      seats: seats,
      reveal: reveal,
      tileCost: snapshot.rules.tileCost,
      gateLines: gateLines,
    );
    final panel = localPanel;
    final slot = panel == null ? null : SizedBox(key: const Key('stopLocalPanel'), width: _localPanelPx, child: panel);
    final info = HostFrameInfo.maybeOf(context);
    // Thumby's side column is the frame's spare width: the body keeps out of it so the shop panel never lies there.
    final thumbyPad = slot != null && info != null && info.thumbySpot == ThumbySpot.side ? info.extraW : 0.0;
    return Padding(
      padding: EdgeInsets.only(right: thumbyPad),
      child: LayoutBuilder(
        builder: (context, constraints) => _layout(constraints, map(constraints.maxHeight), column, slot),
      ),
    );
  }

  /// The map and seats side by side, or stacked when the body is narrow; the shop [slot] goes on the right when
  /// there is one.
  Widget _layout(BoxConstraints body, Widget map, StopSeatColumn column, Widget? slot) {
    final isNarrow = body.maxWidth < _narrowBodyPx;
    if (slot == null) {
      if (isNarrow) return _leftOf(_mapOver(map, column, body.maxHeight));
      return Row(
        children: [
          Expanded(child: _leftOf(map)),
          const SizedBox(width: ToySizes.space16),
          SizedBox(width: _seatColumnPx, child: column),
        ],
      );
    }
    if (isNarrow) {
      final seatsAndShop = Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: column),
          const SizedBox(width: ToySizes.space8),
          slot,
        ],
      );
      return _leftOf(
        Column(
          children: [
            Expanded(flex: _narrowMapFlex, child: map),
            const SizedBox(height: ToySizes.space8),
            Expanded(flex: _narrowSeatsFlex, child: seatsAndShop),
          ],
        ),
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: _leftOf(_mapOver(map, column, body.maxHeight))),
        const SizedBox(width: ToySizes.space16),
        slot,
      ],
    );
  }

  /// [child] with the banner, if any, stood above it in the left column.
  Widget _leftOf(Widget child) {
    final head = banner;
    // The banner stands above whatever the left column holds; the map gives up the height it takes.
    if (head == null) return child;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: ToySizes.space8),
          child: head,
        ),
        Expanded(child: child),
      ],
    );
  }

  /// The map with [column] under it: the seats take the height they measure first, up to what leaves the map
  /// [_minMapShare] of the [bodyPx] tall body; the map takes the rest.
  Widget _mapOver(Widget map, StopSeatColumn column, double bodyPx) => LayoutBuilder(
    builder: (context, constraints) {
      final maxSeatsPx = math.max(0.0, constraints.maxHeight - ToySizes.space8 - _minMapShare * bodyPx);
      final seatsPx = math.min(column.heightPx(context, constraints.maxWidth, maxSeatsPx), maxSeatsPx);
      return Column(
        children: [
          Expanded(child: map),
          const SizedBox(height: ToySizes.space8),
          SizedBox(height: seatsPx, child: column),
        ],
      );
    },
  );
}
