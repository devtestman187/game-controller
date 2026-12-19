/// The loopback feed between the TV's Dart host and its Godot renderer: the message types and their codec.
///
/// Envelope, as the phone protocol uses: `{"v": 1, "t": "<type>", ...payload}`. The Dart host sends [FeedMessage]s and
/// Godot sends [GodotMessage]s. Decoders return null for anything they cannot use and never throw.
library;

import 'dart:convert';

import 'feed_home_fields.dart';

export 'feed_home_fields.dart';

/// The feed version. A frame with any other `v` is ignored.
const int feedVersion = 1;

/// One seat in the feed's player list.
final class FeedPlayer {
  const FeedPlayer({required this.id, required this.name, required this.color, required this.seat});

  final String id;
  final String name;

  /// ARGB colour, as an int.
  final int color;
  final int seat;

  Map<String, Object?> toJson() => {'id': id, 'name': name, 'color': color, 'seat': seat};

  static FeedPlayer? _fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final id = json['id'];
    final name = json['name'];
    final color = json['color'];
    final seat = json['seat'];
    if (id is! String || name is! String || color is! int || seat is! int) return null;
    return FeedPlayer(id: id, name: name, color: color, seat: seat);
  }
}

/// The vote on screen: the options, the count for each, and the time left to vote.
final class FeedVote {
  const FeedVote({required this.options, required this.counts, required this.leftMs});

  final List<String> options;
  final List<int> counts;
  final int leftMs;

  Map<String, Object?> toJson() => {'options': options, 'counts': counts, 'leftMs': leftMs};

  static FeedVote? _fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final options = _strings(json['options']);
    final counts = _ints(json['counts']);
    final leftMs = json['leftMs'];
    if (options == null || counts == null || leftMs is! int) return null;
    return FeedVote(options: options, counts: counts, leftMs: leftMs);
  }
}

/// The countdown on screen: its whole length and the time left.
final class FeedWait {
  const FeedWait({required this.totalMs, required this.leftMs});

  final int totalMs;
  final int leftMs;

  Map<String, Object?> toJson() => {'totalMs': totalMs, 'leftMs': leftMs};

  static FeedWait? _fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final totalMs = json['totalMs'];
    final leftMs = json['leftMs'];
    if (totalMs is! int || leftMs is! int) return null;
    return FeedWait(totalMs: totalMs, leftMs: leftMs);
  }
}

/// A message from the Dart host to Godot.
sealed class FeedMessage {
  const FeedMessage();

  /// The `t` value on the wire.
  String get type;

  /// The payload fields, without the envelope.
  Map<String, Object?> payload();

  /// The whole frame as a map, ready for jsonEncode.
  Map<String, Object?> toJson() => {'v': feedVersion, 't': type, ...payload()};
}

/// Sets up the table: the look, the lights per player, the headlights, and the seats.
final class FeedInit extends FeedMessage {
  const FeedInit({
    required this.look,
    required this.lightsPer,
    required this.headlights,
    required this.players,
    this.districts,
    this.still = false,
  });

  /// `day` or `night`.
  final String look;
  final int lightsPer;
  final bool headlights;
  final List<FeedPlayer> players;

  /// The names the 2D map paints on the four corner districts, by road id. Null: not sent.
  final Map<String, String>? districts;

  /// True when the 2D map stands still now (reduced motion, Effects off, or no life): Godot stops its motion too.
  /// Sent only when true; absent means it moves.
  final bool still;

  @override
  String get type => 'init';

  @override
  Map<String, Object?> payload() => {
    'look': look,
    'lightsPer': lightsPer,
    'headlights': headlights,
    'players': [for (final p in players) p.toJson()],
    'still': ?(still ? true : null),
    'districts': ?districts,
  };
}

/// The city picture and what is on the screen with it. [city] is the map from the city state encoder, passed through.
final class FeedHome extends FeedMessage {
  const FeedHome({
    required this.seq,
    required this.city,
    this.vote,
    this.wait,
    required this.title,
    this.line,
    this.startWords,
    this.voteHere,
    this.myPick,
    this.fields = const FeedHomeFields(),
  });

  final int seq;
  final Map<String, Object?> city;
  final FeedVote? vote;
  final FeedWait? wait;
  final String title;
  final String? line;

  /// The words of the map home's Start or Next button (the 2D button's own), only when a `start` input would be
  /// accepted now. Null: no button.
  final String? startWords;

  /// Whether the device's own player may vote now (a `vote` input would be accepted). Null: not sent (a TV).
  final bool? voteHere;

