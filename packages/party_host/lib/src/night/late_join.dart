import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import 'city_night_provider.dart';
import 'night_flow.dart';
import 'night_flow_controller.dart';

/// Lets the phones that joined after the City Rush night started into it: each connected, not-away player of the
/// roster who is not in the night yet, in roster order, while a start road is free. Returns the ids added; a ninth
/// phone finds no road and stays a watcher, with no error. Does nothing when no City Rush night runs. The callers
/// (a stop, a how-to card) decide that a game is still ahead.
List<String> admitLatePlayers(Ref ref) {
  final night = ref.read(cityNightProvider);
  if (night == null) return const [];
  final notifier = ref.read(cityNightProvider.notifier);
  final added = <String>[];
  for (final player in ref.read(gamePlayersProvider)) {
    if (player.away || night.playerIds.contains(player.id)) continue;
    if (!notifier.lateJoin(player.id)) break;
    added.add(player.id);
  }
  return added;
}

/// The night flow's event listener for the late-join entry: a how-to card admits, and so does a phone that joins while
/// a how-to card shows, so the joiner is in before that round's seats are read. [flow] is the controller the listener
/// belongs to.
void Function(NightEvent) admitAtHowTo(Ref ref, NightFlowController Function() flow) => (event) {
  final atCard = event is NightHowTo || (event is NightPlayerJoined && flow().flow.stage == NightStage.howTo);
  if (atCard) admitLatePlayers(ref);
};
