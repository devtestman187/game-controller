import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'city_night.dart';
import 'stubs.dart';

/// The City Rush night's save on this host's prefs. The caller saves the night after each change;
/// nothing here saves by itself. A host that restarts resumes the saved night, and a finished
/// night's save is cleared by clear() when the night ends (a night with all its games played is
/// kept, for its last stop). Kept apart from the party night's save, which it does not share a key with.
final class CityNightSave {
  /// Creates the save over [_prefs].
  const CityNightSave(this._prefs);

  /// The prefs key the night's JSON is kept under.
  static const _key = 'party_city_night_v1';

  final SharedPreferences _prefs;

  /// The saved night, or null when none is saved. A save that is corrupt is cleared and the night
  /// starts fresh: nothing is reported, since a host has no use for a broken save. A night with every
  /// game played is kept, so a restart after the last game still runs the last stop. The loaded night
  /// names its champions with [decider].
  CityNight? load({ChampionDecider decider = const StubChampionDecider()}) {
    final raw = _prefs.getString(_key);
    if (raw == null) return null;
    final night = CityNight.tryFromJson(_decode(raw), decider: decider);
    if (night != null) return night;
    unawaited(_prefs.remove(_key));
    return null;
  }

  /// Saves [night] in place of any saved one.
  Future<void> save(CityNight night) async {
    await _prefs.setString(_key, jsonEncode(night.toJson()));
  }

  /// Forgets the saved night.
  Future<void> clear() async {
    await _prefs.remove(_key);
  }
}

/// [raw] as JSON, or null when it is not JSON at all.
Object? _decode(String raw) {
  try {
    return jsonDecode(raw);
  } on FormatException {
    return null;
  }
}
