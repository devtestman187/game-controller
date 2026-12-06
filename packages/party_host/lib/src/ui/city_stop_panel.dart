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
import '../providers.dart';
import '../text/night_text.dart';
import '../text/shop_text.dart';
import 'city_stop_view.dart';
import 'gate_banner.dart';
import 'host_map_shop.dart';
import 'lobby_music.dart';
import 'local_road_strip.dart';
import 'local_shop_panel.dart';
import 'map_shop/map_shop_text.dart';
import 'stop_hold_ticker.dart';

/// How often the countdown is read again, in seconds: the view shows whole seconds.
const _countdownTick = Duration(seconds: 1);

/// The left column's width, in frame px, under which the banner's why line is cut to one row so the banner stays
/// short beside the countdown and the map.
const _wideLeftColumnPx = 900.0;

/// The stop on the TV (M17 stop3a): [CityStopView] fed from [cityStopProvider], the night's city and the roster.
/// Shows nothing while no stop or no night runs.
class CityStopPanel extends ConsumerStatefulWidget {
  /// Creates the panel.
  const CityStopPanel({super.key});

  @override
  ConsumerState<CityStopPanel> createState() => _CityStopPanelState();
}

class _CityStopPanelState extends ConsumerState<CityStopPanel> {
  Timer? _ticker;

  // Flips the "Building in" number on the hold's own second boundaries and ticks once for each number.
  late final _hold = StopHoldTicker(
    onFlip: () => mounted ? setState(() {}) : null,
    onNumber: (_) => _audio?.onEvent(CityAudioEvent.countdownTick),
  );

  // The host's music, held silent while the panel is up, and the host log.
  late final HostMusic _music;
  late final LogSink _log;

