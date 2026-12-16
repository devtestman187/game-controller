/// The fixed colors of the clay Rally car and scenery, in one place (G7). Values and comments are the ones the car and
/// scenery files used before the move; no value changed. The board lint allows literals in files named "palette".
library;

import 'dart:ui' show Color;

// The car (rally_clay_car.dart).
const rallyClayTyre = Color(0xFF2E2A4A);
const rallyClayHub = Color(0xFFFFF0C8);
const rallyClayBrass = Color(0xFFE3AE3E);
const rallyClayLampGlow = Color(0xFFFFD27A);
const rallyClayLampNight = Color(0xFFFFF4D0);
const rallyClayCheek = Color(0xFFFF7FA8);
const rallyClayPaper = Color(0xFFFFF0DC);
const rallyClayPaperShade = Color(0xFFF0D8B8);
const rallyClayNavy = Color(0xFF2B2A5A);
const rallyClayGold = Color(0xFFFFE08A);
const rallyClayWhite = Color(0xFFFFFFFF);

/// The night outline: the paper cream mixed halfway toward the ink, the darkest mix that keeps at least 3:1 against
/// the night road (measured 3.045:1 against `rallyV7RoadNight`).
const rallyClayNightRim = Color(0xFF8F8391);
const rallyClayCpuGrey = Color(0xFF9A9A9A);

// The scenery (rally_clay_scenery.dart).
const rallyClayTrunk = Color(0xFF8A5A3A);
const rallyClayLeafLight = Color(0xFF66C46C);
const rallyClayLeafDark = Color(0xFF2F9158);
const rallyClayBushLight = Color(0xFF5BBE6A);
const rallyClayBushDark = Color(0xFF2A8A52);
const rallyClayFlowerPink = Color(0xFFFF7FB0);
const rallyClayFlowerYellow = Color(0xFFFFD84A);
const rallyClayFlowerWhite = Color(0xFFFFF6EA);
const rallyClayFlowerLavender = Color(0xFFB79BFF);
const rallyClayCream = Color(0xFFFFF6EA);
const rallyClayOrange = Color(0xFFE8803A);
const rallyClayInk = Color(0xFF3A2A22);

/// The lamp head at night: lit gold.
const rallyClayLampLitGold = Color(0xFFFFD84A);

/// The hen's comb and beak.
const rallyClayCombRed = Color(0xFFE5484D);
const rallyClayBeakOrange = Color(0xFFFFA83A);
