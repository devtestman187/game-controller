/// The 3D run record: the lines an iOS run writes, the verdict on a run, the version block, and the filter for text a
/// person may copy or send. Pure Dart: no disk, no plugin. Nothing reads it yet.
library;

import 'dart:convert';

/// The steps a run line can name.
enum GodotStep {
  app,
  launch,
  prepare,
  prepared,
  view,
  firstFrame,
  connected,
  ready,
  shown,
  hidden,
  background,
  foreground,
  finish,
  memory,
  heat,
  exit,
  problem,
}

/// Steps that say where the run is on screen. Memory, heat and app lines do not count.
const _notPosition = {GodotStep.app, GodotStep.memory, GodotStep.heat};

/// Position steps that mean the run was still on screen or starting when the record stopped.
const _badPosition = {
  GodotStep.launch,
  GodotStep.prepare,
  GodotStep.view,
  GodotStep.firstFrame,
  GodotStep.connected,
  GodotStep.ready,
  GodotStep.shown,
};

/// One line of a run record: `<ISO time UTC> <step> mem=<MB> free=<MB> heat=<0-3> <note>`. The last four may be missing.
final class GodotRecordLine {
  GodotRecordLine({required this.time, required this.step, this.memMb, this.freeMb, this.heat, this.note})
    : assert(heat == null || (heat >= 0 && heat <= 3), 'heat is 0 to 3'),
      assert(note == null || (note.isNotEmpty && note.length <= 200), 'a note is 1 to 200 characters'),
      assert(note == null || !note.contains('\n'), 'a note is one line');

  /// The time as written: ISO 8601, UTC, ending in Z.
  final String time;
  final GodotStep step;
  final int? memMb;
  final int? freeMb;
  final int? heat;
  final String? note;

  static final _isoUtc = RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d{1,6})?Z$');

  /// The first line of a run: the app's version, build, operating system and model.
  static GodotRecordLine appLine({
    required String time,
    required String version,
    required int build,
    required String os,
    required String model,
  }) => GodotRecordLine(time: time, step: GodotStep.app, note: 'v=$version build=$build os=$os model=$model');

  /// The line for [line], or null for anything else (a half-written last line never throws).
  static GodotRecordLine? parse(String line) {
    if (line.contains('\r') || line.contains('\n')) return null;
    final parts = line.split(' ');
    if (parts.length < 2 || !_isoUtc.hasMatch(parts[0])) return null;
    final step = GodotStep.values.asNameMap()[parts[1]];
    if (step == null) return null;
    var at = 2;
    var ok = true;
    // Reads `key=<int>` at the cursor when it is next; a broken number makes the whole line null.
    int? field(String key) {
      if (!ok || at >= parts.length || !parts[at].startsWith('$key=')) return null;
      final value = int.tryParse(parts[at].substring(key.length + 1));
      if (value == null || value < 0) {
        ok = false;
        return null;
      }
      at++;
      return value;
    }

    final mem = field('mem');
    final free = field('free');
    final heat = field('heat');
    if (!ok || (heat != null && heat > 3)) return null;
    final note = at < parts.length ? parts.sublist(at).join(' ') : null;
    if (note != null && (note.isEmpty || note.length > 200)) return null;
    return GodotRecordLine(time: parts[0], step: step, memMb: mem, freeMb: free, heat: heat, note: note);
  }

  /// The line as text: the same text [parse] reads back.
  String toLine() => [
    time,
    step.name,
    if (memMb != null) 'mem=$memMb',
    if (freeMb != null) 'free=$freeMb',
    if (heat != null) 'heat=$heat',
    ?note,
  ].join(' ');
}

/// The verdict on a run: whether it was bad, the step it was at (null when none), and why.
final class GodotRunVerdict {
  const GodotRunVerdict({required this.bad, required this.lastStep, required this.reason});

  final bool bad;
  final GodotStep? lastStep;
  final String reason;
}

/// Steps an app in the background can still write (its views load and settle while the phone is away). While the
/// position is background they only update the step that foreground returns to.
const _backgroundKeeps = {
  GodotStep.launch,
  GodotStep.prepare,
  GodotStep.view,
  GodotStep.firstFrame,
  GodotStep.connected,
  GodotStep.ready,
  GodotStep.shown,
  GodotStep.hidden,
};

/// Reads the record lines. Bad when the run's position is one of [_badPosition], or exit or problem after a launch.
/// Background moves the position to background (a second background line changes nothing). While in the background,
/// the steps in [_backgroundKeeps] only update the step that foreground returns to, and finish, exit and problem still
/// replace the position. Foreground does nothing unless the position is background.
GodotRunVerdict verdictOf(List<String> lines) {
  var launched = false;
  GodotStep? position;
  GodotStep? beforeBackground;
  for (final text in lines) {
    final line = GodotRecordLine.parse(text);
    if (line == null || _notPosition.contains(line.step)) continue;
    final step = line.step;
    if (step == GodotStep.background) {
      if (position != GodotStep.background) {
        beforeBackground = position;
        position = GodotStep.background;
      }
    } else if (step == GodotStep.foreground) {
      if (position == GodotStep.background) position = beforeBackground;
    } else if (position == GodotStep.background && _backgroundKeeps.contains(step)) {
      beforeBackground = step;
    } else {
      position = step;
    }
    if (step == GodotStep.launch) launched = true;
  }
  final endedBadly =
      _badPosition.contains(position) || ((position == GodotStep.exit || position == GodotStep.problem) && launched);
  final reason = endedBadly
      ? 'the run stopped at ${position!.name} after its launch'
      : 'the run ended at ${position?.name ?? 'no position step'}';
  return GodotRunVerdict(bad: endedBadly, lastStep: position, reason: reason);
}

