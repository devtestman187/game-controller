/// Where the gate marker's pill sits on each road tile (M17 map3fix3).
library;

import 'dart:ui' show Offset;

/// One tile's pill anchor: its center's offset from the tile's center, in stage units, on the TV and tablet
/// (standard) and on the phone host, whose pill is taller.
typedef _Anchor = ({Offset standard, Offset phone});

/// The placeholder every tile holds until the anchor search (map3fix3 anchors1) replaces the table: straight
/// above the tile, clear of the token standing on it. The phone pill is taller, so it sits higher.
const _placeholder = (standard: Offset(0, -90), phone: Offset(0, -110));

/// The pill anchors of the 8 roads, tiles 0 to 4 of each: fixed per road and tile, never per frame.
const _anchors = <String, List<_Anchor>>{
  'cog-hill': [_placeholder, _placeholder, _placeholder, _placeholder, _placeholder],
  'candy-harbour': [_placeholder, _placeholder, _placeholder, _placeholder, _placeholder],
  'pepper-park': [_placeholder, _placeholder, _placeholder, _placeholder, _placeholder],
  'lantern-ridge': [_placeholder, _placeholder, _placeholder, _placeholder, _placeholder],
  'cog-hill-lane': [_placeholder, _placeholder, _placeholder, _placeholder, _placeholder],
  'candy-harbour-lane': [_placeholder, _placeholder, _placeholder, _placeholder, _placeholder],
  'pepper-park-lane': [_placeholder, _placeholder, _placeholder, _placeholder, _placeholder],
  'lantern-ridge-lane': [_placeholder, _placeholder, _placeholder, _placeholder, _placeholder],
};

/// The offset of the pill's center from the center of tile [tileIndex] of [roadId], in stage units; [phone] picks
/// the phone host's anchor. Throws [ArgumentError] for a road that does not exist and [RangeError] for a tile
/// outside 0 to 4.
Offset cityGateAnchor(String roadId, int tileIndex, {required bool phone}) {
  final tiles = _anchors[roadId] ?? (throw ArgumentError.value(roadId, 'roadId', 'is not a city road'));
  if (tileIndex < 0 || tileIndex >= tiles.length) {
    throw RangeError.range(tileIndex, 0, tiles.length - 1, 'tileIndex');
  }
  final anchor = tiles[tileIndex];
  return phone ? anchor.phone : anchor.standard;
}
