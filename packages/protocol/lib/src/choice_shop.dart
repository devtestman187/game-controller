part of 'messages.dart';

/// [value] when it is an int from [min] to [max], else null. The one range check of the lenient readers below.
int? _intIn(Object? value, int min, int max) => value is int && value >= min && value <= max ? value : null;

/// What a joined phone's shop needs beyond the cards (opening1b): the seat's Bolts, how many tiles it has built, the
/// road and where its token stands, and whether its next tile is gated. It rides on a build round's [ChoicesMessage]
/// as the optional `shop` block, about 80 bytes.
///
/// The block is read leniently: [tryFromJson] returns null for anything it cannot use, whatever the reason, so the
/// strict parse of the round around it never fails because of it (a failed parse closes the phone's link). A phone
/// that gets no block shows today's plain card list.
final class ChoiceShop {
  /// Groups what the shop shows. [byDefault] is true when the host chose for the seat.
  const ChoiceShop({
    required this.bolts,
    required this.tilesBuilt,
    required this.roadLength,
    required this.tokenIndex,
    this.nextTileGated = false,
    this.byDefault = false,
  });

  /// The most Bolts a seat shows.
  static const int maxBolts = 9999;

  /// The fewest tiles a road has.
  static const int minRoadLength = 2;

  /// The most tiles a road has.
  static const int maxRoadLength = 12;

  /// The seat's Bolts, 0 to [maxBolts].
  final int bolts;

  /// The tiles the seat has built, 0 to [roadLength].
  final int tilesBuilt;

  /// The tiles on the seat's road, [minRoadLength] to [maxRoadLength].
  final int roadLength;

  /// The tile the seat's token stands on, 0 to [roadLength].
  final int tokenIndex;

  /// Whether the seat's next tile is behind a closed gate.
  final bool nextTileGated;

  /// Whether the host chose the seat's card because the seat did not (written only when true).
  final bool byDefault;

  /// The block as the wire carries it; [byDefault] is left out unless true, so an older host's block is unchanged.
  Map<String, Object?> toJson() => {
    'bolts': bolts,
    'tilesBuilt': tilesBuilt,
    'roadLength': roadLength,
    'tokenIndex': tokenIndex,
    'nextTileGated': nextTileGated,
    if (byDefault) 'byDefault': true,
  };

  /// The block [json] holds, or null when it is not a usable block of this shape. Never throws: the catch-all is the
  /// documented boundary of a lenient block, so a surprise of any kind costs the block, not the link.
  static ChoiceShop? tryFromJson(Object? json) {
    try {
      return _read(json);
    } on Object {
      return null;
    }
  }

  static ChoiceShop? _read(Object? json) {
    if (json is! Map<Object?, Object?>) return null;
    final roadLength = _intIn(json['roadLength'], minRoadLength, maxRoadLength);
    final bolts = _intIn(json['bolts'], 0, maxBolts);
    if (roadLength == null || bolts == null) return null;
    final tilesBuilt = _intIn(json['tilesBuilt'], 0, roadLength);
    final tokenIndex = _intIn(json['tokenIndex'], 0, roadLength);
    final gated = json['nextTileGated'] ?? false;
    final byDefault = json['byDefault'] ?? false;
    if (tilesBuilt == null || tokenIndex == null || gated is! bool || byDefault is! bool) return null;
    return ChoiceShop(
      bolts: bolts,
      tilesBuilt: tilesBuilt,
      roadLength: roadLength,
      tokenIndex: tokenIndex,
      nextTileGated: gated,
      byDefault: byDefault,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ChoiceShop &&
      other.bolts == bolts &&
      other.tilesBuilt == tilesBuilt &&
      other.roadLength == roadLength &&
      other.tokenIndex == tokenIndex &&
      other.nextTileGated == nextTileGated &&
      other.byDefault == byDefault;

  @override
  int get hashCode => Object.hash(bolts, tilesBuilt, roadLength, tokenIndex, nextTileGated, byDefault);

  @override
  String toString() => 'ChoiceShop(${toJson()})';
}