  /// The index (in the vote's options list) of the device's own player's pick, when known.
  final int? myPick;

  /// What the 2D map home says besides the title and the line (docs/godot-feed.md): each field only when it applies.
  final FeedHomeFields fields;

  @override
  String get type => 'home';

  @override
  Map<String, Object?> payload() => {
    'seq': seq,
    'city': city,
    'vote': ?vote?.toJson(),
    'wait': ?wait?.toJson(),
    'title': title,
    'line': ?line,
    'startWords': ?startWords,
    'voteHere': ?voteHere,
    'myPick': ?myPick,
    ...fields.toJson(),
  };
}

/// Shows the screen that [FeedShow.seq] names, and Godot answers with [GodotShown] for the same seq.
final class FeedShow extends FeedMessage {
  const FeedShow({required this.seq});

  final int seq;

  @override
  String get type => 'show';

  @override
  Map<String, Object?> payload() => {'seq': seq};
}

/// Hides the screen that [seq] names.
final class FeedHide extends FeedMessage {
  const FeedHide({required this.seq});

  final int seq;

  @override
  String get type => 'hide';

  @override
  Map<String, Object?> payload() => {'seq': seq};
}

/// The host is closing the feed.
final class FeedBye extends FeedMessage {
  const FeedBye();

  @override
  String get type => 'bye';

  @override
  Map<String, Object?> payload() => const {};
}

/// A message from Godot to the Dart host.
sealed class GodotMessage {
  const GodotMessage();

  /// The `t` value on the wire.
  String get type;

  /// The payload fields, without the envelope.
  Map<String, Object?> payload();

  /// The whole frame as a map, ready for jsonEncode.
  Map<String, Object?> toJson() => {'v': feedVersion, 't': type, ...payload()};
}

/// The first frame on a connection: the token from the intent extras.
final class GodotHello extends GodotMessage {
  const GodotHello({required this.token});

  final String token;

  @override
  String get type => 'hello';

  @override
  Map<String, Object?> payload() => {'token': token};
}

/// Godot is up and can take [FeedShow] and [FeedHome].
final class GodotReady extends GodotMessage {
  const GodotReady();

  @override
  String get type => 'ready';

  @override
  Map<String, Object?> payload() => const {};
}

/// The screen [seq] is on the display, [ms] after the host's show.
final class GodotShown extends GodotMessage {
  const GodotShown({required this.seq, required this.ms});

  final int seq;
  final int ms;

  @override
  String get type => 'shown';

  @override
  Map<String, Object?> payload() => {'seq': seq, 'ms': ms};
}

/// A few frame numbers from Godot: frames per second, the 95th-percentile frame time, and draw calls.
final class GodotStats extends GodotMessage {
  const GodotStats({required this.fps, required this.p95Ms, required this.draws});

  final int fps;
  final double p95Ms;
  final int draws;

  @override
  String get type => 'stats';

  @override
  Map<String, Object?> payload() => {'fps': fps, 'p95Ms': p95Ms, 'draws': draws};
}

/// What `input` can ask for: the map home's Start button, its Next, a vote tap, or `leave` (the device shows the 2D map
/// home for the rest of this map-home visit).
const godotInputKinds = ['start', 'next', 'vote', 'leave'];

/// A tap on Godot's own button, passed to the host to check. The host accepts it only when the same tap on the host
/// screen would work.
final class GodotInput extends GodotMessage {
  const GodotInput({required this.what, this.index});

  /// One of [godotInputKinds].
  final String what;

  /// For `vote`: the position in the vote's offered list, from 0. Null for the others.
  final int? index;

  @override
  String get type => 'input';

  @override
  Map<String, Object?> payload() => {'what': what, if (index != null) 'i': index};
}

/// The decoded frame for [frame], or null when it is not a feed message this build knows (wrong `v`, unknown `t`,
/// a missing or wrong field, or not JSON at all).
FeedMessage? decodeFeed(String frame) {
  final json = _envelope(frame);
  if (json == null) return null;
  return switch (json['t']) {
    'init' => _init(json),
    'home' => _home(json),
    'show' => _seqOnly(json, (seq) => FeedShow(seq: seq)),
    'hide' => _seqOnly(json, (seq) => FeedHide(seq: seq)),
    'bye' => const FeedBye(),
    _ => null,
  };
}

/// The decoded frame for [frame], or null when it is not a Godot message this build knows. See [decodeFeed].
GodotMessage? decodeGodot(String frame) {
  final json = _envelope(frame);
  if (json == null) return null;
  return switch (json['t']) {
    'hello' => _hello(json),
    'ready' => const GodotReady(),
    'shown' => _shown(json),
    'stats' => _stats(json),
    'input' => _input(json),
    _ => null,
  };
}

