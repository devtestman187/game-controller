/// The run store: keeps the last three 3D run records in a folder, blocks a version whose last run ended on screen, and
/// keeps the last problem record. Dart IO only. Every disk error is caught here: nothing throws out of this class.
library;

import 'dart:convert';
import 'dart:io';

import 'godot_run_record.dart';

/// The most of a native or engine log that a kept problem record holds, from its end.
const godotLogKeepBytes = 256 * 1024;

/// The run files that follow `current.log` through the rotation.
const _runFiles = ['native.log', 'godot.log'];

/// The run store for one app folder and one app [version].
final class GodotRunStore {
  GodotRunStore({required this.dir, required this.version, DateTime Function()? now}) : _now = now ?? DateTime.now;

  final Directory dir;
  final String version;
  final DateTime Function() _now;

  File _file(String name) => File('${dir.path}/$name');

  String get _stamp => _now().toUtc().toIso8601String();

  /// Starts a run: judges the last run, rotates the records and begins a new record with [appLine].
  void begin(String appLine) => _guard(() {
    dir.createSync(recursive: true);
    final current = _file('current.log');
    if (current.existsSync()) {
      final lines = _readLines(current);
      final verdict = verdictOf(lines);
      // A run that reached the prepared step ends the preparing count: the next death starts again.
      if (lines.any((line) => GodotRecordLine.parse(line)?.step == GodotStep.prepared)) _deleteCount();
      if (verdict.bad) {
        final crashed = _crashedVersion(lines);
        if (verdict.lastStep == GodotStep.prepare && _countVersion() != crashed) {
          // The first death while preparing: count it, block only if the next run dies there too.
          _guard(() => _file('prepare.json').writeAsStringSync(jsonEncode({'version': crashed})));
        } else {
          final block = GodotBlock(version: crashed, reason: verdict.reason, at: _stamp);
          _file('block.json').writeAsStringSync(block.toJson());
        }
        _file('problem.log').writeAsStringSync('${lines.join('\n')}\n');
        for (final name in _runFiles) {
          _keepProblemLog(name);
        }
      }
      // The run files go first: a failed move of current.log then leaves none of them live.
      for (final name in _runFiles) {
        _rotateRunFile(name);
      }
      final prev2 = _file('prev-2.log');
      if (prev2.existsSync()) prev2.deleteSync();
      final prev1 = _file('prev-1.log');
      if (prev1.existsSync()) prev1.renameSync(prev2.path);
      current.renameSync(prev1.path);
    }
    for (final name in _runFiles) {
      _guard(() {
        final live = _file(name);
        if (live.existsSync()) live.deleteSync();
      });
    }
    current.writeAsStringSync('$appLine\n');
  });

  /// Moves one run file back one step, each move on its own: a failure leaves the others and current.log alone. No
  /// live copy of [name] is left behind, even when its move failed.
  void _rotateRunFile(String name) {
    _guard(() {
      final prev2 = _file('prev-2.$name');
      if (prev2.existsSync()) prev2.deleteSync();
    });
    _guard(() {
      final prev1 = _file('prev-1.$name');
      if (prev1.existsSync()) prev1.renameSync(_file('prev-2.$name').path);
    });
    _guard(() {
      final live = _file(name);
      if (live.existsSync()) live.renameSync(_file('prev-1.$name').path);
    });
    _guard(() {
      final live = _file(name);
      if (live.existsSync()) live.deleteSync();
    });
  }

  /// Keeps the last [godotLogKeepBytes] of the live [name] as `problem.$name`, cut at a line start. The old problem copy
  /// is replaced, or deleted when the judged run has no [name].
  void _keepProblemLog(String name) => _guard(() {
    final problem = _file('problem.$name');
    if (problem.existsSync()) problem.deleteSync();
    final live = _file(name);
    if (live.existsSync()) _copyTail(live, problem);
  });

  /// Writes the last [godotLogKeepBytes] of [from] to [to]. Only that tail is read (see [_tailBytes]).
  void _copyTail(File from, File to) => to.writeAsBytesSync(_tailBytes(from));

  /// The last [godotLogKeepBytes] of [file]. Only that tail is read; when the file is longer, the first partial line is
  /// dropped so the bytes start at a line start.
  List<int> _tailBytes(File file) {
    final reader = file.openSync();
    try {
      final length = reader.lengthSync();
      final start = length > godotLogKeepBytes ? length - godotLogKeepBytes : 0;
      reader.setPositionSync(start);
      List<int> bytes = reader.readSync(length - start);
      if (start > 0) {
        final cut = bytes.indexOf(0x0a);
        bytes = cut < 0 ? const <int>[] : bytes.sublist(cut + 1);
      }
      return bytes;
    } finally {
      reader.closeSync();
    }
  }

  /// Appends one line for [step] to the live record and flushes it to disk before it returns.
  void step(GodotStep step, {String? note}) => _guard(() {
    final line = GodotRecordLine(time: _stamp, step: step, note: _cleanNote(note));
    final file = _file('current.log').openSync(mode: FileMode.append);
    try {
      file.writeStringSync('${line.toLine()}\n');
      file.flushSync();
    } finally {
      file.closeSync();
    }
  });

  /// False when the block file blocks this version. A broken or missing block file blocks nothing.
  bool get allowed => godotAllowed(version: version, block: _readBlock());

  /// Removes the block.
  void allowAgain() {
    _guard(() {
      final file = _file('block.json');
      if (file.existsSync()) file.deleteSync();
    });
    _deleteCount();
  }

  /// Removes the count of deaths while preparing. A missing or broken count file is no count.
  void _deleteCount() => _guard(() {
    final file = _file('prepare.json');
    if (file.existsSync()) file.deleteSync();
  });

