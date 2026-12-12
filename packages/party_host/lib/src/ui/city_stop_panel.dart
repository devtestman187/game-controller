import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:toy_look/toy_look.dart';

import '../city/city_audio.dart';
import '../city/city_snapshot.dart';
import '../city/gate_round.dart';
import '../city/stop_cards.dart';
import '../city/stop_controller.dart';
import '../city/stop_reveal_steps.dart';
import '../look_providers.dart' show toyTvProvider;
import '../night/city_audio_provider.dart';
import '../night/city_night_provider.dart';
import '../night/city_stop_provider.dart';
import '../night/night_final.dart';
import '../providers.dart';
import '../text/night_text.dart';
import 'city_sentence.dart';
import 'city_stop_banner.dart';
import 'host_map_shop.dart';
import 'host_seat.dart';
import 'local_seat_rail.dart';
import 'map_home_stage.dart';
import 'map_home_stop.dart';
import 'map_shop/map_shop_text.dart';
import 'stop_hold_ticker.dart';

/// How often the countdown is read again, in seconds: the view shows whole seconds.
const _countdownTick = Duration(seconds: 1);

/// The stop on the TV (M17 stop3a): the map stage fed from [cityStopProvider], the night's city and the roster.
/// Shows nothing while no stop or no night runs.
class CityStopPanel extends ConsumerStatefulWidget {
  /// Creates the panel.
  const CityStopPanel({super.key});

  @override
  ConsumerState<CityStopPanel> createState() => _CityStopPanelState();
}

class _CityStopPanelState extends ConsumerState<CityStopPanel> {
  Timer? _ticker;

  // The pick of the player who sits at the screen: the rail changes it, and the map draws the tiles it would build.
  final _pick = HostPick();

  // Flips the "Building in" number on the hold's own second boundaries and ticks once for each number.
  late final _hold = StopHoldTicker(
    onFlip: () => mounted ? setState(() {}) : null,
    onNumber: (_) => _audio?.onEvent(CityAudioEvent.countdownTick),
  );

  // The host log.
  late final LogSink _log;

  // The stop's music and sounds, and whether the first state was handed to them.
  CityAudio? _audio;
  bool _audioStarted = false;
  List<StopReveal>? _heardReveal;

  // The reveal the cached steps were made for, and those steps.
  List<StopReveal>? _stepsReveal;
  List<RevealStep>? _steps;

  @override
  void initState() {
    super.initState();
    // The map's city theme plays under the stop ([CityThemeHold]); the panel only moves its lead. The log is kept
    // here, since dispose can't read providers.
    _log = ref.read(logProvider).sink('host');
    _log('Map stop opened');
    // The stop's own changes move the picks; the clock moves the countdown.
    _ticker = Timer.periodic(_countdownTick, (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _hold.dispose();
    _log('Map stop closed');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final CityAudio audio = ref.watch(cityAudioProvider);
    _audio = audio;
    ref.listen(cityStopProvider, (_, next) => _sound(audio, next));
    if (!_audioStarted) {
      _audioStarted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _sound(audio, ref.read(cityStopProvider));
      });
    }
    final stop = ref.watch(cityStopProvider);
    final night = ref.watch(cityNightProvider);
    if (stop == null || night == null) return const SizedBox.shrink();
    final players = {for (final p in ref.watch(gamePlayersProvider)) p.id: p};
    final locked = stop.controller.lockedIds;
    String nameOf(String id) => NightText.playerName(players[id]?.nickname, players[id]?.number ?? 0);
    // The seat a face is drawn for: the seat of the player's token on the map, as the rows and the tap card draw it;
    // null for a player not on the roster (the name).
    final tokenSeats = cityTokenSeats(citySnapshot(night, showBolts: false));
    int? seatOf(String id) => players[id] == null ? null : faceSeatOf(players[id], tokenSeats);
    final hold = _hold.sync(stop.controller);
    final round = stop.controller.round;
    final seat = _hostSeat(stop.controller, players);
    // The host phone's own stop is the shared map-shop screen; the TV keeps its panel beside the map until map home.
    if (seat != null && round != null && !ref.watch(toyTvProvider)) {
      return HostMapShop(
        key: ValueKey(round),
        round: round,
        me: seat,
        pillParts: sentenceParts([
          SentenceName(nameOf(seat), seatOf(seat)),
        ], (n) => MapShopText.afterGame(n[0], stop.controller.roundNumber, night.rules.nightGames)),
        ownColor: stopPickerColor(players[seat], ToyLookScope.of(context).colors),
        ownSlot: stopPickerSlot(players[seat]),
        isGatePick: stop.controller.isGatePick,
        leftMs: () => (hold ?? stop.controller.secondsLeft) * Duration.millisecondsPerSecond,
        holdSeconds: hold,
        banner: _banner(stop.controller, players, nameOf, tokenSeats),
        nameOf: nameOf,
        seatOf: seatOf,
      );
    }
    final totalSeconds = (stop.controller.isGatePick ? gatePickDuration : stopDuration).inSeconds;
    // The banner stands for the pick and the build; at the reveal the map tells what happened instead.
    final banner = stop.reveal == null ? _banner(stop.controller, players, nameOf, tokenSeats) : null;
    // Every stop is the map stage. A player who sits at the screen (a TV's keyboard player, the host phone showing the TV
    // look) has the shared shop rail beside it while the round is open (map-home B9).
    if (seat != null && round != null) _pick.sync(round);
    return MapHomeStage(
      // The seat's Build pick is drawn on the map as planned tiles, as the joined phone's map shop draws it.
      plan: seat == null || round == null
          ? null
          : localSeatPlan(night, _pick, seat, isGatePick: stop.controller.isGatePick),
      seatRail: seat == null || round == null
          ? null
          : LocalSeatRail(
              key: ValueKey(round),
              round: round,
              me: seat,
              pick: _pick,
              onChanged: () => setState(() {}),
              isGatePick: stop.controller.isGatePick,
              leftMs: () => (hold ?? stop.controller.secondsLeft) * Duration.millisecondsPerSecond,
              seatOf: seatOf,
            ),
      stop: MapHomeStop(
        game: stop.controller.roundNumber,
        secondsLeft: hold ?? stop.controller.secondsLeft,
        totalSeconds: totalSeconds,
        lockedIds: locked,
        seatCount: stop.controller.seatIds.length,
        holdSeconds: hold,
        isReveal: stop.reveal != null,
        before: stop.before,
        revealSteps: _stepsOf(stop),
        onRevealStep: (step) => audio.onEvents(cityStepEvents(step)),
        banner: banner,
        saverIds: revealSavers(stop.reveal),
        roadCrew: revealRoadCrew(stop.reveal),
        // A gate winner who sits at the host screen just picked the rival: their own view has no line (as before).
        gateParts: isOnHostScreen(players[stop.controller.gateWinner]) ? null : revealGateParts(stop, nameOf, seatOf),
      ),
    );
  }

