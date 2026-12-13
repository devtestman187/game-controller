import 'dart:math' as math;

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:toy_look/toy_look.dart';

import '../city/art/city_grid.dart';
import '../city/art/city_map_view.dart';
import '../city/art/city_plan.dart';
import '../city/art/city_standing.dart';
import '../city/city_snapshot.dart';
import '../look_providers.dart';
import '../night/city_night_provider.dart';
import '../night/night_final.dart';
import '../night/night_state.dart';
import '../night/night_vote.dart';
import '../night/party_night.dart';
import '../providers.dart';
import '../text/map_home_text.dart';
import '../text/night_text.dart';
import '../text/shop_text.dart';
import 'city_hud.dart';
import 'city_hud_dial.dart';
import 'city_stop_banner.dart' show cityTokenSeats, faceSeatOf;
import 'frame_rate_gate.dart';
import 'host_frame.dart';
import 'host_frame_screen.dart';
import 'map_home_header.dart';
import 'map_home_lines.dart';
import 'map_home_locked_pill.dart';
import 'map_home_reveal.dart';
import 'map_home_stop.dart';
import 'map_home_thumby.dart';
import 'map_home_vote_strip.dart';
import 'night_widgets.dart';
import 'phone_extra_lines.dart';
import 'stop_countdown_overlay.dart';

/// The gate banner's width in stage units on a small TV (else 520), and the stage unit its bottom edge stands at there.
const _tvBannerUnits = 1000.0;
const _tvBannerBottomUnits = 845.0;

/// The City Rush night's map as the TV's home (map-home B4): the whole frame is the map, with the title pill, the chip
/// and results banner, the timer dial, the lock count and the legend while a [stop] runs, the rank or corner lines, and
/// the stop's "Building in" overlay. At the reveal the map shows the new tiles, the overtake and the gate's result (B6).
/// Between games, [stop] is null, [hasVote] puts the vote strip in the banner's slot, and [wayOn] draws the way on at the
/// lower right (B5). On the final map the crown line says why the champions won.
class MapHomeStage extends ConsumerStatefulWidget {
  /// Creates the stage; it reads the night, the roster and the final state itself.
  const MapHomeStage({super.key, this.stop, this.wayOn, this.hasVote = false, this.seatRail, this.plan});

  /// The tiles the seat at this screen has planned with its Build pick (drawn with "Up to here"), or null for none.
  final CityPlan? plan;

  /// The shop rail of a player who sits at this screen, drawn at the right with the stage left of it; null for none.
  final Widget? seatRail;

  /// The running stop, or null between games and on the final map.
  final MapHomeStop? stop;

  /// Whether the vote strip has its place in the banner slot (between games); while a vote is open it takes the place of
  /// the chip and the results banner.
  final bool hasVote;

  /// Draws the way on between games on [stage], or null for none; it returns a child of the stage's stack.
  final Widget Function(CityStage stage, double pixelRatio)? wayOn;

  @override
  ConsumerState<MapHomeStage> createState() => _MapHomeStageState();
}

class _MapHomeStageState extends ConsumerState<MapHomeStage> {
  /// How far the reveal has got, told by [MapHomeReveal].
  final _progress = ValueNotifier<MapHomeRevealProgress?>(null);

  /// At a stop with this many players or fewer the lock count has a pill of its own (T1a); beyond it the count is the
  /// header's second line (T1ba), because the corners hold the lines.
  static const _pillSeats = 4;

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final night = ref.watch(cityNightProvider);
    final party = ref.watch(partyNightProvider);
    if (night == null || party == null) return const SizedBox.shrink();
    final mapTime = ref.watch(lookSettingsProvider).mapTime;
    final roster = ref.watch(gamePlayersProvider);
    final byId = {for (final p in roster) p.id: p};
    final isFinal = ref.watch(nightFinalProvider);
    final outcome = isFinal ? finalOutcome(party, night, roster) : null;
    final isVoting = widget.hasVote && ref.watch(nightVoteProvider) != null;
    final colors = ToyLookScope.of(context).colors;
    Color colorOf(String id) {
      final player = byId[id];
      final number = player?.number ?? 0;
      final chosen = player?.character;
      return (chosen == null ? null : ToyCharacter.of(chosen, number).colourIn(colors)) ?? colors.player(number);
    }

    // The colour slot (1 to 6) a player chose, for the roads' colours; null when no character is chosen.
    int? slotOf(String id) {
      final chosen = byId[id]?.character;
      return chosen == null ? null : ToyCharacter.of(chosen, byId[id]?.number ?? 0).colourSlot;
    }

