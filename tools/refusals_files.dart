part of 'refusals.dart';

// Rules 4 and 6: which words of a call are paths that must be inside the tree, the sed scripts that write, the writers
// find, sort and uniq, and the path helpers the checker uses.

/// Rule 6: the file operands of a call must be inside the tree, or climb no higher than where the shell is. For grep,
/// egrep, rg, sed and awk the pattern or script is no path: it is the word after `-e` (or awk's `-F` and `-v`), else the
/// first word that is not an option. A sed script is checked for writes (rule 4).
void _checkOperands(_Checker checker, String name, List<String> args) {
  final patterned = _scriptCommands.contains(name);
  final patternGiven = patterned && name != 'awk' && args.any(_givesPattern);
  var valueNext =
      false; // the word after an option whose next word is a pattern or script
  var plainOnly = false; // after `--`
  var operandSeen = false;
  for (final a in args) {
    if (valueNext) {
      valueNext = false;
      if (name == 'sed') _checkSedScript(a);
    } else if (!plainOnly && a == '--') {
      plainOnly = true;
    } else if (!plainOnly && a.startsWith('-') && a != '-') {
      if (name == 'sed' && _sedReadsFile(a)) throw const _Stop();
      valueNext = patterned && _takesScript(name, a);
    } else if (patterned && !patternGiven && !operandSeen) {
      operandSeen = true;
      if (name == 'sed') _checkSedScript(a);
    } else {
      operandSeen = true;
      if (_isCandidate(a) && !checker._pathOk(a) && !_isOutsideTree(checker, a))
        throw const _Stop();
    }
  }
}

/// Rule 6 (owner decision, Dec 1): a path outside the job's tree is COUNTED, not STOP, when every other rule passes.
/// It is absolute, `~`, or a `..` climb above the shell's depth. A `$` word is never one (rule 8); with no --tree
/// nothing is known to be outside, so it stays STOP.
bool _isOutsideTree(_Checker checker, String a) {
  if (checker._tree == null || a.startsWith(r'$')) return false;
  return _isAbsolute(a) || a.startsWith('~') || !_climbsOk(a, checker._depth);
}

/// True for an option word whose letters end in `e` or `f`, so the next word is a pattern, a script or a file.
bool _givesPattern(String a) =>
    a.startsWith('-') &&
    !a.startsWith('--') &&
    (a.endsWith('e') || a.endsWith('f'));

/// True for an option whose next word is a pattern or script, not a path (rule 6): `-e` (or a cluster ending in e), and
/// awk's `-F` and `-v`. A `-f` file is a path, so it is not in the list.
bool _takesScript(String name, String a) {
  if (name == 'awk') return a == '-F' || a == '-v';
  return _givesPattern(a) && a.endsWith('e');
}

/// Rule 4: sed reads its script from a file with `-f` or `--file`, attached or in a cluster. The file's text is never
/// read, so any such option is STOP (fail closed).
bool _sedReadsFile(String a) =>
    a.startsWith('--file') || (!a.startsWith('--') && a.contains('f'));

/// Rule 4: a sed script that writes a file (`w`, or the `w` flag of `s`) or runs a shell (`e`) is STOP. Only the commands
/// listed here are read; any other command is STOP too, because the parser does not understand it.
void _checkSedScript(String script) {
  var i = 0;
  while (i < script.length) {
    final c = script[i];
    if (' \t\n;,!~+\$0123456789$_singleQuotedDollar'.contains(c)) {
      i++;
    } else if (c == '/') {
      i = _sedDelimited(script, i + 1, '/') + 1;
    } else if (c == 's') {
      i = _sedSubst(script, i);
    } else if ('{}=pPdDnNgGhHxzlqQF'.contains(c)) {
      i++;
    } else {
      throw const _Stop();
    }
  }
}

/// The `s` command at [start]: its pattern and replacement are skipped; a `w` or `e` flag is STOP. Returns the index of
/// the first character after the flags.
int _sedSubst(String script, int start) {
  if (start + 1 >= script.length) throw const _Stop();
  final delim = script[start + 1];
  final patternEnd = _sedDelimited(script, start + 2, delim);
  var k = _sedDelimited(script, patternEnd + 1, delim) + 1;
  while (k < script.length && !';}\n'.contains(script[k])) {
    if (!'gpiImM0123456789'.contains(script[k])) throw const _Stop();
    k++;
  }
  return k;
}

/// The index of the next unescaped [delim] at or after [from]; a sed script without one is STOP.
int _sedDelimited(String script, int from, String delim) {
  var k = from;
  while (k < script.length) {
    if (script[k] == r'\') {
      k += 2;
    } else if (script[k] == delim) {
      return k;
    } else {
      k++;
    }
  }
  throw const _Stop();
}

/// Rule 4: find writes a file with `-fls` and `-fprint*`, and runs a command with `-exec*` and `-ok*` (the list).
void _checkFind(List<String> args) {
  for (final a in args) {
    if (_findBanned.contains(a) || a == '-fls' || a.startsWith('-fprint'))
      throw const _Stop();
  }
}

/// Rule 4: sort writes its output to a file with `-o` or `--output`, attached or not.
void _checkSort(List<String> args) {
  for (final a in args) {
    final shortCluster = a.startsWith('-') && !a.startsWith('--');
    if (a.startsWith('--output') || (shortCluster && a.contains('o')))
      throw const _Stop();
  }
}

/// Rule 4: uniq with two plain operands (an input and an output file) writes a file.
void _checkUniq(List<String> args) {
  if (args.where((a) => !a.startsWith('-')).length > 1) throw const _Stop();
}

/// The canonical form of an absolute [path] (slashes, drive letter, msys `/e/...`, `..` resolved), or null when it
/// climbs above the root.
String? _canon(String path) {
  var rest = path.replaceAll(r'\', '/');
  var drive = '';
  final withDrive = RegExp(r'^/?([A-Za-z]):(.*)$').firstMatch(rest);
  final msys = RegExp(r'^/([A-Za-z])(/.*)?$').firstMatch(rest);
  if (withDrive != null) {
    drive = (withDrive.group(1) ?? '').toLowerCase();
    rest = withDrive.group(2) ?? '';
  } else if (msys != null) {
    drive = (msys.group(1) ?? '').toLowerCase();
    rest = msys.group(2) ?? '';
  }
  final parts = <String>[];
  for (final seg in rest.split('/')) {
    if (seg.isEmpty || seg == '.') continue;
    if (seg != '..') {
      parts.add(seg);
      continue;
    }
    if (parts.isEmpty) return null;
    parts.removeLast();
  }
  return '${drive.isEmpty ? '' : '$drive:'}/${parts.join('/')}';
}

/// The canonical [tree], or null when none was given or it is not absolute.
String? _treeCanonOf(String? tree) =>
    tree != null && _isAbsolute(tree) ? _canon(tree) : null;

bool _insideTree(String path, String? tree) {
  if (tree == null) return false;
  final p = _canon(path);
  return p != null &&
      (p == tree || p.startsWith(tree.endsWith('/') ? tree : '$tree/'));
}

/// A relative path whose `..` segments never climb above [depth] (rule 6).
bool _climbsOk(String path, int depth) {
  var d = depth;
  for (final seg in path.split(_separators)) {
    if (seg != '..') continue;
    d--;
    if (d < 0) return false;
  }
  return true;
}
