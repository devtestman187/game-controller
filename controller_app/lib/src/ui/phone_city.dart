import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart' show CitySnapshot, ToyCharacter, ToyLook;

import '../providers.dart';

/// The colour of this phone's own player on the map: the character the host gave it, or null for the seat's colour.
Color? ownPlayerColor(WidgetRef ref, ToyLook look) {
  final character = ref.watch(clientStateProvider.select((s) => s.character));
  final number = ref.watch(clientStateProvider.select((s) => s.player));
  return character == null ? null : ToyCharacter.of(character, number ?? 1).colourIn(look.colors);
}

/// The colour slot (1 to 6) of this phone's own player, the character the host gave it; null for the seat's colour.
int? ownPlayerSlot(WidgetRef ref) {
  final character = ref.watch(clientStateProvider.select((s) => s.character));
  final number = ref.watch(clientStateProvider.select((s) => s.player));
  return character == null ? null : ToyCharacter.of(character, number ?? 1).colourSlot;
}

/// [snapshot] as the phone draws it: without the Bolts strip (the rail holds this player's Bolts, as joined-mockups
/// A1d draws no strip) and, with [onlyToken], with that one player's token alone (the opening frame, mock-up 4).
CitySnapshot phoneCitySnapshot(CitySnapshot snapshot, {String? onlyToken}) => CitySnapshot(
  board: snapshot.board,
  rules: snapshot.rules,
  tilesBuilt: snapshot.tilesBuilt,
  tokens: [
    for (final token in snapshot.tokens)
      if (onlyToken == null || token.playerId == onlyToken) token,
  ],
  bolts: null,
  hasRoadworks: snapshot.hasRoadworks,
);
