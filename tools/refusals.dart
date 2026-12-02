// Reads the JSON result of a flash or claude worker run and prints each refused tool call as COUNTED (routine,
// inside the job's worktree) or STOP (a person must read it), so the guards can count refusals per job.
//
//   dart tools/refusals.dart <log> [--job <name>] [--tree <dir>]
//
// The job defaults to the log's file name without its extension; --tree is the job's worktree.
// Prints "<job> COUNTED|STOP <text>" per denial in order, then "refusals: <n> stop <s> counted <c>".
// Prints only "refusals: UNKNOWN <reason>" when the log cannot be read as a run result: that is never a zero.
// Exit: 0 when nothing is STOP, 1 when something is STOP, 2 when UNKNOWN, 3 for a usage error.
// The Bash tokenizer, checker and loops are in refusals_parse.dart, the options in refusals_options.dart and the paths
// and file writers in refusals_files.dart: all parts of this library.
import 'dart:convert';
import 'dart:io';

part 'refusals_parse.dart';
part 'refusals_options.dart';
part 'refusals_files.dart';

/// A denial's text is printed up to this many characters, on one line.
const _textLimitChars = 300;

/// A run this long with this few turns was resumed: its JSON covers only the last resume, so its counts are unknown.
const _resumedRunMs = 300000;
const _resumedMaxTurns = 2;

const _usage =
    'usage: dart tools/refusals.dart <log> [--job <name>] [--tree <dir>]';

/// Raised for a Bash command the rules do not understand; the caller then prints STOP.
class _Stop implements Exception {
  const _Stop();
}

/// The run cannot be counted; [reason] is printed after "refusals: UNKNOWN ".
class _Unknown implements Exception {
  const _Unknown(this.reason);

  final String reason;
}

class _Args {
  _Args(this.log, this.job, this.tree);

  final String log;
  final String job;
  final String? tree;
}

Future<void> main(List<String> args) async {
  final parsed = _parseArgs(args);
  if (parsed == null) {
    stderr.writeln(_usage);
    exitCode = 3;
    return;
  }
  final List<Object?> denials;
  try {
    denials = _denials(_readRun(parsed.log));
  } on _Unknown catch (e) {
    stdout.writeln('refusals: UNKNOWN ${e.reason}');
    exitCode = 2;
    return;
  }
  var stop = 0;
  var counted = 0;
  for (final denial in denials) {
    final d = _classify(denial, parsed.tree);
    if (d.counted) {
      counted++;
    } else {
      stop++;
    }
    stdout.writeln('${parsed.job} ${d.counted ? 'COUNTED' : 'STOP'} ${d.text}');
  }
  stdout.writeln('refusals: ${denials.length} stop $stop counted $counted');
  exitCode = stop > 0 ? 1 : 0;
}

_Args? _parseArgs(List<String> args) {
  String? log;
  String? job;
  String? tree;
  for (var k = 0; k < args.length; k++) {
    final a = args[k];
    if (a == '--job' || a == '--tree') {
      if (k + 1 >= args.length) return null;
      k++;
      if (a == '--job') {
        job = args[k];
      } else {
        tree = args[k];
      }
    } else if (a.startsWith('--') || log != null) {
      return null;
    } else {
      log = a;
    }
  }
  if (log == null) return null;
  return _Args(log, job ?? _fileNameWithoutExtension(log), tree);
}

String _fileNameWithoutExtension(String path) {
  final name = path.split(RegExp(r'[/\\]')).last;
  final dot = name.lastIndexOf('.');
  return dot > 0 ? name.substring(0, dot) : name;
}

/// The run object: the first line that starts with `{` to the end of the file.
Map<String, Object?> _readRun(String path) {
  final file = File(path);
  if (!file.existsSync()) throw _Unknown('log not found: $path');
  final String text;
  try {
    text = file.readAsStringSync();
  } on FileSystemException {
    throw _Unknown('log unreadable: $path');
  }
  final lines = text.split('\n');
  final start = lines.indexWhere((line) => line.startsWith('{'));
  if (start < 0) throw const _Unknown('no JSON object in the log');
  final Object? decoded;
  try {
    decoded = jsonDecode(lines.sublist(start).join('\n').trim());
  } on FormatException {
    throw const _Unknown('JSON does not parse');
  }
  if (decoded is! Map<String, Object?>)
    throw const _Unknown('JSON is not an object');
  final turns = _intField(decoded, 'num_turns');
  final durationMs = _intField(decoded, 'duration_ms');
  if (turns <= _resumedMaxTurns && durationMs > _resumedRunMs) {
    throw const _Unknown('a resumed run: its JSON covers only the last resume');
  }
  return decoded;
}

int _intField(Map<String, Object?> run, String key) {
  final value = run[key];
  return value is num ? value.toInt() : 0;
}

List<Object?> _denials(Map<String, Object?> run) {
  if (!run.containsKey('permission_denials'))
    throw const _Unknown('no permission_denials field');
  final denials = run['permission_denials'];
  if (denials is! List<Object?>)
    throw const _Unknown('permission_denials is not a list');
  return denials;
}

