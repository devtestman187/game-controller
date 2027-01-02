import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:party_host/party_host.dart' as party;

import '../device_status.dart';
import 'sharing_answers.dart';

/// The app's facts for the game, and the game's script errors for the app. Both are in the folder the two share: the
/// app's Documents, which is the game's user://.
const appFactsFile = 'from_app.json';
const gameErrorsFile = 'errors.jsonl';

/// What the app knows about this device for the game. What it can't know is left out.
class AppFacts {
  const AppFacts({required this.kind, this.model, this.os, this.screen, this.id});

  /// "phone" or "tablet".
  final String kind;
  final String? model;
  final String? os;

  /// "WxH" in the screen's own pixels, the long side first.
  final String? screen;

  /// The old app's controller id, so that a phone has one id.
  final String? id;
}

/// One of the game's script errors, as a crash report names it.
class NewGameError implements Exception {
  const NewGameError(this.text, this.script, this.line);

  final String text;
  final String script;
  final int line;

  @override
  String toString() => '$text ($script:$line)';
}

/// The app's side of the new game's "Data sharing". From [start] on the crash reporter is off until the game's
/// answers file says yes; [oldGame] gives the old game its own answer back where that file has none.
class AppLink {
  AppLink({
    required this._folder,
    required this._facts,
    required this._status,
    required this._reporter,
    required this._oldYes,
    required this._log,
    required this._dsn,
    required this._project,
    required this._apiKey,
    required this._version,
    required this._build,
    this._inFront = _appInFront,
  });

  /// How often the answers and the errors are looked at while the app is in front.
  static const beat = Duration(seconds: 2);

  /// from_app.json is written again this often, for its battery and heat.
  static const _factsEveryS = 60;

  /// This long without the folder or the file, and the run log says so.
  static const _patienceS = 30;

  final Future<Directory> Function() _folder;
  final Future<AppFacts> Function() _facts;
  final Future<DeviceStatus?> Function() _status;
  final party.CrashReporter Function() _reporter;
  final bool Function() _oldYes;
  final void Function(String) _log;
  final bool Function() _inFront;
  final String _dsn;
  final String _project;
  final String _apiKey;
  final String _version;
  final String _build;

  Timer? _timer;
  Future<void>? _busy;
  var _sinceWriteS = 0;
  var _failingS = 0;
  var _written = false;
  var _logged = false;

  /// Looks at the answer and writes the file before it returns: the game opens after it. Never throws.
  Future<void> start() async {
    _timer ??= Timer.periodic(beat, (_) => _tick());
    await (_busy = _look(write: true));
    _busy = null;
  }

  /// The app shows the old game: a crash answer given in the new game holds here too, and only without one does the
  /// old game's own. Never throws.
  Future<void> oldGame() async {
    stop();
    await _busy;
    var yes = false;
    try {
      yes = crashSaid(await _folder()) ?? _oldYes();
    } on Object catch (_) {
      // No folder: a no may be in it, so nothing says yes.
    }
    try {
      await _set(yes);
    } on Object catch (_) {
      // Reports stay as they are; never a reason to keep the old game away.
    }
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _tick() async {
    if (_busy != null || !_inFront()) return;
    _sinceWriteS += beat.inSeconds;
    await (_busy = _look(write: !_written || _sinceWriteS >= _factsEveryS));
    _busy = null;
  }

  Future<void> _look({required bool write}) async {
    Directory? folder;
    var yes = false;
    try {
      folder = await _folder();
      yes = crashSaid(folder) ?? false;
    } on Object catch (_) {
      // No folder: nothing says yes.
    }
    try {
      await _set(yes);
    } on Object catch (_) {
      // A reporter that cannot start or stop never stops the game.
    }
    if (folder == null) return _failed();
    try {
      _passErrors(folder, send: yes);
      if (write) await _write(folder);
      if (!folder.existsSync()) return _failed();
      _failingS = 0;
    } on Object catch (_) {
      _failed();
    }
  }

  Future<void> _set(bool yes) => yes && _dsn.isNotEmpty ? _reporter().enable() : _reporter().disable();

  void _failed() {
    _failingS += beat.inSeconds;
    // The first look, at the start, is at second zero.
    if (_logged || _failingS <= _patienceS) return;
    _logged = true;
    _log("The game's shared folder could not be used for $_patienceS s");
  }

  /// Hands each whole line on as a report, only with a yes, and empties the file either way.
  void _passErrors(Directory folder, {required bool send}) {
    final file = File('${folder.path}/$gameErrorsFile');
    if (!file.existsSync() || file.lengthSync() == 0) return;
    final text = utf8.decode(file.readAsBytesSync(), allowMalformed: true);
    file.writeAsStringSync('');
    if (!send) return;
    for (final line in const LineSplitter().convert(text)) {
      final Object? held;
      try {
        held = jsonDecode(line);
      } on FormatException {
        continue;
      }
      if (held case {'text': final String said, 'script': final String script, 'line': final num at}) {
        party.CrashReports.capture(NewGameError(said, script, at.toInt()), null, where: 'new game');
      }
    }
  }

  /// Written beside and renamed, so the game never reads half of it.
  Future<void> _write(Directory folder) async {
    _written = false;
    final facts = await _facts();
    final status = await _status();
    final battery = status?.battery;
    final held = {
      'version': 1,
      if (_project.isNotEmpty) 'project': _project,
      if (_apiKey.isNotEmpty) 'key': _apiKey,
      'device': {'kind': facts.kind, 'model': ?facts.model, 'os': ?facts.os, 'screen': ?facts.screen},
      'app': {'version': _version, 'build': _build},
      'id': ?facts.id,
      'can_crash': _dsn.isNotEmpty,
      if (status != null)
        'battery': {
          if (battery != null) 'level': (battery * 100).round(),
          'charging': status.charging,
          'low_power': status.lowPower,
          if (status.thermal != 'unknown') 'heat': status.thermal,
        },
    };
    File('${folder.path}/$appFactsFile.tmp')
      ..writeAsStringSync(jsonEncode(held), flush: true)
      ..renameSync('${folder.path}/$appFactsFile');
    _written = true;
    _sinceWriteS = 0;
  }

  static bool _appInFront() {
    final state = WidgetsBinding.instance.lifecycleState;
    return state == null || state == AppLifecycleState.resumed;
  }
}
