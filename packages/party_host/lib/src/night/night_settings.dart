import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:puzzle_game/puzzle_game.dart' show CatPreset, Chaos, Level;
import 'package:shared_preferences/shared_preferences.dart';

import '../prefs.dart';
import 'night_state.dart';

/// The quietest timer a night may set: 1.0 is the rules' own pace, so a night never runs faster than them.
const _timerScaleMin = 1.0;

/// The longest timer a night may set (three times the rules' own pace); a value past it is a broken save.
const _timerScaleMax = 3.0;

/// The timer a Kids night plays with: half as fast again, so younger players have time to act.
const _kidsTimerScale = 1.5;

/// The laps a Wind-Up Rally race may have: three, four or five.
const rallyLapChoices = <int>[3, 4, 5];

/// How much the rally's steering helps a driver: off, light (the default) or strong (the Kids preset).
enum RallySteeringHelp { off, light, strong }

/// How soon a Wind-Up Rally drift starts and reaches its first tier: quick, normal (the default, also on Kids) or slow.
enum RallyDrift { quick, normal, slow }

/// The Wind-Up Rally car speeds a night may set: 1x is the usual pace (the default, also on Kids), up to 5x.
const rallySpeedChoices = <double>[
  1.0, 1.25, 1.5, 1.75, 2.0, 2.25, 2.5, 2.75, 3.0, //
  3.25, 3.5, 3.75, 4.0, 4.25, 4.5, 4.75, 5.0,
];

/// The Wind-Up Rally car sizes a night may set: 100% is the usual size (the default, also on Kids), down to 50% in
/// steps of 10%. A smaller car makes the track effectively bigger.
const rallyCarSizeChoices = <double>[1.0, 0.9, 0.8, 0.7, 0.6, 0.5];

/// How the night picks each game (M17 plan n1h). The later batches fill in the rest; [host] is the host taps each
/// game.
enum NightPicker {
  host,

  /// The rule-based night director picks each game and says why; the default.
  director,

  shuffle,
  playlist,
  rotating,
  vote,
}

/// The party night's settings on this host (M17 plan n1h): how long a night is, which games it may play, how hard
/// they may be, how often the cat comes, how fast the timers run, and who picks each game. A night starts from these.
final class NightSettings {
  const NightSettings({
    this.length = NightLength.three,
    this.pool = const <String>{},
    this.difficultyMin = Level.easy,
    this.difficultyMax = Level.hard,
    this.chaos = Chaos.off,
    this.cat = CatPreset.lively,
    this.timerScale = _timerScaleMin,
    this.picker = NightPicker.director,
    this.cityRush = false,
    this.rallyLaps = 5,
    this.steeringHelp = RallySteeringHelp.light,
    this.drift = RallyDrift.normal,
    this.rallySpeed = 1.0,
    this.rallyCarSize = 1.0,
  }) : assert(timerScale >= _timerScaleMin && timerScale <= _timerScaleMax, 'the timer is 1.0 to 3.0'),
       assert(!cityRush || length == NightLength.five, 'a City Rush night is 5 games'),
       assert(rallyLaps == 3 || rallyLaps == 4 || rallyLaps == 5, 'the rally has 3, 4 or 5 laps'),
       // A const constructor cannot call rallySpeedChoices.contains, so this is the same list as a rule: 1x to 5x, on
       // a quarter (a double times 4 is exact here).
       assert(
         rallySpeed >= 1.0 && rallySpeed <= 5.0 && rallySpeed * 4 % 1 == 0,
         'the rally speed is 1x to 5x in steps of a quarter',
       ),
       // The same list as rallyCarSizeChoices, spelt out because a const constructor cannot call contains.
       assert(
         rallyCarSize == 1.0 ||
             rallyCarSize == 0.9 ||
             rallyCarSize == 0.8 ||
             rallyCarSize == 0.7 ||
             rallyCarSize == 0.6 ||
             rallyCarSize == 0.5,
         'the rally car size is 100% to 50% in steps of 10%',
       );

