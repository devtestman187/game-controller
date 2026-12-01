part of 'refusals.dart';

// The Bash rules of docs/briefs/m17/guards1/refusals-rules.md: the tokenizer (rules 1, 2, 5) and the checker (rule 6).

final _toolScript = RegExp(r'^tools/[A-Za-z0-9_.-]+\.sh$');
final _assignment = RegExp(r'^[A-Za-z_][A-Za-z0-9_]*=');
final _drive = RegExp(r'^[A-Za-z]:');
final _separators = RegExp(r'[/\\]');

/// True when [command], a refused Bash call, is routine for a job whose worktree is [tree]: every simple command in it
/// passes the rules. [tree] is null when no `--tree` was given, so no path is inside the tree.
bool bashCountsAsRoutine(String command, String? tree) {
  final text = command.trim();
  if (text.isEmpty) return false;
  try {
    final checker = _Checker(tree);
    for (final words in _Tokens(text, checker).simpleCommands()) {
      checker.checkSimple(words);
    }
    return true;
  } on _Stop {
    return false;
  }
}

/// True when a Read, Glob or Grep call on [path] is routine: a path inside [tree], or a relative path that does not
/// climb above where the tool starts. No path at all means the tree itself.
bool toolPathCountsAsRoutine(String? path, String? tree) {
  if (path == null) return tree != null;
  if (path.startsWith(r'$') || path.startsWith('~')) return false;
  if (!_isAbsolute(path)) return _climbsOk(path, 0);
  return _insideTree(path, _treeCanonOf(tree));
}

/// Splits a Bash command into simple commands and keeps the words of each; the allowed redirects are dropped.
/// The commands inside `$( )` and backticks are checked on the way, by [_checker] on a copy of its depth.
class _Tokens {
  _Tokens(this._s, this._checker);

  final String _s;
  final _Checker _checker;
  int _i = 0;
  final List<List<String>> _simples = [];
  List<String> _words = [];
  final StringBuffer _buf = StringBuffer();
  bool _inWord = false;
  bool _quoted = false;

  /// Between a redirect operator and its target word: the fd of the redirect, or null when none is pending.
  String? _redirectFd;

  /// The `>&` form: its target must be the digit 1 after fd 2.
  bool _redirectDup = false;

  List<List<String>> simpleCommands() {
    while (_i < _s.length) {
      _step();
    }
    _endWord();
    _endSimple();
    return _simples;
  }

  void _step() {
    final c = _s[_i];
    if (c == ' ' || c == '\t' || c == '\r') {
      _endWord();
      _i++;
    } else if (c == '\n' || c == ';') {
      _endWord();
      _endSimple();
      _i++;
    } else if (c == '|') {
      _endWord();
      _endSimple();
      _i += _at(_i + 1, '|') ? 2 : 1;
    } else if (c == '&') {
      _endWord();
      if (_at(_i + 1, '>')) {
        _i++;
        _redirect('&');
      } else {
        _endSimple();
        _i += _at(_i + 1, '&') ? 2 : 1;
      }
    } else if (c == '>') {
      // A digit word right before `>` is the fd of the redirect (`2>`), not an argument.
      final word = _buf.toString();
      final isFd = _inWord && !_quoted && (word == '1' || word == '2');
      if (isFd) {
        _clearWord();
      } else {
        _endWord();
      }
      _redirect(isFd ? word : '');
    } else if (c == '<' || c == '(' || c == ')') {
      throw const _Stop();
    } else if (c == '`' || (c == r'$' && _at(_i + 1, '('))) {
      _substitute(quote: false);
    } else if (c == "'") {
      _single();
    } else if (c == '"') {
      _double();
    } else if (c == r'\') {
      if (_i + 1 >= _s.length) throw const _Stop();
      _add(_s.substring(_i, _i + 2));
      _i += 2;
    } else {
      _add(c);
      _i++;
    }
  }

  /// [_i] is at a `>`: reads the operator; the target is the next word.
  void _redirect(String fd) {
    if (_redirectFd != null || _at(_i + 1, '>')) throw const _Stop();
    _redirectDup = _at(_i + 1, '&');
    _i += _redirectDup ? 2 : 1;
    _redirectFd = fd;
  }

  /// Ends the current word. A redirect target is checked here (rule 5); any other word is kept.
  void _endWord() {
    if (!_inWord) return;
    final word = _buf.toString();
    _clearWord();
    final fd = _redirectFd;
    if (fd == null) {
      _words.add(word);
      return;
    }
    _redirectFd = null;
    final allowed = _redirectDup
        ? (fd == '2' && word == '1')
        : word == '/dev/null';
    if (!allowed) throw const _Stop();
  }

  void _endSimple() {
    if (_redirectFd != null || _words.isEmpty) throw const _Stop();
    _simples.add(_words);
    _words = [];
  }

  void _single() {
    final end = _s.indexOf("'", _i + 1);
    if (end < 0) throw const _Stop();
    _add(_s.substring(_i + 1, end), quote: true);
    _i = end + 1;
  }

  /// A double-quoted part: a backslash pair is kept as written, a substitution inside is checked as outside.
  void _double() {
    _i++;
    _inWord = true;
    _quoted = true;
    while (true) {
      if (_i >= _s.length) throw const _Stop();
      final c = _s[_i];
      if (c == '"') {
        _i++;
        return;
      }
      if (c == '`' || (c == r'$' && _at(_i + 1, '('))) {
        _substitute(quote: true);
      } else if (c == r'\') {
        if (_i + 1 >= _s.length) throw const _Stop();
        _add(_s.substring(_i, _i + 2), quote: true);
        _i += 2;
      } else {
        _add(c, quote: true);
        _i++;
      }
    }
  }

