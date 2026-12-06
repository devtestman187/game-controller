import 'dart:math' as math;

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:toy_look/toy_look.dart';

import '../city/art/city_grid.dart';
import '../city/art/city_map_view.dart';
import '../city/art/city_standing.dart';
import '../city/city_snapshot.dart';
import '../night/city_night_provider.dart';
import '../night/night_final.dart';
import '../night/night_state.dart';
import '../night/party_night.dart';
import '../providers.dart';
import '../text/map_home_text.dart';
import '../text/night_text.dart';
import '../text/shop_text.dart';
import 'city_hud_dial.dart';
import 'frame_rate_gate.dart';
import 'host_frame.dart';
import 'host_frame_screen.dart';
import 'map_home_header.dart';
import 'map_home_lines.dart';
import 'map_home_stop.dart';
import 'night_widgets.dart';
import 'stop_countdown_overlay.dart';
import 'stop_reveal_map.dart';

/// The City Rush night's map as the TV's home (map-home B4): the whole frame is the map, with the title pill, the chip
/// and results banner, the timer dial and the lock count while a [stop] runs, the rank or corner lines, and the stop's
/// "Building in" overlay. Between games, [stop] is null, and [footer] holds the way on until the wait bar and
/// "Start game N" replace it (B5). On the final map the crown line says why the champions won.
class MapHomeStage extends ConsumerWidget {
  /// Creates the stage; it reads the night, the roster and the final state itself.
  const MapHomeStage({super.key, this.stop, this.footer = const [], this.vote});

  /// The running stop, or null between games and on the final map.
  final MapHomeStop? stop;

  /// The night's vote strip, drawn in the banner's slot between games (B5 gives it one fixed height), or null.
  final Widget? vote;

  /// The way-on widgets at the lower right between games, in order (the next-game text, "Start now" or the game buttons,
  /// or "Back to games").
  final List<Widget> footer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final night = ref.watch(cityNightProvider);
    final party = ref.watch(partyNightProvider);
    if (night == null || party == null) return const SizedBox.shrink();
    final roster = ref.watch(gamePlayersProvider);
    final byId = {for (final p in roster) p.id: p};
    final isFinal = ref.watch(nightFinalProvider);
    final outcome = isFinal ? finalOutcome(party, night, roster) : null;
    final colors = ToyLookScope.of(context).colors;
    Color colorOf(String id) {
      final player = byId[id];
      final number = player?.number ?? 0;
      final chosen = player?.character;
      return (chosen == null ? null : ToyCharacter.of(chosen, number).colourIn(colors)) ?? colors.player(number);
    }