  /// The Kids preset: a short night of easy games, the cat calm, timers at 1.5 so younger players have time, and a
  /// Wind-Up Rally of three laps with strong steering help.
  static const kids = NightSettings(
    difficultyMax: Level.easy,
    chaos: Chaos.little,
    cat: CatPreset.calm,
    timerScale: _kidsTimerScale,
    rallyLaps: 3,
    steeringHelp: RallySteeringHelp.strong,
  );

  /// How many rounds the night plays.
  final NightLength length;

  /// The ids of the games the night may play; empty means every game.
  final Set<String> pool;

  /// The easiest level a game in the night may have.
  final Level difficultyMin;

  /// The hardest level a game in the night may have; never below [difficultyMin].
  final Level difficultyMax;

  /// What the cat does during the night's games.
  final Chaos chaos;

  /// How often the cat comes.
  final CatPreset cat;

  /// How fast the games' timers run, from 1.0 (the rules' pace) to 3.0.
  final double timerScale;

  /// How each game is picked.
  final NightPicker picker;

  /// Whether the night is City Rush: five games only, and the Bolts build a road to the Plaza. A Quick night (the
  /// default) keeps its three or five rounds.
  final bool cityRush;

  /// How many laps a Wind-Up Rally race has: 3, 4 or 5.
  final int rallyLaps;

  /// How much steering help a Wind-Up Rally race gives.
  final RallySteeringHelp steeringHelp;

  /// How soon a Wind-Up Rally drift starts and reaches tier 1.
  final RallyDrift drift;

  /// How fast the Wind-Up Rally cars drive: one of [rallySpeedChoices], 1.0 being the usual pace.
  final double rallySpeed;

  /// How big the Wind-Up Rally cars are drawn and hit: one of [rallyCarSizeChoices], 1.0 being the usual size.
  final double rallyCarSize;

  /// Whether these settings are the Kids preset. Who picks does not count (older saved Kids nights picked by host),
  /// and City Rush does not either: a Kids night can be City Rush, which forces five rounds, so the length is set to
  /// the Kids length before the comparison.
  bool get isKids => copyWith(picker: kids.picker, cityRush: false, length: cityRush ? kids.length : length) == kids;

  /// These settings with the named fields changed. While City Rush is on the length is five, whatever length is asked.
  NightSettings copyWith({
    NightLength? length,
    Set<String>? pool,
    Level? difficultyMin,
    Level? difficultyMax,
    Chaos? chaos,
    CatPreset? cat,
    double? timerScale,
    NightPicker? picker,
    bool? cityRush,
    int? rallyLaps,
    RallySteeringHelp? steeringHelp,
    RallyDrift? drift,
    double? rallySpeed,
    double? rallyCarSize,
  }) {
    // A const constructor cannot compare the levels by index, so the order is checked here.
    final min = difficultyMin ?? this.difficultyMin;
    final max = difficultyMax ?? this.difficultyMax;
    assert(min.index <= max.index, 'the easiest level is not above the hardest');
    final nextCityRush = cityRush ?? this.cityRush;
    return NightSettings(
      length: nextCityRush ? NightLength.five : (length ?? this.length),
      pool: pool ?? this.pool,
      difficultyMin: min,
      difficultyMax: max,
      chaos: chaos ?? this.chaos,
      cat: cat ?? this.cat,
      timerScale: timerScale ?? this.timerScale,
      picker: picker ?? this.picker,
      cityRush: nextCityRush,
      rallyLaps: rallyLaps ?? this.rallyLaps,
      steeringHelp: steeringHelp ?? this.steeringHelp,
      drift: drift ?? this.drift,
      rallySpeed: rallySpeed ?? this.rallySpeed,
      rallyCarSize: rallyCarSize ?? this.rallyCarSize,
    );
  }