/// One denial: its tool name and input are the only fields read. Any shape not understood is STOP.
({bool counted, String text}) _classify(Object? denial, String? tree) {
  final tool = denial is Map<String, Object?> ? denial['tool_name'] : null;
  if (denial is! Map<String, Object?> || tool is! String) {
    return (counted: false, text: '<unreadable denial>');
  }
  final input = denial['tool_input'];
  final fields = input is Map<String, Object?>
      ? input
      : const <String, Object?>{};
  if (tool == 'Bash') {
    final command = fields['command'];
    if (command is! String) return (counted: false, text: 'Bash <no command>');
    return (
      counted: bashCountsAsRoutine(command, tree),
      text: _oneLine(command),
    );
  }
  final rawPath = fields['file_path'] ?? fields['path'];
  // Owner decision (Dec 1): a refused read is recorded for any path, a missing path too; it never stops a job.
  final isReader = tool == 'Read' || tool == 'Glob' || tool == 'Grep';
  final counted = isReader && (rawPath == null || rawPath is String);
  return (counted: counted, text: _oneLine(_toolText(tool, fields)));
}

/// A tool call other than Bash is named by its file path, or its pattern (in its path when it has one).
String _toolText(String tool, Map<String, Object?> fields) {
  final filePath = fields['file_path'];
  final pattern = fields['pattern'];
  final path = fields['path'];
  if (filePath is String) return '$tool $filePath';
  if (pattern is String)
    return path is String ? '$tool $pattern in $path' : '$tool $pattern';
  return tool;
}

/// The text on one line: each newline (and carriage return) as two characters, cut at [_textLimitChars] characters.
String _oneLine(String text) {
  final flat = text.replaceAll('\n', r'\n').replaceAll('\r', r'\r');
  return String.fromCharCodes(flat.runes.take(_textLimitChars));
}

// The rules 3 to 5 of docs/briefs/m17/guards1/refusals-rules.md: the command names, and the limits set per name.

/// Commands a routine call may name (rule 3). `cd` is checked apart, and `bash` needs a tools script.
final _commands = _words(
  'grep egrep rg cat head tail cut sort uniq wc echo ls tr diff file stat printf true awk find sed xargs git '
  'flutter dart',
);

/// Commands whose first non-option word is a pattern or a script, not a path (rule 6).
final _scriptCommands = _words('grep egrep rg sed awk');

/// The only git subcommands a routine call may use (rule 4).
final _gitSubcommands = _words('grep log diff show status ls-files');

/// find actions that run a command or write a file (rule 4); `-okdir` and `-fprint*` are added to the list.
final _findBanned = _words('-delete -exec -execdir -ok -okdir');

Set<String> _words(String list) => list.split(' ').toSet();

/// Rules 3 and 4: the command name, and the limits set per name. [name] is never `cd`.
void _checkCommand(String name, List<String> args) {
  if (_toolScript.hasMatch(name)) return;
  if (name == 'bash') {
    if (args.isEmpty || !_toolScript.hasMatch(args.first)) throw const _Stop();
    return;
  }
  if (!_commands.contains(name)) throw const _Stop();
  switch (name) {
    case 'grep':
    case 'egrep':
    case 'rg':
    case 'sed':
    case 'awk':
      _checkOptions(name, args);
      break;
    case 'find':
      _checkFind(args);
      break;
    case 'sort':
      _checkSort(args);
      break;
    case 'uniq':
      _checkUniq(args);
      break;
    case 'git':
      _checkGit(args);
      break;
    case 'flutter':
      _requireFirst(args, const {'test'});
      break;
    case 'dart':
      _requireFirst(args, const {'test', 'analyze'});
      break;
  }
}

void _requireFirst(List<String> args, Set<String> allowed) {
  if (args.isEmpty || !allowed.contains(args.first)) throw const _Stop();
}

/// The command xargs runs is the first word that is not an option; it must pass the same rules, its operands and its
/// script included (rules 4 and 6), as a call of its own.
void _checkXargs(_Checker checker, List<String> args) {
  final inner = args.indexWhere((a) => !a.startsWith('-'));
  if (inner < 0) throw const _Stop();
  final innerArgs = args.sublist(inner + 1);
  // A nested xargs runs its own inner command, so that command gets the same checks, again.
  if (args[inner] == 'xargs') {
    _checkXargs(checker, innerArgs);
    return;
  }
  _checkCommand(args[inner], innerArgs);
  _checkOperands(checker, args[inner], innerArgs);
}

void _checkGit(List<String> args) {
  _requireFirst(args, _gitSubcommands);
  final isGrep = args.first == 'grep';
  for (final a in args) {
    // git takes any unique abbreviation of --output (--out, --ou, --outx ...): every word starting --ou is STOP.
    if (a.startsWith('--ou') || a == '-c') throw const _Stop();
    // grep's -O (a cluster containing O) and its long form --open-files-in-pager run a pager: STOP.
    final isOCluster =
        a.startsWith('-') && !a.startsWith('--') && a.contains('O');
    if (isGrep && (a.startsWith('--op') || isOCluster)) throw const _Stop();
  }
}