/// A version the team has blocked from the 3D home. [at] is the time the block was made, as written.
final class GodotBlock {
  const GodotBlock({required this.version, required this.reason, required this.at});

  final String version;
  final String reason;
  final String at;

  String toJson() => jsonEncode({'version': version, 'reason': reason, 'at': at});

  /// The block in [text], or null when the text is not JSON or lacks a field.
  static GodotBlock? fromJson(String text) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      return null;
    }
    if (json is! Map<String, Object?>) return null;
    final version = json['version'];
    final reason = json['reason'];
    final at = json['at'];
    if (version is! String || reason is! String || at is! String) return null;
    return GodotBlock(version: version, reason: reason, at: at);
  }
}

/// False only when [block] blocks this [version]. No block, or one for another version, allows it.
bool godotAllowed({required String version, GodotBlock? block}) => block == null || block.version != version;

final _webAddress = RegExp(r'(?:wss?|https?)://\S+', caseSensitive: false);
final _userPath = RegExp(r'(/Users/|/home/|/Containers/|C:\\Users\\)\S*', caseSensitive: false);
final _uuid = RegExp(r'\b[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}\b');

/// The map's own warnings name a player by id, which may be from an earlier run's night.
final _quotedPlayer = RegExp(r"\bplayer '[^'\r\n]*");
final _key = RegExp(r'\b[0-9a-fA-F]{32}\b');
final _ipv4 = RegExp(r'(?<!v=)\b(?:\d{1,3}\.){3}\d{1,3}\b');
final _ipv6 = RegExp(
  r'(?<![\w:])(?:[0-9A-Fa-f]{1,4}:){3,7}[0-9A-Fa-f]{1,4}(?![\w:])'
  r'|(?<![\w:])(?:[0-9A-Fa-f]{1,4}:){1,7}:[0-9A-Fa-f]{0,4}(?![\w:])'
  r'|(?<![\w:])::[0-9A-Fa-f]{1,4}(?![\w:])',
);

/// [text] with player names and ids, keys, addresses, UUIDs, URLs and the user part of paths replaced by placeholders.
/// Times, decimals and `v=` versions stay. A placeholder is never filtered again, so filtering twice changes nothing.
String filterReport(String text, {Iterable<String> names = const [], Iterable<String> ids = const []}) {
  var out = text
      .replaceAll(_webAddress, '<address>')
      .replaceAllMapped(_userPath, (m) => '${m[1]}<path>')
      .replaceAll(_uuid, '<id>')
      .replaceAll(_quotedPlayer, "player '<id>")
      .replaceAll(_key, '<key>')
      .replaceAll(_ipv4, '<address>')
      .replaceAll(_ipv6, '<address>');
  final words = [
    for (final name in names) (text: name, placeholder: '<name>'),
    for (final id in ids) (text: id, placeholder: '<id>'),
  ]..sort((a, b) => b.text.length.compareTo(a.text.length));
  for (final word in words) {
    if (word.text.isEmpty) continue;
    // Whole words only, and not inside a placeholder (no `<` before, no `>` after).
    final pattern = RegExp(r'(?<![<\w])' + RegExp.escape(word.text) + r'(?![\w>])', caseSensitive: false);
    out = out.replaceAll(pattern, word.placeholder);
  }
  return out;
}

/// The problem report: [record] first and whole, then as much of the end of [engineLog] as fits in [maxChars], cut at a
/// line start, with one line that says the log was cut. A record longer than [maxChars] comes back whole anyway.
String buildProblemReport({required List<String> record, String? engineLog, required int maxChars}) {
  final head = record.join('\n');
  if (engineLog == null || engineLog.isEmpty) return head;
  if (head.length + 1 + engineLog.length <= maxChars) return '$head\n$engineLog';
  const cut = 'Log cut here: the earlier lines did not fit.';
  final budget = maxChars - head.length - 1 - cut.length;
  if (budget < 0) return head;
  // The tail may use the budget less the newline before it.
  final tailRoom = budget - 1;
  if (tailRoom < 0) return '$head\n$cut';
  var start = engineLog.length - tailRoom;
  if (start > 0 && engineLog[start - 1] != '\n') {
    final newline = engineLog.indexOf('\n', start);
    start = newline == -1 ? engineLog.length : newline + 1;
  }
  final tail = engineLog.substring(start);
  return tail.isEmpty ? '$head\n$cut' : '$head\n$cut\n$tail';
}