  /// Hands the stop's state to the music. The theme plays all along under the map ([CityThemeHold]) and is never
  /// started or stopped here: the picks keep it as it is, the reveal brings its lead in (swelling near the Plaza) and
  /// plays the reveal's sounds, and after the reveal the lead goes back down (the night's final map keeps it up).
  void _sound(CityAudio audio, CityStopState? next) {
    final reveal = next?.reveal;
    if (next == null || reveal == null) {
      _heardReveal = null;
      audio.setNearPlaza(false);
      audio.setLeadUp(next == null && ref.read(nightFinalProvider));
      return;
    }
    final after = next.after;
    audio.setNearPlaza(after != null && cityNearPlaza(after));
    audio.setLeadUp(true);
    if (!identical(_heardReveal, reveal)) {
      _heardReveal = reveal;
      audio.onEvents(cityRevealEvents(reveal));
    }
  }

  /// The reveal's steps, worked out once per reveal so a repaint does not restart the map's timers; null while
  /// the stop is open or the boards are missing.
  List<RevealStep>? _stepsOf(CityStopState stop) {
    final reveal = stop.reveal;
    final before = stop.before;
    final after = stop.after;
    if (reveal == null) {
      // The stop is open again or over: the last reveal's steps and boards are no longer needed.
      _stepsReveal = null;
      _steps = null;
      return null;
    }
    if (before == null || after == null) return null;
    if (!identical(_stepsReveal, reveal)) {
      _stepsReveal = reveal;
      // The map home draws no Bolts strip, so the steps' frames carry none.
      _steps = revealSteps(before: before.withoutBolts(), after: after.withoutBolts(), reveal: reveal);
    }
    return _steps;
  }

  /// The gate banner in pictures: who picks while the pick is open, the rival's face once the gate is placed (the build),
  /// else null. The caller leaves it out at the reveal.
  Widget? _banner(
    StopController controller,
    Map<String, GamePlayer> players,
    String Function(String) nameOf,
    Map<String, int> tokenSeats,
  ) => stopBanner(controller, players, nameOf, tokenSeats);

  /// The player who sits at the host screen while the round is open, or null when none does.
  String? _hostSeat(StopController controller, Map<String, GamePlayer> players) {
    final round = controller.round;
    if (round == null || round.isClosed) return null;
    return round.players.where((p) => round.localPlayers.contains(p) && isOnHostScreen(players[p])).firstOrNull;
  }
}