  /// A `$( )` or backtick substitution at [_i]: its commands are checked as their own (rule 1); the word keeps its text.
  void _substitute({required bool quote}) {
    final backtick = _s[_i] == '`';
    final open = backtick ? _i + 1 : _i + 2;
    final end = backtick ? _closeAt(open, '`') : _closeParen(open);
    if (end < 0) throw const _Stop();
    final inner = _checker.substitution();
    for (final words in _Tokens(
      _s.substring(open, end),
      inner,
    ).simpleCommands()) {
      inner.checkSimple(words);
    }
    _add(_s.substring(_i, end + 1), quote: quote);
    _i = end + 1;
  }

  /// The index of the `)` that closes a `$(` whose body starts at [start], or -1.
  int _closeParen(int start) {
    var depth = 0;
    var k = start;
    while (k < _s.length) {
      final c = _s[k];
      if (c == "'" || c == '"') {
        final end = c == "'" ? _s.indexOf("'", k + 1) : _closeAt(k + 1, '"');
        if (end < 0) return -1;
        k = end + 1;
        continue;
      }
      if (c == r'\') {
        k += 2;
        continue;
      }
      if (c == '(') depth++;
      if (c == ')') {
        if (depth == 0) return k;
        depth--;
      }
      k++;
    }
    return -1;
  }

  /// The index of [close] at or after [start], skipping backslash pairs, or -1.
  int _closeAt(int start, String close) {
    var k = start;
    while (k < _s.length) {
      if (_s[k] == close) return k;
      k += _s[k] == r'\' ? 2 : 1;
    }
    return -1;
  }

  void _add(String text, {bool quote = false}) {
    _inWord = true;
    if (quote) _quoted = true;
    _buf.write(text);
  }

  void _clearWord() {
    _buf.clear();
    _inWord = false;
    _quoted = false;
  }

  bool _at(int k, String ch) => k < _s.length && _s[k] == ch;
}

/// Checks the simple commands of one Bash call in order. [_depth] is how far below the tree the shell is (set by `cd`).
class _Checker {
  _Checker(String? tree) : this._(_treeCanonOf(tree), 0);

  _Checker._(this._tree, this._depth);

  final String? _tree;
  int _depth;

  /// The checker for a `$( )` body: it starts where this one is, and its `cd` cannot move this one.
  _Checker substitution() => _Checker._(_tree, _depth);

  void checkSimple(List<String> words) {
    final name = words.first;
    if (_assignment.hasMatch(name)) throw const _Stop();
    final args = words.sublist(1);
    if (name == 'cd') {
      _cd(args);
      return;
    }
    _checkCommand(name, args);
    _checkPaths(name, args);
  }

  /// `cd` takes one directory: a relative one moves the depth, an absolute one inside the tree resets it.
  void _cd(List<String> args) {
    if (args.length != 1) throw const _Stop();
    final dir = args.first;
    final unknownStart =
        dir.startsWith('-') || dir.startsWith('~') || dir.startsWith(r'$');
    if (dir.isEmpty || unknownStart) throw const _Stop();
    if (_isAbsolute(dir)) {
      if (!_insideTree(dir, _tree)) throw const _Stop();
      _depth = 0;
      return;
    }
    var depth = _depth;
    for (final seg in dir.split(_separators)) {
      if (seg == '..') {
        depth--;
        if (depth < 0) throw const _Stop();
      } else if (seg.isNotEmpty && seg != '.') {
        depth++;
      }
    }
    _depth = depth;
  }

  /// Rule 6: a candidate path must be inside the tree; the word after -e or -E is a pattern, not a path.
  void _checkPaths(String name, List<String> args) {
    final scriptName = _scriptCommands.contains(name);
    final flagPattern = _flagPatternCommands.contains(name);
    var scriptSeen = false;
    var patternNext = false;
    for (final a in args) {
      if (patternNext) {
        patternNext = false;
      } else if (a.startsWith('-')) {
        patternNext = flagPattern && (a == '-e' || a == '-E');
        scriptSeen |= patternNext || (scriptName && a == '-f');
      } else if (scriptName && !scriptSeen) {
        scriptSeen = true;
      } else if (_isCandidate(a) && !_pathOk(a)) {
        throw const _Stop();
      }
    }
  }

  bool _pathOk(String path) {
    // A word that starts with a substitution is no path start (rule 6): only its `..` segments are judged.
    if (path.startsWith(r'$(')) return _tree != null && _climbsOk(path, _depth);
    if (path.startsWith(r'$') || path.startsWith('~')) return false;
    if (_isAbsolute(path)) return _insideTree(path, _tree);
    return _tree != null && _climbsOk(path, _depth);
  }
}

bool _isAbsolute(String path) =>
    path.startsWith('/') || path.startsWith(r'\') || _drive.hasMatch(path);

/// A candidate path (rule 6): absolute, home, a variable home, or with a `..` segment.
bool _isCandidate(String a) =>
    _isAbsolute(a) ||
    a.startsWith('~') ||
    a.startsWith(r'$HOME') ||
    a.startsWith(r'${HOME}') ||
    a.split(_separators).contains('..');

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
