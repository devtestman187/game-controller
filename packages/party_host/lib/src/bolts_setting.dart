import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'city/rules.dart';
import 'prefs.dart';

/// The pref key of the build cost; absent while the build cost is the standard one.
const boltsBuildCostKey = 'bolts.buildCost';

/// The pref key of the save bonus; absent while it is the standard one.
const boltsSaveBonusKey = 'bolts.saveBonus';

/// The pref key of the Bolts for finishing in [place] (1 to [boltsPlaceCount]); absent while it is the standard one.
String boltsPlaceKey(int place) => 'bolts.place$place';

/// The finishing places that earn a tunable amount: places 1 to 8.
const boltsPlaceCount = 8;

/// The lowest build cost the setting allows.
const boltsBuildCostMin = 1;

/// The highest build cost the setting allows.
const boltsBuildCostMax = 10;

/// The lowest Bolts a finishing place may earn.
const boltsPlaceMin = 0;

/// The highest Bolts a finishing place may earn.
const boltsPlaceMax = 10;

/// The lowest save bonus the setting allows.
const boltsSaveBonusMin = 0;

/// The highest save bonus the setting allows.
const boltsSaveBonusMax = 5;

/// [base] with a night's own Bolts values in place, each clamped to the setting's bounds. [tileCost] sets the build
/// cost on every night size (the value a night already priced for its player count); [placeBolts] counts only when
/// it has as many places as [base]; [saveBonus] is the save bonus. A null or unfit value leaves [base]'s own.
CityRules withBoltsValues(CityRules base, {int? tileCost, List<int>? placeBolts, int? saveBonus}) {
  final cost = tileCost?.clamp(boltsBuildCostMin, boltsBuildCostMax);
  final fitsPlaces = placeBolts != null && placeBolts.length == base.placementBolts.length;
  return CityRules(
    tileCost: cost ?? base.tileCost,
    tileCostSmallNight: cost ?? base.tileCostSmallNight,
    tileCostLargeNight: cost ?? base.tileCostLargeNight,
    largeNightFrom: base.largeNightFrom,
    placementBolts: fitsPlaces
        ? List.unmodifiable([for (final bolts in placeBolts) bolts.clamp(boltsPlaceMin, boltsPlaceMax)])
        : base.placementBolts,
    lastGameMultiplier: base.lastGameMultiplier,
    saveBonus: saveBonus?.clamp(boltsSaveBonusMin, boltsSaveBonusMax) ?? base.saveBonus,
    buildCap: base.buildCap,
    roadLength: base.roadLength,
    nightGames: base.nightGames,
    gateGame: base.gateGame,
    gatePickSeconds: base.gatePickSeconds,
    corners: base.corners,
    laneSuffix: base.laneSuffix,
    kidsPreset: base.kidsPreset,
  );
}

/// The three tunable Bolts values of a night: the build cost, the Bolts per finishing place, and the save bonus.
/// A value never touched equals today's [CityRules.standard], so a host that never opens the settings sees no change.
final class BoltsSettings {
  /// Creates settings; [placeBolts] holds the Bolts for places 1 to [boltsPlaceCount], first place first.
  const BoltsSettings({this.buildCost, required this.placeBolts, required this.saveBonus});

  /// The standard values, read from [CityRules.standard] so the two cannot drift apart.
  factory BoltsSettings.standard() => BoltsSettings(
    placeBolts: List.unmodifiable(CityRules.standard.placementBolts.take(boltsPlaceCount)),
    saveBonus: CityRules.standard.saveBonus,
  );

  /// The Bolts a tile costs on every night, or null while the standard prices apply (3, and 2 on a night of 5 or more
  /// players).
  final int? buildCost;

  /// The Bolts for each finishing place of a round, place 1 first.
  final List<int> placeBolts;

  /// The Bolts a save adds.
  final int saveBonus;

  /// The build cost a stepper shows: the set one, or the standard small-night price while none is set.
  int get shownBuildCost => buildCost ?? CityRules.standard.tileCostSmallNight;