  /// The settings as JSON, with enums by name and the pool sorted, so the saved form is the same each time.
  Map<String, Object?> toJson() => {
    'length': length.name,
    'pool': pool.toList()..sort(),
    'difficultyMin': difficultyMin.name,
    'difficultyMax': difficultyMax.name,
    'chaos': chaos.name,
    'cat': cat.name,
    'timerScale': timerScale,
    'picker': picker.name,
    'cityRush': cityRush,
    'rallyLaps': rallyLaps,
    'steeringHelp': steeringHelp.name,
    'drift': drift.name,
    'rallySpeed': rallySpeed,
    'rallyCarSize': rallyCarSize,
  };

  /// The settings saved as [json], or null when it is not a whole, valid set: a missing or wrong-typed field, an
  /// unknown enum name, a minimum level above the maximum, or a timer out of range. A save from before City Rush has
  /// no `cityRush` key, which reads as off; a `cityRush` that is not a bool is broken. Never throws.
  static NightSettings? tryFromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final length = _enumNamed(NightLength.values, json['length']);
    final difficultyMin = _enumNamed(Level.values, json['difficultyMin']);
    final difficultyMax = _enumNamed(Level.values, json['difficultyMax']);
    final chaos = _enumNamed(Chaos.values, json['chaos']);
    final cat = _enumNamed(CatPreset.values, json['cat']);
    final picker = _enumNamed(NightPicker.values, json['picker']);
    final rawPool = json['pool'];
    final timerScale = json['timerScale'];
    final cityRush = json.containsKey('cityRush') ? json['cityRush'] : false;
    // A save from before the rally settings has neither key, and reads as five laps and light steering help.
    final rallyLaps = json.containsKey('rallyLaps') ? json['rallyLaps'] : 5;
    final steeringHelp = json.containsKey('steeringHelp')
        ? _enumNamed(RallySteeringHelp.values, json['steeringHelp'])
        : RallySteeringHelp.light;
    // A save from before the Drift setting has no `drift` key, which reads as Normal.
    final drift = json.containsKey('drift') ? _enumNamed(RallyDrift.values, json['drift']) : RallyDrift.normal;
    if (length == null || difficultyMin == null || difficultyMax == null || chaos == null) return null;
    if (cat == null || picker == null || rawPool is! List<Object?> || timerScale is! num) return null;
    if (cityRush is! bool || rawPool.any((id) => id is! String)) return null;
    if (rallyLaps is! int || !rallyLapChoices.contains(rallyLaps) || steeringHelp == null) return null;
    if (drift == null) return null;
    // A save from before Car speed has no `rallySpeed` key, and a bad one is not a speed on the list: both read as
    // the usual pace, and the rest of the save is kept.
    final savedSpeed = json['rallySpeed'];
    final rallySpeed = savedSpeed is num && rallySpeedChoices.contains(savedSpeed.toDouble()) ? savedSpeed : 1.0;
    // A save from before Car size has no `rallyCarSize` key, and a bad one is not a size on the list: both read as
    // 100%, and the rest of the save is kept.
    final savedCarSize = json['rallyCarSize'];
    final rallyCarSize = savedCarSize is num && rallyCarSizeChoices.contains(savedCarSize.toDouble())
        ? savedCarSize.toDouble()
        : 1.0;
    // Written so that NaN, which compares false to everything, is also out of range.
    if (!(timerScale >= _timerScaleMin && timerScale <= _timerScaleMax)) return null;
    if (difficultyMin.index > difficultyMax.index) return null;
    return NightSettings(
      length: cityRush ? NightLength.five : length,
      pool: rawPool.whereType<String>().toSet(),
      difficultyMin: difficultyMin,
      difficultyMax: difficultyMax,
      chaos: chaos,
      cat: cat,
      timerScale: timerScale.toDouble(),
      picker: picker,
      cityRush: cityRush,
      rallyLaps: rallyLaps,
      steeringHelp: steeringHelp,
      drift: drift,
      rallySpeed: rallySpeed.toDouble(),
      rallyCarSize: rallyCarSize,
    );
  }

  /// The value named [name] among [values], or null when no value has that name.
  static T? _enumNamed<T extends Enum>(List<T> values, Object? name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is NightSettings &&
      length == other.length &&
      _samePool(pool, other.pool) &&
      difficultyMin == other.difficultyMin &&
      difficultyMax == other.difficultyMax &&
      chaos == other.chaos &&
      cat == other.cat &&
      timerScale == other.timerScale &&
      picker == other.picker &&
      cityRush == other.cityRush &&
      rallyLaps == other.rallyLaps &&
      steeringHelp == other.steeringHelp &&
      drift == other.drift &&
      rallySpeed == other.rallySpeed &&
      rallyCarSize == other.rallyCarSize;

  /// The pool compared as a set: the same ids in any order are the same pool.
  static bool _samePool(Set<String> a, Set<String> b) => a.length == b.length && a.containsAll(b);

  /// The hash of the pool does not depend on its order, to match [_samePool].
  @override
  int get hashCode => Object.hash(
    length,
    pool.fold<int>(0, (hash, id) => hash ^ id.hashCode),
    difficultyMin,
    difficultyMax,
    chaos,
    cat,
    timerScale,
    picker,
    cityRush,
    rallyLaps,
    steeringHelp,
    drift,
    rallySpeed,
    rallyCarSize,
  );
}

