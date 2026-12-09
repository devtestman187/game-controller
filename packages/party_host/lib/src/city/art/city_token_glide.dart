/// A token gliding from one tile to another (startseq slice 4b): the map lobby's Plaza spots to the night's start roads at
/// the opening's start. Pure data; [CityOverlayPainter] reads it.
library;

import 'package:flutter/foundation.dart' show mapEquals;

/// A tile a token stood on: the tile [tile] of road [roadId].
typedef CityTokenSpot = ({String roadId, int tile});

/// How long the glide takes, in milliseconds.
const cityTokenGlideMs = 500;

/// The tiles tokens glide from, and how far each has come.
final class CityTokenGlide {
  const CityTokenGlide({required this.from, required this.progress});

  /// Where each player's token stood, by player id. A player not listed, or already on their tile, does not glide.
  final Map<String, CityTokenSpot> from;

  /// How far along the glide is, 0 (on [from]) to 1 (on the token's own tile).
  final double progress;

  @override
  bool operator ==(Object other) =>
      other is CityTokenGlide && other.progress == progress && mapEquals(other.from, from);

  @override
  int get hashCode =>
      Object.hash(progress, Object.hashAllUnordered(from.entries.map((e) => Object.hash(e.key, e.value))));
}