  // The TV's local player's pick, kept here because the round does not expose a held pick.
  final _pick = HostPick();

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
    // The stop has music of its own: the lobby's loop stays silent until the panel goes. Both are kept here, since
    // dispose can't read providers.
    _log = ref.read(logProvider).sink('host');
    _music = ref.read(lobbyMusicProvider)..holdSilent();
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
    try {
      _audio?.stop(fade: const Duration(milliseconds: 300));
    } catch (e) {
      // The sound engine restarted under the stop: its old handles are gone, and the panel must still let go.
      _log('Map stop music not stopped: $e');
    }
    _music.release();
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
    final hold = _hold.sync(stop.controller);
    final round = stop.controller.round;
    final seat = _hostSeat(stop.controller, players);
    // The host phone's own stop is the shared map-shop screen; the TV keeps its panel beside the map until map home.
    if (seat != null && round != null && !ref.watch(toyTvProvider)) {
      return HostMapShop(
        key: ValueKey(round),
        round: round,
        me: seat,
        pillText: MapShopText.afterGame(nameOf(seat), stop.controller.roundNumber, night.rules.nightGames),
        ownColor: _pickerColor(players[seat], ToyLookScope.of(context).colors),
        isGatePick: stop.controller.isGatePick,
        leftMs: () => (hold ?? stop.controller.secondsLeft) * Duration.millisecondsPerSecond,
        holdSeconds: hold,
        banner: _banner(stop.controller, players, nameOf),
        nameOf: nameOf,
      );
    }
    return CityStopView(
      snapshot: citySnapshot(night),
      secondsLeft: hold ?? stop.controller.secondsLeft,
      holdSeconds: hold,
      game: stop.controller.roundNumber,
      games: night.rules.nightGames,
      totalSeconds: (stop.controller.isGatePick ? gatePickDuration : stopDuration).inSeconds,
      seats: [
        for (final id in stop.controller.seatIds) StopSeat(id: id, name: nameOf(id), locked: locked.contains(id)),
      ],
      reveal: stop.reveal,
      before: stop.before,
      revealSteps: _stepsOf(stop),
      onRevealStep: (step) => audio.onEvents(cityStepEvents(step)),
      nameOf: nameOf,
      colorOf: (id) => _pickerColor(players[id], ToyLookScope.of(context).colors),
      localPanel: _localPanel(stop.controller, players, seat),
      // The banner stands for the pick and the build; at the reveal the seat list tells what happened instead.
      banner: stop.reveal == null ? _banner(stop.controller, players, nameOf) : null,
      gateLines: _gateLines(stop, players, nameOf),
    );
  }

  /// What the seat list says about the gate at the reveal, for everyone but a winner who sits at the host screen
  /// (their own view is unchanged); empty while the stop is open or when no gate pick began.
  List<String> _gateLines(CityStopState stop, Map<String, GamePlayer> players, String Function(String) nameOf) {
    final winner = stop.controller.gateWinner;
    final reveal = stop.reveal;
    if (reveal == null || winner == null || _isOnHostScreen(players[winner])) return const [];
    final target = stop.controller.gateTarget;
    return ShopText.gateRevealLine(
      picker: nameOf(winner),
      target: target == null ? null : nameOf(target),
      isOpened: reveal.any((r) => r.playerId == target && r.openedGate),
    );
  }

  /// Hands the stop's state to the music: the build loop while the picks are open, the theme (its lead swelling near
  /// the Plaza) and the reveal's sounds once they are shown, silence when the stop is over.
  void _sound(CityAudio audio, CityStopState? next) {
    if (next == null) return audio.stop(fade: const Duration(milliseconds: 300));
    final reveal = next.reveal;
    if (reveal == null) {
      _heardReveal = null;
      audio.setNearPlaza(false);
      return audio.startBuild();
    }
    final after = next.after;
    audio.setNearPlaza(after != null && cityNearPlaza(after));
    audio.startTheme();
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
      _steps = revealSteps(before: before, after: after, reveal: reveal);
    }
    return _steps;
  }

  /// The gate banner: who picks and why while the pick is open, the rival's name once the gate is placed (the build),
  /// else null. The caller leaves it out at the reveal.
  Widget? _banner(StopController controller, Map<String, GamePlayer> players, String Function(String) nameOf) {
    final picker = controller.gatePicker;
    final target = controller.gateTarget;
    final Widget Function(int? maxWhyLines) banner;
    if (picker != null) {
      banner = (maxWhyLines) => GateBanner(
        key: const Key('gateBanner'),
        headline: ShopText.gatePickBanner(nameOf(picker)),
        why: ShopText.gateWhy(nameOf(picker), controller.roundNumber),
        dotColor: _pickerColor(players[picker], ToyLookScope.of(context).colors),
        maxWhyLines: maxWhyLines,
      );
    } else if (target != null) {
      banner = (_) => GateBanner(key: const Key('gateBanner'), headline: ShopText.gatePlaced(nameOf(target)));
    } else {
      return null;
    }
    // The left column's width is what the banner gets, so the why line is cut to one row where that is narrow.
    return LayoutBuilder(
      builder: (context, constraints) => banner(constraints.maxWidth < _wideLeftColumnPx ? 1 : null),
    );
  }

  /// The picker's badge color: their chosen character's, else the palette color of their number (0 when [player] is
  /// not on the roster), the same expression the badge paints.
  Color _pickerColor(GamePlayer? player, ToyColors colors) {
    final number = player?.number ?? 0;
    final chosen = player?.character;
    final character = chosen == null ? null : ToyCharacter.of(chosen, number);
    return character?.colourIn(colors) ?? colors.player(number);
  }

  /// The player who sits at the host screen while the round is open, or null when none does.
  String? _hostSeat(StopController controller, Map<String, GamePlayer> players) {
    final round = controller.round;
    if (round == null || round.isClosed) return null;
    return round.players.where((p) => round.localPlayers.contains(p) && _isOnHostScreen(players[p])).firstOrNull;
  }

  /// The TV's own shop while the round is open, or null when no local player sits at this stop.
  Widget? _localPanel(StopController controller, Map<String, GamePlayer> players, String? id) {
    final round = controller.round;
    if (round == null || id == null) return null;
    _pick.sync(round);
    final night = ref.read(cityNightProvider);
    final isBuildPicked = _pick.id == stopBuildId && night != null && !night.nextTileGated(id);
    final owner = _pickerColor(players[id], ToyLookScope.of(context).colors);
    return LocalShopPanel(
      title: controller.isGatePick ? ShopText.gatePickTitle : ShopText.yourShop,
      bolts: night?.bolts(id),
      tilesLeft: night?.tilesLeft(id),
      road: night == null
          ? null
          : LocalRoadStrip(
              builtTiles: night.tilesBuilt(id),
              roadLength: night.rules.roadLength,
              tokenIndex: night.tokenOf(id)?.tilePosition ?? 0,
              plannedTiles: isBuildPicked ? _pick.count : 0,
              ownerColor: owner,
              tokenColor: owner,
            ),
      cards: round.cardsFor(id),
      pickedId: _pick.id,
      pickedCount: _pick.count,
      locked: _pick.locked,
      onPick: (cardId, count) => _store(round, id, pickId: cardId, count: count, locked: false),
      onLock: () {
        final held = _pick.id;
        if (held != null) _store(round, id, pickId: held, count: _pick.count, locked: true);
      },
      onChange: () => _store(round, id, pickId: _pick.id, count: _pick.count, locked: false),
    );
  }

  /// A TV host's keyboard player and the host phone's own player both sit at the host screen, so both get the shop.
  static bool _isOnHostScreen(GamePlayer? p) => p != null && (p.local || p.ownPlayer);

  void _store(ChoiceRound round, String id, {required String? pickId, required int count, required bool locked}) {
    if (_pick.store(round, id, pickId: pickId, count: count, locked: locked)) setState(() {});
  }
}
