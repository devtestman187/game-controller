part of 'refusals.dart';

// Rule 7: the options of grep, egrep, rg, sed and awk, and rule 4's awk program. An option not on the list is STOP.

final _digitsOnly = RegExp(r'^[0-9]+$');

/// Rule 7: each option of a grep, egrep, rg, sed or awk call is on the list, or the call is STOP. After `--` every word
/// is an operand. The awk program (rule 4) is the first word that is not an option or an option's value.
void _checkOptions(String name, List<String> args) {
  var next = 0;
  var plainOnly = false;
  var programSeen = false;
  while (next < args.length) {
    final a = args[next++];
    if (plainOnly || !a.startsWith('-') || a == '-') {
      if (name == 'awk' && !programSeen) {
        programSeen = true;
        _checkAwkProgram(a);
      }
    } else if (a == '--') {
      plainOnly = true;
    } else if (a.startsWith('--')) {
      if (!_longOptionOk(name, a)) throw const _Stop();
    } else if (name == 'awk') {
      next = _awkOption(a, args, next);
    } else {
      next = _shortCluster(name, a, args, next);
    }
  }
}

/// The long options of rule 7: sed's quiet, silent and regexp-extended; grep's include, exclude and color=never.
bool _longOptionOk(String name, String a) {
  if (name == 'awk') return false;
  if (name == 'sed')
    return a == '--quiet' || a == '--silent' || a == '--regexp-extended';
  return a.startsWith('--include=') ||
      a.startsWith('--exclude=') ||
      a == '--color=never';
}

/// awk's options (rule 7): `-F <sep>` or `-F<sep>`, and `-v NAME=value`; any other option is STOP. Returns the index of
/// the next word that the option does not use.
int _awkOption(String a, List<String> args, int next) {
  if (a.length > 2 && a.startsWith('-F')) return next;
  if (a == '-F' || a == '-v') return _valueWord(args, next);
  throw const _Stop();
}

/// The word after an option that takes a value; a missing value is STOP. Returns the index after it.
int _valueWord(List<String> args, int next) {
  if (next >= args.length) throw const _Stop();
  return next + 1;
}

/// A cluster of short options of grep, egrep, rg or sed (rule 7). A final `e` or `f` takes the next word (a pattern,
/// a script or a file). grep's `-A`, `-B`, `-C` and `-m` take a number, attached or as the next word.
int _shortCluster(String name, String a, List<String> args, int next) {
  final letters = name == 'sed' ? 'nErs' : 'nrilcEohvwFq';
  for (var j = 1; j < a.length; j++) {
    final c = a[j];
    if (letters.contains(c)) continue;
    if (j == a.length - 1 && (c == 'e' || c == 'f'))
      return _valueWord(args, next);
    if (name == 'sed' || !'ABCm'.contains(c)) throw const _Stop();
    final number = a.substring(j + 1);
    if (number.isNotEmpty) {
      if (!_digitsOnly.hasMatch(number)) throw const _Stop();
      return next;
    }
    if (next >= args.length || !_digitsOnly.hasMatch(args[next]))
      throw const _Stop();
    return next + 1;
  }
  return next;
}

/// Rule 4: awk's program may not write to a file, run a command or read from a pipe. awk takes `system (` as well as
/// `system(`, so the word is looked for, not the call.
void _checkAwkProgram(String program) {
  if (['>', 'system', 'getline', '|'].any(program.contains))
    throw const _Stop();
}
