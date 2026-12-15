import 'dart:ui' show Color;

/// The highest value a light may leave in any color byte (docs/design/lighting.md, section 2 item 4).
const toyLightChannelMax = 235;

/// The highest value of a light's own color: 8-bit blend rounding can add 1-2 levels, so it stops 3 below the cap.
const toyLightHaloMax = 232;

/// [c] with each of red, green and blue held to at most [toyLightHaloMax]; the alpha is kept.
Color toyLightClamp(Color c) => Color.from(
  alpha: c.a,
  red: c.r > toyLightHaloMax / 255 ? toyLightHaloMax / 255 : c.r,
  green: c.g > toyLightHaloMax / 255 ? toyLightHaloMax / 255 : c.g,
  blue: c.b > toyLightHaloMax / 255 ? toyLightHaloMax / 255 : c.b,
);

/// Every light, shadow and tint color the boards share (docs/design/lighting.md, section 3). Each value is the one the
/// city art used before this file existed; the values did not change when they moved here.
abstract final class ToyLight {
  /// The shadow violet: #3B3A8C at 35% (alpha 0x59 of 255). Day shadows and contact shadows use it.
  static const shadowViolet = Color(0x593B3A8C);

  /// Lamp gold: the color of a lit lamp that has no player's color, and the status gold.
  static const lampGold = Color(0xFFFFD23F);

  /// The wind-up key's brass.
  static const keyBrass = Color(0xFFD9A441);

  /// The big tree flowers by day (pink, yellow, coral, white).
  static const flowersDay = [Color(0xFFFF5FA2), Color(0xFFFFD23F), Color(0xFFFF6B4A), Color(0xFFFFFFFF)];

  /// The big tree flowers at night, each with its glow (pink, cyan, gold, violet).
  static const flowersNight = [Color(0xFFFF7AC8), Color(0xFF7DF9FF), Color(0xFFFFE66D), Color(0xFFB388FF)];

  /// The big tree's day trunk (wood), the same value City's trees use.
  static const trunkDay = Color(0xFF8A5A3A);

  /// The big tree's day leaves, dark to light: base, middle and highlight (City's trees use the same three).
  static const leavesDay = [Color(0xFF1E8F4A), Color(0xFF3FBF3F), Color(0xFF8FE04A)];

  /// The bush berry at night, with its soft halo.
  static const berryNight = Color(0xFFFFB3D9);

  /// The one night navy: the RGB every night tint, scrim and sky takes; alphas stay with each role.
  static const night = Color(0xFF121E4E);

  /// The night dusk tint over the map: the night navy at half opacity (alpha 0x80).
  static const nightTint = Color(0x80121E4E);

  /// The night scrim over the opening map: the night navy at about 55% opacity (alpha 0x8C).
  static const nightScrim = Color(0x8C121E4E);

  /// The night cast shadow of a big tree: the night navy at 55% (alpha 0x8C), never black.
  static const nightTreeShadow = Color(0x8C121E4E);
}