    String nameOf(String id) => NightText.playerName(byId[id]?.nickname, byId[id]?.number ?? 0);
    // The lines tell each player's Bolts, so the map draws no strip of them (picture T1ba has none).
    final snapshot = citySnapshot(night, showBolts: false);
    // Each face is the seat of the player's token on the map, as the tap card draws it (not the number less one).
    final tokenSeats = cityTokenSeats(snapshot);
    // The seat a player's face is drawn for in a sentence: the same token seat as the rows.
    int? seatOf(String id) => byId[id] == null ? null : faceSeatOf(byId[id], tokenSeats);
    final stop = widget.stop;
    // The stop while its choices are still open: the lock marks and the lock count show only then.
    final open = stop != null && !stop.isReveal ? stop : null;
    final lines = [
      for (final s in cityStandings(citySnapshot(night)))
        (
          standing: s,
          name: nameOf(s.playerId),
          number: byId[s.playerId]?.number ?? 0,
          character: byId[s.playerId]?.character,
          isLocked: open?.lockedIds.contains(s.playerId),
        ),
    ];
    final beforeMap = stop?.before?.withoutBolts();
    final steps = stop?.revealSteps;
    final results = open == null ? null : _winners(party, roster);
    // Device dp per frame px, for the text floors: they are in logical px, so the device's pixel ratio stays out.
    final frameInfo = HostFrameInfo.maybeOf(context);
    final pixelRatio = frameInfo?.scale ?? 1.0;
    // On a TV (1280 logical px wide and up) the text floor is 2.5 percent of the screen's height, in logical px.
    final tvFloorLp = mapHomeTvFloorLp(context);
    // A full night on a narrow phone drops the reveal's gate sentence (owner, Dec 10).
    final dropsExtras = hidesExtraLines(context, lines.length);
    return MapHomeThumbyRoom(
      rail: widget.seatRail,
      child: KeyedSubtree(
        key: stop == null ? const Key('mapHomeMap') : const Key('stopMap'),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final stage = CityStage.fit(constraints.biggest);
            return ValueListenableBuilder<MapHomeRevealProgress?>(
              valueListenable: _progress,
              builder: (context, progress, _) {
                // The tiles are going down until the last one has held; a saver's pill and the gate come after.
                final tilesDown = stop != null && stop.isReveal && mapHomeRevealEnded(progress, steps);
                final String line;
                // City Rush's last game gets the bolt and "x2" after its words (lesstext M4).
                var lastGame = false;
                if (outcome != null) {
                  line = outcome.reason ?? MapHomeText.closestLeads;
                } else if (open != null) {
                  line = open.seatCount <= _pillSeats
                      ? MapHomeText.shopOnPhone
                      : MapHomeText.lockedIn(open.lockedIds.length, open.seatCount);
                } else if (stop != null && stop.isReveal && !tilesDown) {
                  line = MapHomeText.tilesGoingDown;
                } else if (isVoting && party.isNextRoundTheLast) {
                  line = NightText.lastGameBanner;
                  lastGame = true;
                } else {
                  line = MapHomeText.closestLeads;
                }
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    if (stop != null && stop.isReveal && beforeMap != null && steps != null)
                      Positioned.fill(
                        child: MapHomeReveal(
                          stage: stage,
                          before: beforeMap,
                          steps: steps,
                          nameOf: nameOf,
                          colorOf: colorOf,
                          progress: _progress,
                          showPills: stop.seatCount <= _pillSeats,
                          pixelRatio: pixelRatio,
                          gateParts: dropsExtras ? null : stop.gateParts,
                          crewLines: stop.crewParts(nameOf, seatOf),
                          seatCount: stop.seatCount,
                          seatOf: seatOf,
                          slotOf: slotOf,
                          // The coming game sets the board time, as the map around the reveal does (owner, Dec 12).
                          daylight: night.boardTimeFor(night.gamesPlayed, mapTime: mapTime),
                          onStep: stop.onRevealStep,
                        ),
                      )
                    else
                      Positioned.fill(
                        child: FrameRateGate(
                          child: CityMapView(
                            snapshot: snapshot,
                            colorOf: colorOf,
                            slotOf: slotOf,
                            plan: open == null ? null : widget.plan,
                            // The coming game (not yet applied, so its index is gamesPlayed) sets the board time.
                            daylight: night.boardTimeFor(night.gamesPlayed, mapTime: mapTime),
                          ),
                        ),
                      ),
                    if (isFinal)
                      const Positioned.fill(
                        child: IgnorePointer(child: NightConfetti(key: Key('nightConfetti'))),
                      ),
                    MapHomeLines(
                      stage: stage,
                      lines: lines,
                      pixelRatio: pixelRatio,
                      tvFloorLp: tvFloorLp == null ? null : tvFloorLp * 1.02,
                      isFinal: isFinal,
                      seats: tokenSeats,
                      notes: tilesDown ? stop.revealNotes(night.rules.saveBonus) : const {},
                    ),
                    MapHomeHeader(
                      stage: stage,
                      title: isFinal
                          ? NightText.finalScores
                          : MapHomeText.afterGame(stop?.game ?? party.round, night.rules.nightGames),
                      line: line,
                      lastGame: lastGame,
                      lockDots: open != null && open.seatCount > _pillSeats
                          ? MapHomeLockDotsSpec(
                              locked: open.lockedIds.length,
                              seats: open.seatCount,
                              floorPx: tvFloorLp == null ? 18.0 : tvFloorLp * 1.02,
                            )
                          : null,
                      lineKey: Key(isFinal ? 'mapHomeCrownLine' : 'mapHomeHeaderLine'),
                      pixelRatio: pixelRatio,
                    ),
                    if (!isVoting)
                      MapHomeChip(
                        stage: stage,
                        isLastRound: party.isNextRoundTheLast,
                        results: results,
                        pixelRatio: pixelRatio,
                        tvFloorLp: tvFloorLp == null ? null : tvFloorLp * 1.02,
                      ),
                    if (widget.hasVote) MapHomeVoteStrip(stage: stage, pixelRatio: pixelRatio),
                    if (stop != null) ..._stopPieces(stage, stop, pixelRatio, constraints.maxHeight, tvFloorLp),
                    if (stop == null && widget.wayOn != null) widget.wayOn!(stage, pixelRatio),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  /// The pieces only a running stop has: the gate banner, the dial, the lock count, the legend and the "Building in"
  /// overlay.
  List<Widget> _stopPieces(CityStage stage, MapHomeStop stop, double pixelRatio, double bodyPx, double? tvFloorLp) {
    final unit = stage.unit;
    // The text floor the pieces grow to: the phone's 14, or the TV's with a hair to spare.
    final floorLp = tvFloorLp == null ? 14.0 : tvFloorLp * 1.02;
    final dial = mapHomeDialRect(stage);
    final digitsPx = math.max(44 * unit, 24 / pixelRatio);
    final isOpen = !stop.isReveal;
    final fewSeats = stop.seatCount <= _pillSeats;
    // A small TV gives the gate's words a wider box that grows upward from a fixed bottom edge (above the Pepper Park
    // pill), so each of them stays within two lines at the TV floor and the banner never reaches the lock count's pill.
    final smallTv = mapHomeIsSmallTv(tvFloorLp, pixelRatio);
    final bannerUnits = smallTv ? _tvBannerUnits : 520.0;
    // On a phone with five or more players the four corner lines (two rows each, grown to the 14 px floor) fill both
    // columns, so the card stands in the free middle between them, its right edge just left of the right column.
    final crowdedPhone = tvFloorLp == null && stop.seatCount > _pillSeats;
    final bannerRightUnits = crowdedPhone ? 1226.0 : 1820.0;
    return [
      // The gate's words stand where picture T2-3 puts the gate result, at the lower right clear of the road.
      if (stop.banner != null)
        Positioned(
          left: stage.origin.dx + (bannerRightUnits - bannerUnits) * unit,
          width: bannerUnits * unit,
          top: smallTv ? null : stage.origin.dy + 655 * unit,
          bottom: smallTv ? bodyPx - (stage.origin.dy + _tvBannerBottomUnits * unit) : null,
          child: IgnorePointer(child: stop.banner!),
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
      if (isOpen && fewSeats)
        _grownAtFloor(
          rect: mapHomePlace(stage, const Rect.fromLTWH(1445, 940, 377, 80)),
          grow: _floorGrow(36 * unit, pixelRatio, floorLp),
          fromRight: true,
          child: MapHomeLockedPill(
            stage: stage,
            text: ShopText.lockedCount(stop.lockedIds.length, stop.seatCount),
            fontPx: 36 * unit,
          ),
        ),
      // The legend, at the lower left where picture T1a puts it, while the picks are open at four players or fewer.
      if (isOpen && fewSeats)
        _grownAtFloor(
          rect: mapHomePlace(stage, const Rect.fromLTWH(96, 880, 360, 146)),
          grow: _floorGrow(34 * unit, pixelRatio, floorLp),
          fromRight: false,
          child: CityHudLegend(stage: stage, fontPx: 34 * unit),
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

  /// How much a piece drawn with [designFontPx] text (frame px) must grow so its text reaches [floorLp] logical px (the
  /// phone's 14, or the TV's); 1 when it already does. The piece keeps its shape, so the words keep the room they had in the
  /// picture.
  static double _floorGrow(double designFontPx, double pixelRatio, double floorLp) =>
      math.max(1.0, (floorLp / pixelRatio) / designFontPx);

  /// [child], drawn for [rect] and scaled up by [grow] with its bottom edge kept, and its right edge kept when
  /// [fromRight] (else its left edge): it grows up and inward, away from the screen's corner.
  static Widget _grownAtFloor({
    required Rect rect,
    required double grow,
    required bool fromRight,
    required Widget child,
  }) {
    final width = rect.width * grow;
    final height = rect.height * grow;
    return Positioned(
      left: fromRight ? rect.right - width : rect.left,
      top: rect.bottom - height,
      width: width,
      height: height,
      child: IgnorePointer(
        child: FittedBox(
          fit: BoxFit.fill,
          child: SizedBox(width: rect.width, height: rect.height, child: child),
        ),
      ),
    );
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
