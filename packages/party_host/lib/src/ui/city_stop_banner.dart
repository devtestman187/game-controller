import 'package:connection/connection.dart';
import 'package:flutter/widgets.dart';
import 'package:toy_look/toy_look.dart';

import '../city/art/city_grid.dart' show citySeatOf;
import '../city/art/city_scene.dart' show CitySnapshot;
import '../city/stop_controller.dart';
import '../text/shop_text.dart';
import 'gate_banner.dart';

/// The seat (0 to 7) of each player's token on the map [snapshot] shows, by player id.
Map<String, int> cityTokenSeats(CitySnapshot snapshot) => {
  for (final token in snapshot.tokens) token.playerId: citySeatOf(token.roadId),
};

/// The seat (0 to 7) a player's face is drawn for, on every screen: the seat of the player's token on the map
/// ([tokenSeats], from [cityTokenSeats]), so the face matches the character on the map. Only a player with no token
/// gets their number less one (clamped), and seat 0 stands for a player not on the roster.
int faceSeatOf(GamePlayer? player, Map<String, int> tokenSeats) {
  if (player == null) return 0;
  return tokenSeats[player.id] ?? (player.number - 1).clamp(0, 7);
}

/// The gate banner, in pictures: the picker's face, an arrow and the closed bridge while the pick is open; the closed
/// bridge and the rival's face once the gate is placed (the build); else null. The caller leaves it out at the reveal.
/// The names and the old words stay in the semantics label. [tokenSeats] gives each face's seat ([cityTokenSeats]).
Widget? stopBanner(
  StopController controller,
  Map<String, GamePlayer> players,
  String Function(String) nameOf,
  Map<String, int> tokenSeats,
) {
  final picker = controller.gatePicker;
  final target = controller.gateTarget;
  if (picker != null) {
    return GateIconBanner.picking(
      key: const Key('gateBanner'),
      label: '${ShopText.gatePickBanner(nameOf(picker))} ${ShopText.gateWhy(nameOf(picker), controller.roundNumber)}',
      seat: faceSeatOf(players[picker], tokenSeats),
      name: nameOf(picker),
    );
  }
  if (target != null) {
    return GateIconBanner.placed(
      key: const Key('gateBanner'),
      label: ShopText.gatePlaced(nameOf(target)),
      seat: faceSeatOf(players[target], tokenSeats),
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

/// The player's character colour slot (1 to 6) for the map's roads, or null when [player] has no character chosen.
int? stopPickerSlot(GamePlayer? player) {
  final chosen = player?.character;
  return chosen == null ? null : ToyCharacter.of(chosen, player?.number ?? 0).colourSlot;
}
