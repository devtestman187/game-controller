/// What a stop gives the joined phones beyond the cards (opening1b): the shop block of a build round, and the two
/// defaults of a stop's night wiring. Pure functions of the night; nothing here sends.
library;

import 'dart:math' as math;

import 'package:protocol/protocol.dart';

import 'city_night.dart';

/// Answers whether a seat may see the choices capability's cards; every seat may by default.
bool allListChoices(String _) => true;

/// Names a player by their id, for a night wiring that has no better name.
String idAsName(String id) => id;

/// The shop block of [playerId]'s build round: the seat's Bolts, the tiles built, the road's length, where its token
/// stands and whether its next tile is gated. Null for a player the night has no token for, and when the rules'
/// road length is outside what the block carries, so a phone shows the plain cards then.
///
/// There is no default flag: the away grace equals the stop's length, so the host never sets a seat's pick by default
/// while the round is still open, and there is nothing to resend ([ChoiceShop.byDefault] stays false).
ChoiceShop? stopShop(CityNight night, String playerId) {
  final token = night.tokenOf(playerId);
  final roadLength = night.rules.roadLength;
  if (token == null || roadLength < ChoiceShop.minRoadLength || roadLength > ChoiceShop.maxRoadLength) return null;
  return ChoiceShop(
    bolts: math.min(night.bolts(playerId), ChoiceShop.maxBolts),
    tilesBuilt: night.tilesBuilt(playerId),
    roadLength: roadLength,
    tokenIndex: token.tilePosition,
    nextTileGated: night.nextTileGated(playerId),
  );
}
