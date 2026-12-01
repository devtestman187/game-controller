part of 'refusals.dart';

/// The flag letters that may follow an `s` command's closing delimiter; a `w` among them writes a file.
final _sedFlags = RegExp(r'[A-Za-z0-9]*');

/// The sed scripts of a call (rule 4): each `-e` value, or else the first word that is not an option. A `-f` file
/// cannot be read here, so once one is given the plain words are file operands and no script is taken from them.
List<String> _sedScripts(List<String> args) {
  final scripts = <String>[];
  var fileGiven = false;
  for (var k = 0; k < args.length; k++) {
    final a = args[k];
    if (a == '-e' && k + 1 < args.length) {
      k++;
      scripts.add(args[k]);
    } else if (a == '-f') {
      fileGiven = true;
      k++;
    } else if (!a.startsWith('-') && scripts.isEmpty && !fileGiven) {
      scripts.add(a);
    }
  }
  return scripts;
}

/// True when a sed script writes a file (rule 4): a `w` or `W` command, or an `s` command with a `w` flag. The text of
/// an address, of an `s` or `y` part, of a label and of an `a`, `i`, `c`, `r`, `R` or `#` line is not a command, so it
/// is skipped. A part that is not closed is taken as a write, since sed would fail on it.
bool _sedWrites(String script) {
  var i = 0;
  while (i < script.length) {
    final c = script[i];
    if (c == 'w' || c == 'W') return true;
    if (c == '/' || c == r'\' || c == 's' || c == 'y') {
      final delim = (c == '/' || i + 1 >= script.length) ? '/' : script[i + 1];
      var k = _afterPart(script, c == '/' ? i + 1 : i + 2, delim);
      if (k >= 0 && (c == 's' || c == 'y')) k = _afterPart(script, k, delim);
      if (k < 0) return true;
      if (c == 's') {
        final flags = _sedFlags.matchAsPrefix(script, k)?.group(0) ?? '';
        if (flags.contains('w')) return true;
        k += flags.length;
      } else if (c == '/' || c == r'\') {
        while (k < script.length && 'IM'.contains(script[k])) {
          k++;
        }
      }
      i = k;
    } else if ('aicrR#'.contains(c)) {
      i = _indexOfAny(script, i + 1, '\n');
    } else if ('btT:'.contains(c)) {
      i = _indexOfAny(script, i + 1, ' \t;\n');
    } else {
      i++;
    }
  }
  return false;
}

/// The index after the closing [delim] of a sed part that starts at [from]; a backslash escapes the next character.
/// Returns -1 when the part is not closed.
int _afterPart(String script, int from, String delim) {
  var k = from;
  while (k < script.length) {
    if (script[k] == r'\') {
      k += 2;
    } else if (script[k] == delim) {
      return k + 1;
    } else {
      k++;
    }
  }
  return -1;
}

/// The index of the first character at or after [from] that is one of [stops], or the length of [text] when none is.
int _indexOfAny(String text, int from, String stops) {
  var k = from;
  while (k < text.length && !stops.contains(text[k])) {
    k++;
  }
  return k;
}

/// sort writes its result to a file with `-o`, also inside a cluster such as `-no FILE`, or with `--output`. getopt
/// takes an unambiguous prefix of a long option, and `--o` is one only for `--output`.
void _checkSort(List<String> args) {
  for (final a in args) {
    final shortCluster = a.startsWith('-') && !a.startsWith('--');
    if (a.startsWith('--o') || (shortCluster && a.contains('o')))
      throw const _Stop();
  }
}

/// The options of uniq that take a value, so the word after them is not an operand.
final _uniqValueOptions = _words(
  '-f -s -w --skip-fields --skip-chars --check-chars',
);

/// uniq reads an INPUT and writes an OUTPUT: a second operand is the file it writes (rule 4).
void _checkUniq(List<String> args) {
  var operands = 0;
  for (var k = 0; k < args.length; k++) {
    if (_uniqValueOptions.contains(args[k])) {
      k++;
    } else if (!args[k].startsWith('-')) {
      operands++;
    }
  }
  if (operands > 1) throw const _Stop();
}
