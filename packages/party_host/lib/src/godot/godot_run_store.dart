/// The run store: keeps the last three 3D run records in a folder, blocks a version whose last run ended on screen, and
/// keeps the last problem record. Dart IO only. Every disk error is caught here: nothing throws out of this class.
library;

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
      if (verdict.bad) {
        final block = GodotBlock(version: _crashedVersion(lines), reason: verdict.reason, at: _stamp);
        _file('block.json').writeAsStringSync(block.toJson());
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

  /// Writes the last [godotLogKeepBytes] of [from] to [to]. Only that tail is read; when the file is longer, the first
  /// partial line is dropped so the copy starts at a line start.
  void _copyTail(File from, File to) {
    final reader = from.openSync();
    try {
      final length = reader.lengthSync();
      final start = length > godotLogKeepBytes ? length - godotLogKeepBytes : 0;
      reader.setPositionSync(start);
      List<int> bytes = reader.readSync(length - start);
      if (start > 0) {
        final cut = bytes.indexOf(0x0a);
        bytes = cut < 0 ? const <int>[] : bytes.sublist(cut + 1);
      }
      to.writeAsBytesSync(bytes);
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
  void allowAgain() => _guard(() {
    final file = _file('block.json');
    if (file.existsSync()) file.deleteSync();
  });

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
