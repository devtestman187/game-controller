/// The optional `home` fields that say what the 2D map home says (docs/godot-feed.md). One small value class holds them
/// all, so `enterHome` and `update` take one parameter and the codec reads and writes them in one place. Every field is
/// optional on the wire; a field of the wrong type drops the whole frame, as the other `home` fields do.
library;

/// One player's standing: [rank] (1 is closest to the Plaza; level players share a rank), tiles [toGo], and [bolts].
final class FeedStanding {
  const FeedStanding({required this.id, required this.rank, required this.toGo, required this.bolts});

  final String id;
  final int rank;
  final int toGo;
  final int bolts;

  Map<String, Object?> toJson() => {'id': id, 'rank': rank, 'toGo': toGo, 'bolts': bolts};

  static FeedStanding? _fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final id = json['id'];
    final rank = json['rank'];
    final toGo = json['toGo'];
    final bolts = json['bolts'];
    if (id is! String || rank is! int || toGo is! int || bolts is! int) return null;
    return FeedStanding(id: id, rank: rank, toGo: toGo, bolts: bolts);
  }
}

/// The hosting device's own player and the words of the rail's Bolts tile.
final class FeedMe {
  const FeedMe({required this.id, required this.words});

  final String id;
  final String words;

  Map<String, Object?> toJson() => {'id': id, 'words': words};

  static FeedMe? _fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final id = json['id'];
    final words = json['words'];
    return id is String && words is String ? FeedMe(id: id, words: words) : null;
  }
}

/// The next game's card: its small line ([round], "Game 5"), the "Next: ..." [text], and on a hosting phone or tablet the
/// [startsIn] words ("Starts in 6 s").
final class FeedNext {
  const FeedNext({required this.round, required this.text, this.startsIn});

  final String round;
  final String text;
  final String? startsIn;

  Map<String, Object?> toJson() => {'round': round, 'text': text, 'startsIn': ?startsIn};

  static FeedNext? _fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final round = json['round'];
    final text = json['text'];
    final startsIn = json['startsIn'];
    if (round is! String || text is! String) return null;
    if (startsIn != null && startsIn is! String) return null;
    return FeedNext(round: round, text: text, startsIn: startsIn as String?);
  }
}

/// One winner structure: whose it is, what it is (the structure kind's name), and its ground tile.
final class FeedStructure {
  const FeedStructure({required this.id, required this.kind, required this.gx, required this.gy});

  final String id;
  final String kind;
  final int gx;
  final int gy;

  Map<String, Object?> toJson() => {'id': id, 'kind': kind, 'gx': gx, 'gy': gy};

  static FeedStructure? _fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final id = json['id'];
    final kind = json['kind'];
    final gx = json['gx'];
    final gy = json['gy'];
    if (id is! String || kind is! String || gx is! int || gy is! int) return null;
    return FeedStructure(id: id, kind: kind, gx: gx, gy: gy);
  }
}

/// The gate's tag: whether the bridge is [open] and the tag's [words].
final class FeedBridge {
  const FeedBridge({required this.open, required this.words});

  final bool open;
  final String words;

  Map<String, Object?> toJson() => {'open': open, 'words': words};

  static FeedBridge? _fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final open = json['open'];
    final words = json['words'];
    return open is bool && words is String ? FeedBridge(open: open, words: words) : null;
  }
}

/// The TV's vote strip: an open vote ([words], [seconds] left, the offered [games]) or a settled one ([result]). Only the
/// fields of one shape are set; a null field is not on the wire.
final class FeedVoteStrip {
  const FeedVoteStrip.open({required String this.words, required String this.seconds, required String this.games})
    : result = null;

  const FeedVoteStrip.settled({required String this.result}) : words = null, seconds = null, games = null;

  final String? words;
  final String? seconds;
  final String? games;
  final String? result;

  Map<String, Object?> toJson() => {'words': ?words, 'seconds': ?seconds, 'games': ?games, 'result': ?result};

  static FeedVoteStrip? _fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final result = json['result'];
    if (result is String) return FeedVoteStrip.settled(result: result);
    final words = json['words'];
    final seconds = json['seconds'];
    final games = json['games'];
    if (words is! String || seconds is! String || games is! String) return null;
    return FeedVoteStrip.open(words: words, seconds: seconds, games: games);
  }
}

/// The 2D map home's words and numbers sent with a `home` message, beyond the title and the line. A null field and a
/// false flag are not on the wire.
final class FeedHomeFields {
  const FeedHomeFields({
    this.lastGame = false,
    this.lastRound,
    this.standings,
    this.me,
    this.next,
    this.structures,
    this.bridge,
    this.voteStrip,
  });

  /// The header's line is the last-game banner: the bolt and "x2" follow its words.
  final bool lastGame;

  /// The chip's double-points banner words ("Last game!"); null when the chip is off.
  final String? lastRound;

  final List<FeedStanding>? standings;
  final FeedMe? me;
  final FeedNext? next;
  final List<FeedStructure>? structures;
  final FeedBridge? bridge;

  /// The TV's vote strip; null when no strip is on the screen (phones never send one).
  final FeedVoteStrip? voteStrip;

  /// The fields that are set, ready to merge into the `home` payload.
  Map<String, Object?> toJson() => {
    if (lastGame) 'lastGame': true,
    'lastRound': ?lastRound,
    if (standings != null) 'standings': [for (final s in standings!) s.toJson()],
    'me': ?me?.toJson(),
    'next': ?next?.toJson(),
    if (structures != null) 'structures': [for (final s in structures!) s.toJson()],
    'bridge': ?bridge?.toJson(),
    'voteStrip': ?voteStrip?.toJson(),
  };

  /// The fields [json] (a whole `home` payload) holds, or null when one of them has the wrong type.
  static FeedHomeFields? fromJson(Map<String, Object?> json) {
    final lastGame = json['lastGame'];
    final lastRound = json['lastRound'];
    if (lastGame != null && lastGame is! bool) return null;
    if (lastRound != null && lastRound is! String) return null;
    final standings = _list(json['standings'], FeedStanding._fromJson);
    final structures = _list(json['structures'], FeedStructure._fromJson);
    if (json['standings'] != null && standings == null) return null;
    if (json['structures'] != null && structures == null) return null;
    final me = json['me'] == null ? null : FeedMe._fromJson(json['me']);
    final next = json['next'] == null ? null : FeedNext._fromJson(json['next']);
    final bridge = json['bridge'] == null ? null : FeedBridge._fromJson(json['bridge']);
    if (json['me'] != null && me == null) return null;
    if (json['next'] != null && next == null) return null;
    if (json['bridge'] != null && bridge == null) return null;
    final voteStrip = json['voteStrip'] == null ? null : FeedVoteStrip._fromJson(json['voteStrip']);
    if (json['voteStrip'] != null && voteStrip == null) return null;
    return FeedHomeFields(
      lastGame: lastGame == true,
      lastRound: lastRound as String?,
      standings: standings,
      me: me,
      next: next,
      structures: structures,
      bridge: bridge,
      voteStrip: voteStrip,
    );
  }
}

List<T>? _list<T>(Object? value, T? Function(Object?) read) {
  if (value is! List<Object?>) return null;
  final out = <T>[];
  for (final entry in value) {
    final item = read(entry);
    if (item == null) return null;
    out.add(item);
  }
  return out;
}
