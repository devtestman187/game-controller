import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../city/city_snapshot.dart';
import '../city/stop_controller.dart';
import '../night/city_night_provider.dart';
import '../night/city_stop_provider.dart';
import '../providers.dart';
import '../text/night_text.dart';
import 'city_stop_view.dart';
import 'local_shop_panel.dart';

/// How often the countdown is read again, in seconds: the view shows whole seconds.
const _countdownTick = Duration(seconds: 1);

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

  // The local player's pick, kept here because the round does not expose a held pick; it belongs to [_pickRound].
  ChoiceRound? _pickRound;
  String? _pickId;
  int _pickCount = 1;
  bool _isPickLocked = false;

  @override
  void initState() {
    super.initState();
    // The stop's own changes move the picks; the clock moves the countdown.
    _ticker = Timer.periodic(_countdownTick, (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stop = ref.watch(cityStopProvider);
    final night = ref.watch(cityNightProvider);
    if (stop == null || night == null) return const SizedBox.shrink();
    final players = {for (final p in ref.watch(gamePlayersProvider)) p.id: p};
    final locked = stop.controller.lockedIds;
    return CityStopView(
      snapshot: citySnapshot(night),
      secondsLeft: stop.controller.secondsLeft,
      seats: [
        for (final id in stop.controller.seatIds)
          StopSeat(
            id: id,
            name: NightText.playerName(players[id]?.nickname, players[id]?.number ?? 0),
            locked: locked.contains(id),
          ),
      ],
      reveal: stop.reveal,
      localPanel: _localPanel(stop.controller, players),
    );
  }

  /// The host phone's own shop while the round is open, or null when no local player sits at this stop.
  Widget? _localPanel(StopController controller, Map<String, GamePlayer> players) {
    final round = controller.round;
    if (round == null || round.isClosed) return null;
    final id = round.players.where((p) => round.localPlayers.contains(p) && _isOnHostScreen(players[p])).firstOrNull;
    if (id == null) return null;
    if (!identical(_pickRound, round)) {
      _pickRound = round;
      _pickId = null;
      _pickCount = 1;
      _isPickLocked = false;
    }
    return LocalShopPanel(
      cards: round.cardsFor(id),
      pickedId: _pickId,
      pickedCount: _pickCount,
      locked: _isPickLocked,
      onPick: (cardId, count) => _store(round, id, pickId: cardId, count: count, locked: false),
      onLock: () {
        final held = _pickId;
        if (held != null) _store(round, id, pickId: held, count: _pickCount, locked: true);
      },
      onChange: () => _store(round, id, pickId: _pickId, count: _pickCount, locked: false),
    );
  }

  /// A TV host's keyboard player and the host phone's own player both sit at the host screen, so both get the shop.
  static bool _isOnHostScreen(GamePlayer? p) => p != null && (p.local || p.ownPlayer);

  void _store(ChoiceRound round, String id, {required String? pickId, required int count, required bool locked}) {
    if (round.isClosed) return;
    round.pick(id, pickId: pickId, count: count, locked: locked);
    setState(() {
      _pickId = pickId;
      _pickCount = count;
      _isPickLocked = locked;
    });
  }
}