    String nameOf(String id) => NightText.playerName(byId[id]?.nickname, byId[id]?.number ?? 0);
    final snapshot = citySnapshot(night);
    final stop = this.stop;
    // The stop while its choices are still open: the lock marks and the lock count show only then.
    final open = stop != null && !stop.isReveal ? stop : null;
    final lines = [
      for (final s in cityStandings(snapshot))
        (
          standing: s,
          name: nameOf(s.playerId),
          number: byId[s.playerId]?.number ?? 0,
          character: byId[s.playerId]?.character,
          isLocked: open?.lockedIds.contains(s.playerId),
        ),
    ];
    final games = night.rules.nightGames;
    final game = stop?.game ?? party.round;
    final String line;
    if (outcome != null) {
      line = outcome.reason ?? MapHomeText.closestLeads;
    } else if (open != null) {
      line = open.seatCount <= _pillSeats
          ? MapHomeText.shopOnPhone
          : MapHomeText.lockedIn(open.lockedIds.length, open.seatCount);
    } else {
      line = MapHomeText.closestLeads;
    }
    final beforeMap = stop?.before;
    final steps = stop?.revealSteps;
    final Widget map = stop != null && stop.isReveal && beforeMap != null && steps != null
        ? StopRevealMap(steps: steps, before: beforeMap, nameOf: nameOf, colorOf: colorOf, onStep: stop.onRevealStep)
        : CityMapView(snapshot: snapshot, colorOf: colorOf);
    final results = open == null ? null : _winners(party, roster);
    final pixelRatio = (HostFrameInfo.maybeOf(context)?.scale ?? 1.0) * View.of(context).devicePixelRatio;
    return KeyedSubtree(
      key: stop == null ? const Key('mapHomeMap') : const Key('stopMap'),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stage = CityStage.fit(constraints.biggest);
          return Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(child: FrameRateGate(child: map)),
              if (isFinal)
                const Positioned.fill(
                  child: IgnorePointer(child: NightConfetti(key: Key('nightConfetti'))),
                ),
              MapHomeLines(stage: stage, lines: lines, pixelRatio: pixelRatio, isFinal: isFinal),
              MapHomeHeader(
                stage: stage,
                title: isFinal ? NightText.finalScores : MapHomeText.afterGame(game, games),
                line: line,
                lineKey: Key(isFinal ? 'mapHomeCrownLine' : 'mapHomeHeaderLine'),
                pixelRatio: pixelRatio,
              ),
              MapHomeChip(
                stage: stage,
                isLastRound: party.isNextRoundTheLast,
                results: results,
                pixelRatio: pixelRatio,
              ),
              if (vote != null)
                Positioned(
                  left: stage.origin.dx + 700 * stage.unit,
                  right: stage.origin.dx + 240 * stage.unit,
                  top: stage.origin.dy + 52 * stage.unit,
                  child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, child: vote),
                ),
              if (stop != null) ..._stopPieces(stage, stop, pixelRatio, constraints.maxHeight),
              if (stop == null && footer.isNotEmpty) _Footer(stage: stage, children: footer),
            ],
          );
        },
      ),
    );
  }

  /// At a stop with this many players or fewer the lock count has a pill of its own (T1a); beyond it the count is the
  /// header's second line (T1ba), because the corners hold the lines.
  static const _pillSeats = 4;

  /// The pieces only a running stop has: the gate banner, the dial, the lock count and the "Building in" overlay.
  List<Widget> _stopPieces(CityStage stage, MapHomeStop stop, double pixelRatio, double bodyPx) {
    final unit = stage.unit;
    final dial = mapHomeDialRect(stage);
    final digitsPx = math.max(44 * unit, 24 / pixelRatio);
    return [
      if (stop.banner != null)
        Positioned(
          left: stage.origin.dx + 700 * unit,
          width: 520 * unit,
          bottom: stage.origin.dy + 24 * unit,
          child: stop.banner!,
        ),
      Positioned.fromRect(
        rect: dial,
        child: IgnorePointer(
          child: CityHudDial(
            fraction: stop.isReveal || stop.totalSeconds <= 0 ? 0 : stop.secondsLeft / stop.totalSeconds,
            digits: stop.isReveal ? '0' : '${stop.secondsLeft}',
            digitsPx: digitsPx,
            unit: unit,
            digitsKey: const Key('stopTimer'),
          ),
        ),
      ),
      if (!stop.isReveal && stop.seatCount <= _pillSeats)
        Positioned(
          left: stage.origin.dx + 1445 * unit,
          top: stage.origin.dy + 940 * unit,
          width: 377 * unit,
          height: 80 * unit,
          child: IgnorePointer(
            child: _LockedPill(
              stage: stage,
              text: ShopText.lockedCount(stop.lockedIds.length, stop.seatCount),
              fontPx: math.max(36 * unit, 12 / pixelRatio),
            ),
          ),
        ),
      // Drawn last and outside the frame-rate gate: nothing covers it, and it repaints each second. Its size follows the
      // body the stop had under the old header and footer, so the digit keeps the pictures' share of the frame.
      if (stop.holdSeconds != null)
        Positioned.fill(
          child: ClipRect(
            child: IgnorePointer(
              child: StopCountdownOverlay(
                key: const Key('stopCountdown'),
                seconds: stop.holdSeconds!,
                bodyPx: math.max(0, bodyPx - hostFrameHeaderHeightPx - hostFrameFooterHeightPx),
              ),
            ),
          ),
        ),
    ];
  }

  /// The players who won the round just played, from the points it paid, or null when it paid nobody.
  static String? _winners(NightState party, List<GamePlayer> roster) {
    final rows = party.rows(roster).where((r) => r.roundPoints > 0).toList();
    if (rows.isEmpty) return null;
    final best = rows.fold(0, (most, r) => math.max(most, r.roundPoints));
    return MapHomeText.roundWon([
      for (final r in rows)
        if (r.roundPoints == best) NightText.playerName(r.nickname, r.number),
    ]);
  }
}

/// The lock count's pill at the lower right (T1a).
class _LockedPill extends StatelessWidget {
  const _LockedPill({required this.stage, required this.text, required this.fontPx});

  final CityStage stage;
  final String text;
  final double fontPx;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: CityPalette.paper,
      border: Border.all(color: CityPalette.ink, width: math.max(4 * stage.unit, 1)),
      borderRadius: BorderRadius.circular(40 * stage.unit),
      boxShadow: [BoxShadow(color: CityPalette.shadow, offset: Offset(0, 4 * stage.unit))],
    ),
    child: Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          key: const Key('mapHomeLocked'),
          maxLines: 1,
          style: ToyType.frame.button.copyWith(
            color: CityPalette.ink,
            fontSize: fontPx,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    ),
  );
}

/// The way on between games, at the lower right where the picture puts "Start game N", above the corner lines (B5 draws
/// the wait bar and the button there).
class _Footer extends StatelessWidget {
  const _Footer({required this.stage, required this.children});

  final CityStage stage;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Positioned(
    left: stage.origin.dx + 700 * stage.unit,
    right: stage.origin.dx + 96 * stage.unit,
    bottom: stage.origin.dy + 200 * stage.unit,
    height: 136 * stage.unit,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(width: ToySizes.space16),
            children[i],
          ],
        ],
      ),
    ),
  );
}