  /// The version named by the count file of deaths while preparing, or null when there is none or it cannot be read.
  String? _countVersion() {
    try {
      final file = _file('prepare.json');
      if (!file.existsSync()) return null;
      final json = jsonDecode(file.readAsStringSync());
      final counted = json is Map ? json['version'] : null;
      return counted is String ? counted : null;
    } on Object catch (_) {
      // Unreadable counts as no count.
      return null;
    }
  }

  /// The lines of the kept last-problem record, or null when there is none.
  List<String>? get lastProblem {
    try {
      final file = _file('problem.log');
      if (!file.existsSync()) return null;
      final lines = file.readAsLinesSync();
      return lines.isEmpty ? null : lines;
    } on Object catch (_) {
      // Unreadable counts as no problem record: the store never throws.
      return null;
    }
  }

  /// The problem report of the kept last problem, or null when there is none. See [_runReport].
  String? problemReport({required int maxChars, Iterable<String> names = const [], Iterable<String> ids = const []}) =>
      _runReport(
        record: _fileText('problem.log'),
        native: _fileText('problem.native.log', tailOnly: true),
        engine: _fileText('problem.godot.log', tailOnly: true),
        maxChars: maxChars,
        names: names,
        ids: ids,
      );

  /// The speed and memory report of the live run, then of prev-1, each shaped as [problemReport] is; null when neither
  /// run has a record. The prev-1 part gets the room left after the live part and is left out when there is none.
  String? lastRunsReport({required int maxChars, Iterable<String> names = const [], Iterable<String> ids = const []}) {
    final live = _runReport(
      record: _fileText('current.log'),
      native: _fileText('native.log', tailOnly: true),
      engine: _fileText('godot.log', tailOnly: true),
      maxChars: maxChars,
      names: names,
      ids: ids,
    );
    final liveUsed = live == null ? 0 : live.length + 1;
    const prevLabel = 'prev-1:';
    final room = maxChars - liveUsed - prevLabel.length - 1;
    final prev = room > 0
        ? _runReport(
            record: _fileText('prev-1.log'),
            native: _fileText('prev-1.native.log', tailOnly: true),
            engine: _fileText('prev-1.godot.log', tailOnly: true),
            maxChars: room,
            names: names,
            ids: ids,
          )
        : null;
    final parts = [?live, if (prev != null) '$prevLabel\n$prev'];
    return parts.isEmpty ? null : parts.join('\n');
  }

  /// One run as a report: the [record] lines first, then a `native:` line and the newest [native] lines (at most a third
  /// of [maxChars]) when there are any, then the [engine] tail as [buildProblemReport] cuts it. Each part is filtered (names, ids, keys, addresses, URLs and user
  /// paths) before the cut. Null when [record] is absent or empty: a run needs its record to be reported.
  String? _runReport({
    required String? record,
    required String? native,
    required String? engine,
    required int maxChars,
    required Iterable<String> names,
    required Iterable<String> ids,
  }) {
    if (record == null || record.isEmpty) return null;
    String filter(String text) => filterReport(text, names: names, ids: ids);
    final head = [
      ...filter(record).split('\n'),
      if (native != null && native.isNotEmpty) ...['native:', ..._lastLines(filter(native), maxChars ~/ 3)],
    ];
    final engineText = engine == null || engine.isEmpty ? null : filter(engine);
    return buildProblemReport(record: head, engineLog: engineText, maxChars: maxChars);
  }

  /// The newest whole lines of [text] that fit in [room] characters, so a long native log leaves room for the rest.
  List<String> _lastLines(String text, int room) {
    if (text.length <= room) return text.split('\n');
    final cut = text.indexOf('\n', text.length - room - 1);
    return cut < 0 ? const [] : text.substring(cut + 1).split('\n');
  }

  /// The text of the run file [name]: the whole file, or for a log its last [godotLogKeepBytes]. A trailing newline is
  /// dropped, so the text splits into lines as the record does. Null when the file is absent or cannot be read.
  String? _fileText(String name, {bool tailOnly = false}) {
    try {
      final file = _file(name);
      if (!file.existsSync()) return null;
      final bytes = tailOnly ? _tailBytes(file) : file.readAsBytesSync();
      var text = utf8.decode(bytes, allowMalformed: true);
      if (text.endsWith('\n')) text = text.substring(0, text.length - 1);
      return text;
    } on Object catch (_) {
      // Unreadable counts as absent: the store never throws.
      return null;
    }
  }

  GodotBlock? _readBlock() {
    try {
      final file = _file('block.json');
      return file.existsSync() ? GodotBlock.fromJson(file.readAsStringSync()) : null;
    } on Object catch (_) {
      // A file that cannot be read blocks nothing.
      return null;
    }
  }

  /// The version the judged run was on, from its app line; this store's version when the line has none.
  String _crashedVersion(List<String> lines) {
    final first = lines.isEmpty ? null : GodotRecordLine.parse(lines.first);
    final note = first?.step == GodotStep.app ? first?.note : null;
    return RegExp(r'^v=(\S+)').firstMatch(note ?? '')?.group(1) ?? version;
  }

  List<String> _readLines(File file) {
    try {
      return file.readAsLinesSync();
    } on Object catch (_) {
      // A record that cannot be read has no lines, so it has no verdict.
      return const [];
    }
  }

  /// The note as one line of at most 200 characters, or null when nothing is left of it.
  String? _cleanNote(String? note) {
    if (note == null) return null;
    final text = note.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
    if (text.isEmpty) return null;
    return text.length > 200 ? text.substring(0, 200) : text;
  }

  void _guard(void Function() body) {
    try {
      body();
    } on Object catch (_) {
      // Swallowed on purpose: a folder that cannot be written never throws out of the store.
    }
  }
}