Map<String, Object?>? _envelope(String frame) {
  final Object? json;
  try {
    json = jsonDecode(frame);
  } on FormatException {
    return null;
  }
  if (json is! Map<String, Object?>) return null;
  final version = json['v'];
  return version is int && version == feedVersion ? json : null;
}

FeedMessage? _seqOnly(Map<String, Object?> json, FeedMessage Function(int seq) make) {
  final seq = json['seq'];
  return seq is int ? make(seq) : null;
}

FeedMessage? _init(Map<String, Object?> json) {
  final look = json['look'];
  final lightsPer = json['lightsPer'];
  final headlights = json['headlights'];
  final players = _players(json['players']);
  if (look is! String || (look != 'day' && look != 'night')) return null;
  if (lightsPer is! int || headlights is! bool || players == null) return null;
  final districtsRaw = json['districts'];
  Map<String, String>? districts;
  if (districtsRaw != null) {
    if (districtsRaw is! Map<String, Object?>) return null;
    districts = {};
    for (final entry in districtsRaw.entries) {
      final name = entry.value;
      if (name is! String) return null;
      districts[entry.key] = name;
    }
  }
  // Absent means moving; true means still; any other value (false included) drops the frame.
  final stillRaw = json['still'];
  if (stillRaw != null && stillRaw != true) return null;
  return FeedInit(
    look: look,
    lightsPer: lightsPer,
    headlights: headlights,
    players: players,
    districts: districts,
    still: stillRaw == true,
  );
}

FeedMessage? _home(Map<String, Object?> json) {
  final seq = json['seq'];
  final city = json['city'];
  final title = json['title'];
  final lineRaw = json['line'];
  if (seq is! int || city is! Map<String, Object?> || title is! String) return null;
  if (lineRaw != null && lineRaw is! String) return null;
  final vote = json['vote'] == null ? null : FeedVote._fromJson(json['vote']);
  final wait = json['wait'] == null ? null : FeedWait._fromJson(json['wait']);
  if (json['vote'] != null && vote == null) return null;
  if (json['wait'] != null && wait == null) return null;
  final startWords = json['startWords'];
  final voteHere = json['voteHere'];
  final myPick = json['myPick'];
  if (startWords != null && startWords is! String) return null;
  if (voteHere != null && voteHere is! bool) return null;
  if (myPick != null && myPick is! int) return null;
  final fields = FeedHomeFields.fromJson(json);
  if (fields == null) return null;
  return FeedHome(
    seq: seq,
    city: city,
    vote: vote,
    wait: wait,
    title: title,
    line: lineRaw as String?,
    startWords: startWords as String?,
    voteHere: voteHere as bool?,
    myPick: myPick as int?,
    fields: fields,
  );
}

GodotMessage? _hello(Map<String, Object?> json) {
  final token = json['token'];
  return token is String ? GodotHello(token: token) : null;
}

GodotMessage? _shown(Map<String, Object?> json) {
  final seq = json['seq'];
  final ms = json['ms'];
  return seq is int && ms is int ? GodotShown(seq: seq, ms: ms) : null;
}

GodotMessage? _input(Map<String, Object?> json) {
  final what = json['what'];
  if (what is! String || !godotInputKinds.contains(what)) return null;
  if (what != 'vote') return GodotInput(what: what);
  final index = json['i'];
  return index is int && index >= 0 ? GodotInput(what: what, index: index) : null;
}

GodotMessage? _stats(Map<String, Object?> json) {
  final fps = json['fps'];
  final p95Ms = json['p95Ms'];
  final draws = json['draws'];
  if (fps is! int || p95Ms is! num || draws is! int) return null;
  return GodotStats(fps: fps, p95Ms: p95Ms.toDouble(), draws: draws);
}

List<FeedPlayer>? _players(Object? value) {
  if (value is! List<Object?>) return null;
  final players = <FeedPlayer>[];
  for (final entry in value) {
    final player = FeedPlayer._fromJson(entry);
    if (player == null) return null;
    players.add(player);
  }
  return players;
}

List<String>? _strings(Object? value) {
  if (value is! List<Object?>) return null;
  final out = <String>[];
  for (final entry in value) {
    if (entry is! String) return null;
    out.add(entry);
  }
  return out;
}

List<int>? _ints(Object? value) {
  if (value is! List<Object?>) return null;
  final out = <int>[];
  for (final entry in value) {
    if (entry is! int) return null;
    out.add(entry);
  }
  return out;
}
