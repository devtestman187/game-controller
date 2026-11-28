import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../city/city_snapshot.dart';
import '../night/city_night_provider.dart';
import '../night/city_stop_provider.dart';
import '../providers.dart';
import '../text/night_text.dart';
import 'city_stop_view.dart';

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
    );
  }
}