  /// [base] with these values in place. [base] is the standard rules; the night's player count prices it after.
  CityRules applyTo(CityRules base) {
    final cost = buildCost;
    return CityRules(
      tileCost: cost ?? base.tileCost,
      tileCostSmallNight: cost ?? base.tileCostSmallNight,
      tileCostLargeNight: cost ?? base.tileCostLargeNight,
      largeNightFrom: base.largeNightFrom,
      placementBolts: [...placeBolts, ...base.placementBolts.skip(placeBolts.length)],
      lastGameMultiplier: base.lastGameMultiplier,
      saveBonus: saveBonus,
      buildCap: base.buildCap,
      roadLength: base.roadLength,
      nightGames: base.nightGames,
      gateGame: base.gateGame,
      gatePickSeconds: base.gatePickSeconds,
      corners: base.corners,
      laneSuffix: base.laneSuffix,
      kidsPreset: base.kidsPreset,
    );
  }
}

/// The host's Bolts settings, saved on this device. A night reads them once, when it starts (see
/// CityNightNotifier.start); a night in progress keeps the values it started with.
final boltsSettingsProvider = NotifierProvider<BoltsSettingsNotifier, BoltsSettings>(BoltsSettingsNotifier.new);

/// The standard rules with the host's Bolts settings in place: what a new night plays by.
final boltsRulesProvider = Provider<CityRules>((ref) => ref.watch(boltsSettingsProvider).applyTo(CityRules.standard));

/// Loads the Bolts settings from the prefs (out-of-range values clamp), and saves each change.
class BoltsSettingsNotifier extends Notifier<BoltsSettings> {
  @override
  BoltsSettings build() {
    final prefs = ref.watch(prefsProvider);
    final standard = BoltsSettings.standard();
    final cost = prefs.getInt(boltsBuildCostKey);
    return BoltsSettings(
      buildCost: cost?.clamp(boltsBuildCostMin, boltsBuildCostMax),
      placeBolts: List.unmodifiable([
        for (var place = 1; place <= boltsPlaceCount; place++)
          (prefs.getInt(boltsPlaceKey(place)) ?? standard.placeBolts[place - 1]).clamp(boltsPlaceMin, boltsPlaceMax),
      ]),
      saveBonus: (prefs.getInt(boltsSaveBonusKey) ?? standard.saveBonus).clamp(boltsSaveBonusMin, boltsSaveBonusMax),
    );
  }

  /// Sets the build cost, kept between [boltsBuildCostMin] and [boltsBuildCostMax].
  void setBuildCost(int cost) {
    final value = cost.clamp(boltsBuildCostMin, boltsBuildCostMax);
    state = BoltsSettings(buildCost: value, placeBolts: state.placeBolts, saveBonus: state.saveBonus);
    unawaited(ref.read(prefsProvider).setInt(boltsBuildCostKey, value));
  }

  /// Sets the Bolts for finishing in [place] (1 to [boltsPlaceCount]), kept between [boltsPlaceMin] and
  /// [boltsPlaceMax]. Throws [RangeError] for another place.
  void setPlaceBolts(int place, int bolts) {
    RangeError.checkValueInInterval(place, 1, boltsPlaceCount, 'place');
    final value = bolts.clamp(boltsPlaceMin, boltsPlaceMax);
    final places = [...state.placeBolts]..[place - 1] = value;
    state = BoltsSettings(
      buildCost: state.buildCost,
      placeBolts: List.unmodifiable(places),
      saveBonus: state.saveBonus,
    );
    unawaited(ref.read(prefsProvider).setInt(boltsPlaceKey(place), value));
  }

  /// Sets the save bonus, kept between [boltsSaveBonusMin] and [boltsSaveBonusMax].
  void setSaveBonus(int bonus) {
    final value = bonus.clamp(boltsSaveBonusMin, boltsSaveBonusMax);
    state = BoltsSettings(buildCost: state.buildCost, placeBolts: state.placeBolts, saveBonus: value);
    unawaited(ref.read(prefsProvider).setInt(boltsSaveBonusKey, value));
  }

  /// Puts every Bolts value back to the standard one and forgets the saved ones.
  void resetToDefaults() {
    state = BoltsSettings.standard();
    final prefs = ref.read(prefsProvider);
    unawaited(prefs.remove(boltsBuildCostKey));
    unawaited(prefs.remove(boltsSaveBonusKey));
    for (var place = 1; place <= boltsPlaceCount; place++) {
      unawaited(prefs.remove(boltsPlaceKey(place)));
    }
  }
}