/// Saves and loads the night's settings on the host's prefs (JSON under [_key]).
final class NightSettingsStore {
  const NightSettingsStore(this._prefs);

  /// The prefs key the settings are kept under.
  static const _key = 'party_night_settings_v1';

  final SharedPreferences _prefs;

  /// Whether any settings are saved: false on a host that has never saved a choice (a first run).
  bool get hasSaved => _prefs.containsKey(_key);

  /// The saved settings, or the defaults when none is saved. A saved value that is broken is removed, and the
  /// defaults are used: a host has no use for a broken save.
  NightSettings load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return const NightSettings();
    final settings = NightSettings.tryFromJson(_decode(raw));
    if (settings != null) return settings;
    unawaited(_prefs.remove(_key));
    return const NightSettings();
  }

  /// Saves [settings] in place of any saved ones.
  Future<void> save(NightSettings settings) async {
    await _prefs.setString(_key, jsonEncode(settings.toJson()));
  }

  /// The JSON in [raw], or null when it is not JSON at all.
  static Object? _decode(String raw) {
    try {
      return jsonDecode(raw);
    } on FormatException {
      return null;
    }
  }
}

/// The night's settings, kept on this host and read by the night's start.
final nightSettingsProvider = NotifierProvider<NightSettingsNotifier, NightSettings>(NightSettingsNotifier.new);

/// Holds the night's settings and saves each change.
class NightSettingsNotifier extends Notifier<NightSettings> {
  @override
  NightSettings build() => NightSettingsStore(ref.watch(prefsProvider)).load();

  /// Replaces the settings with [settings] and saves them.
  void update(NightSettings settings) {
    state = settings;
    unawaited(NightSettingsStore(ref.read(prefsProvider)).save(settings));
  }

  /// Whether the host has saved night settings. A host that has not is on its first run (startseq).
  bool get hasSaved => NightSettingsStore(ref.read(prefsProvider)).hasSaved;

  /// On a first run, takes City Rush as on (five rounds) for the map lobby, and saves nothing: the stored default
  /// stays off for every other reader, and the first change the host makes saves whatever is then showing. A host
  /// with saved settings is left as it is.
  void useFirstRunDefault() {
    if (hasSaved || state.cityRush) return;
    state = state.copyWith(cityRush: true);
  }

  /// Sets the Kids preset and saves it. The night type stays as it is: a City Rush night stays City Rush (five games,
  /// as a Kids night), and a Quick night stays Quick.
  void useKids() => update(NightSettings.kids.copyWith(cityRush: state.cityRush));
}
