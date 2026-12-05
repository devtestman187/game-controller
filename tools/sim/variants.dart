/// The tune5 study variants: each is the shipping night with the one change its doc names (see [variantRules]). These
/// are study rules under test; the shipping [CityRules] is only read.
import '../../packages/party_host/lib/src/city/rules.dart';
import 'sim_rules.dart';

/// The study's variants. Each one changes only what its doc names, against the shipping night.
enum StudyVariant {
  /// V0: the app as it is.
  v0,

  /// V1: Save +1, so a save gives one Bolt (the app gives two).
  v1,

  /// V2: Save +2, only when the player can't afford a tile.
  v2,

  /// V4: at 5-8 players, one more road tile.
  v4,

  /// V5: at 5-8 players, the tile price is one Bolt more.
  v5,

  /// V6: at 5-8 players, places 5-8 earn 2 Bolts (4 in the last game). This pays 5th more than 4th (4th earns 1), an
  /// inverted order the stub bots do not react to.
  v6,

  /// V7: at 5-8 players, places 4-8 earn 2 Bolts (4 in the last game), so the pay order never inverts.
  v7,

  /// B: the baseline, V0 with only the Save rule changed to last place only.
  b,
}

/// The label of each variant, as the study reports it.
const variantNames = <StudyVariant, String>{
  StudyVariant.v0: 'V0',
  StudyVariant.v1: 'V1',
  StudyVariant.v2: 'V2',
  StudyVariant.v4: 'V4',
  StudyVariant.v5: 'V5',
  StudyVariant.v6: 'V6',
  StudyVariant.v7: 'V7',
  StudyVariant.b: 'B',
};

/// The rules of a night of [players] players under [variant]: the shipping night ([SimRules.forNight], with [kids] as
/// given) with only the change the variant names. The 5-8 player nights are those from the large-night price on.
SimRules variantRules(
  StudyVariant variant, {
  required int players,
  bool kids = false,
}) {
  final base = SimRules.forNight(
    CityRules.standard,
    players: players,
    kids: kids,
  );
  final largeNight = players >= CityRules.standard.largeNightFrom;
  return switch (variant) {
    StudyVariant.v0 => base,
    StudyVariant.v1 => base.copyWith(
      city: _cityCopy(base.city, saveBonus: base.city.saveBonus - 1),
    ),
    StudyVariant.v2 => base.copyWith(saveRule: SaveRule.unaffordableOnly),
    StudyVariant.v4 =>
      largeNight
          ? base.copyWith(
              city: _cityCopy(base.city, roadLength: base.city.roadLength + 1),
            )
          : base,
    StudyVariant.v5 =>
      largeNight
          ? base.copyWith(
              city: _cityCopy(
                base.city,
                tileCost: base.city.tileCost + 1,
                tileCostLargeNight: base.city.tileCostLargeNight + 1,
              ),
            )
          : base,
    StudyVariant.v6 =>
      largeNight
          ? base.copyWith(
              city: _cityCopy(
                base.city,
                placementBolts: _placesFrom(base.city, 4),
              ),
            )
          : base,
    StudyVariant.v7 =>
      largeNight
          ? base.copyWith(
              city: _cityCopy(
                base.city,
                placementBolts: _placesFrom(base.city, 3),
              ),
            )
          : base,
    StudyVariant.b => base.copyWith(saveRule: SaveRule.lastOnly),
  };
}

/// The place Bolts of [city] with every place from index [first] on (0-based, first place is 0) set to 2.
List<int> _placesFrom(CityRules city, int first) => [
  for (var i = 0; i < city.placementBolts.length; i++)
    i >= first ? 2 : city.placementBolts[i],
];

/// A copy of [city] with each given field replaced and every other field kept. It is built by the constructor, so a
/// field added to [CityRules] later is a compile error here, not a silent copy of the old value.
CityRules _cityCopy(
  CityRules city, {
  int? roadLength,
  int? tileCost,
  int? tileCostLargeNight,
  int? saveBonus,
  List<int>? placementBolts,
}) => CityRules(
  tileCost: tileCost ?? city.tileCost,
  tileCostSmallNight: city.tileCostSmallNight,
  tileCostLargeNight: tileCostLargeNight ?? city.tileCostLargeNight,
  largeNightFrom: city.largeNightFrom,
  placementBolts: placementBolts ?? city.placementBolts,
  lastGameMultiplier: city.lastGameMultiplier,
  saveBonus: saveBonus ?? city.saveBonus,
  buildCap: city.buildCap,
  roadLength: roadLength ?? city.roadLength,
  nightGames: city.nightGames,
  gateGame: city.gateGame,
  gatePickSeconds: city.gatePickSeconds,
  corners: city.corners,
  laneSuffix: city.laneSuffix,
  kidsPreset: city.kidsPreset,
);
