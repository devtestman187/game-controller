/// Every word the host's Bolts settings section shows, in one place like [NightSetupText]: short common words.
abstract final class BoltsText {
  static const title = 'Bolts';
  static const buildCost = 'Build cost';
  static const saveBonus = 'Save bonus';
  static const resetDefaults = 'Reset to default';
  static const placesTitle = 'Bolts per place';

  /// The label of the row for finishing in [place] (1 is first).
  static String place(int place) => 'Place $place';

  static const minusHint = 'Fewer';
  static const plusHint = 'More';
}
