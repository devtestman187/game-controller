/// The schema 2 records (the new game), read without trusting their types: a
/// missing or damaged key is null and is left out of every count.
library;

typedef Rec = Map<String, Object?>;

/// Label for a party or round without the key (or with a damaged value).
const unknown = 'unknown';

Rec? asMap(Object? v) => v is Map<String, Object?> ? v : null;

List<Rec> asRecs(Object? v) => v is List
    ? [
        for (final e in v)
          if (e is Map<String, Object?>) e,
      ]
    : const [];

double? asNum(Object? v) => v is num && v.isFinite ? v.toDouble() : null;

/// A text label: text as it is, a whole number without a decimal point.
String? asLabel(Object? v) {
  if (v is String) return v;
  if (v is num && v.isFinite) return v == v.roundToDouble() ? v.round().toString() : v.toString();
  return null;
}

/// One party (one schema 2 record).
final class NewGameParty {
  NewGameParty._(this.durationS, this.length, this.ended, this.endedIn, this.way, this.players, this.afterS, this.bump);

  factory NewGameParty.from(Rec rec) {
    final party = asMap(rec['party']) ?? const <String, Object?>{};
    final settings = asMap(party['settings']) ?? const <String, Object?>{};
    return NewGameParty._(
      asNum(rec['durationS']),
      asLabel(party['length']),
      asLabel(party['ended']),
      asLabel(party['endedIn']),
      asLabel(party['way']),
      asLabel(party['players']),
      asNum(party['afterS']),
      asLabel(settings['bump']),
    );
  }

  final double? durationS;
  final String? length;
  final String? ended;
  final String? endedIn;
  final String? way;
  final String? players;
  final double? afterS;
  final String? bump;
}

/// One round, with the bump strength of its party.
final class NewGameRound {
  NewGameRound(this.round, this.bump);

  final Rec round;
  final String bump;

  String? get game => asLabel(round['game']);
  String? get puzzle => asLabel(round['puzzle']);
  List<Rec> get each => asRecs(round['each']);
}

/// The host's device map, or null when the host has none (or it is damaged).
Rec? hostDevice(Rec rec) => asMap(asMap(rec['host'])?['device']);

/// The host device's model, or null.
String? hostModel(Rec rec) => asLabel(hostDevice(rec)?['model']);

/// The host's app version, or null.
String? hostApp(Rec rec) => asLabel(asMap(rec['host'])?['app']);

/// A player's device kind: its own device's, or the host device's for a local
/// player with no device of its own. Null when neither says.
String? playerKind(Rec rec, Rec player) {
  final own = asMap(player['device']);
  if (own != null) return asLabel(own['kind']);
  return player['local'] == true ? asLabel(hostDevice(rec)?['kind']) : null;
}

/// Every schema 2 record, as parties and rounds. Schema 1 records are left out.
final class NewGameData {
  NewGameData._(this.parties, this.rounds, this.records);

  factory NewGameData.from(List<Map<String, Object?>> records) {
    final schema2 = [
      for (final r in records)
        if (r['schema'] == 2) r,
    ];
    final parties = [for (final r in schema2) NewGameParty.from(r)];
    final rounds = <NewGameRound>[];
    for (var i = 0; i < schema2.length; i++) {
      final bump = parties[i].bump ?? unknown;
      for (final round in asRecs(schema2[i]['rounds'])) {
        rounds.add(NewGameRound(round, bump));
      }
    }
    return NewGameData._(parties, rounds, schema2);
  }

  final List<NewGameParty> parties;
  final List<NewGameRound> rounds;

  /// The schema 2 records themselves, for the tables that read their other keys.
  final List<Rec> records;

  List<NewGameRound> roundsOf(String game) => [
    for (final r in rounds)
      if (r.game == game) r,
  ];
}

/// The numbers under [key] in [items]; a missing or damaged one is left out.
List<double> numsOf(Iterable<Rec> items, String key) => [for (final i in items) ?asNum(i[key])];
