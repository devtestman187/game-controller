import 'package:connection/connection.dart';
import 'package:flutter/widgets.dart';
import 'package:toy_look/toy_look.dart';

import '../city/stop_controller.dart';
import '../text/shop_text.dart';
import 'gate_banner.dart';

/// The seat (0 to 7) a face is drawn for: the player's number less one, seat 0 for a player not on the roster.
int stopSeatOf(GamePlayer? player) => ((player?.number ?? 1) - 1).clamp(0, 7);

/// The gate banner, in pictures: the picker's face, an arrow and the closed bridge while the pick is open; the closed
/// bridge and the rival's face once the gate is placed (the build); else null. The caller leaves it out at the reveal.
/// The names and the old words stay in the semantics label.
Widget? stopBanner(StopController controller, Map<String, GamePlayer> players, String Function(String) nameOf) {
  final picker = controller.gatePicker;
  final target = controller.gateTarget;
  if (picker != null) {
    return GateIconBanner.picking(
      key: const Key('gateBanner'),
      label: '${ShopText.gatePickBanner(nameOf(picker))} ${ShopText.gateWhy(nameOf(picker), controller.roundNumber)}',
      seat: stopSeatOf(players[picker]),
      name: nameOf(picker),
    );
  }
  if (target != null) {
    return GateIconBanner.placed(
      key: const Key('gateBanner'),
      label: ShopText.gatePlaced(nameOf(target)),
      seat: stopSeatOf(players[target]),
      name: nameOf(target),
    );
  }
  return null;
}

/// The picker's badge color: their chosen character's, else the palette color of their number (0 when [player] is
/// not on the roster), the same expression the badge paints.
Color stopPickerColor(GamePlayer? player, ToyColors colors) {
  final number = player?.number ?? 0;
  final chosen = player?.character;
  final character = chosen == null ? null : ToyCharacter.of(chosen, number);
  return character?.colourIn(colors) ?? colors.player(number);
}
