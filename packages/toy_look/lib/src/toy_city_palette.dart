import 'dart:ui' show Color;

import 'toy_light.dart';

/// The city map's fixed colours (docs/briefs/m17/map3/city-map-spec.md, section (c)): the backdrop, the
/// board, the paper and the props. The player colours and the mixing helpers sit below.
abstract final class CityPalette {
  /// The sticker shadow under pills, cards and tokens: rgba(10,6,30,.4).
  static const shadow = Color(0x660A061E);

  /// The outline and ink on every piece of the map.
  static const ink = Color(0xFF1E1646);

  /// The backdrop behind the board, and the glow at its centre.
  static const backdrop = Color(0xFF241C5E);
  static const backdropGlow = Color(0xFF3B2F8F);

  /// The checker of the board, and the tray the unbuilt tiles sit in.
  static const board = Color(0xFF30297A);
  static const tray = Color(0xFF3D3592);

  /// Paper, cream, and the tan and lavender lines.
  static const paper = Color(0xFFFFF6E3);
  static const cream = Color(0xFFFFEFD0);
  static const tan = Color(0xFFB3A285);
  static const lavender = Color(0xFF9289D6);

  /// The status marks: gold for the focus, green for good, red for bad, amber for a warning.
  static const gold = ToyLight.lampGold;
  static const good = Color(0xFF2FCB74);
  static const bad = Color(0xFFFF4D5E);
  static const warn = Color(0xFFFFB020);

  /// The water, the sky over the Plaza, and the wood of the bridge.
  static const sky = Color(0xFF7CC8F8);
  static const water = Color(0xFF4FB4F0);
  static const wood = Color(0xFFE0A458);
  static const woodDark = Color(0xFFC98A3E);

  /// The gate marker's pill fills: a soft red for a closed bridge, a soft green for an open one.
  static const gateClosedFill = Color(0xFFFFD9DE);
  static const gateOpenFill = Color(0xFFD5F5E3);

  static const _districtColours = <String, Color>{
    'cog': Color(0xFFFF8A1F),
    'candy': Color(0xFFFF5C8A),
    'pepper': Color(0xFF14C8A0),
    'lantern': Color(0xFFF2C200),
  };

  /// The colour of the district at [cornerId]. The corner ids in CityRules start with the district's
  /// name ('cog-hill' is Cog), so the name is the part before the first dash. An unknown corner is a bug
  /// in the board, so it throws rather than paint a guess.
  static Color districtColour(String cornerId) {
    final name = cornerId.split('-').first;
    return _districtColours[name] ?? (throw ArgumentError.value(cornerId, 'cornerId', 'not a district corner'));
  }
}

/// The sunny variant of the map's ground colors (the title's T1): a sky-blue backdrop, fresh green grass in a light and a
/// dark checker, and warm light grey roads. Everything else (district buildings, the Plaza, the props) keeps [CityPalette].
abstract final class CityDayPalette {
  /// The backdrop behind the board, and the glow at its centre.
  static const backdrop = Color(0xFF9ED8F5);
  static const backdropGlow = Color(0xFFC4E9FA);

  /// The light and dark squares of the grass checker.
  static const grassLight = Color(0xFF7ACB5A);
  static const grassDark = Color(0xFF63B94A);

  /// An unbuilt road tile, and the dashed inset drawn on it.
  static const road = Color(0xFFDDD7CD);
  static const roadInset = Color(0xFFB3AB9E);
}

/// The six player colours, in seat order: Blue, Orange, Purple, Teal, Pink, Yellow. The protocol keeps six
/// colour slots, so seats 6 and 7 repeat Blue and Orange.
const _playerColours = <Color>[
  Color(0xFF2E9BF0),
  Color(0xFFFF8A1F),
  Color(0xFFA66CFF),
  Color(0xFF14C8A0),
  Color(0xFFFF5C8A),
  Color(0xFFF2C200),
];

/// The colour of the player in [seat] (0 to 7): the six colours in turn, so seat 6 is Blue again.
Color cityPlayerColour(int seat) => _playerColours[seat % _playerColours.length];

/// [a] mixed toward [b] by [t]: 0 is [a], 1 is [b]. Colour.lerp is null only for a null input, which
/// cannot happen here, so [a] is the fallback.
Color cityMix(Color a, Color b, double t) => Color.lerp(a, b, t) ?? a;

/// [c] mixed toward white by [t].
Color cityLighten(Color c, double t) => cityMix(c, const Color(0xFFFFFFFF), t);

/// [c] mixed toward black by [t].
Color cityDarken(Color c, double t) => cityMix(c, const Color(0xFF000000), t);
