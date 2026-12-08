/// Reads for the entries a frame carries as short lists (the cat's and the present's): a value that doesn't fit is a
/// [FormatException], the one error the receive path drops a frame for, never a TypeError or RangeError.
library;

/// The list [json] must be, with at least [length] entries.
List<Object?> wireList(Object? json, int length, String what) {
  if (json is! List || json.length < length) throw FormatException('$what must be a list of $length values');
  return json;
}

/// Entry [i] of [list] as an int in [min]..[max].
int wireInt(List<Object?> list, int i, String what, {required int min, int max = 1 << 31}) {
  final value = list[i];
  if (value is! int || value < min || value > max) throw FormatException('$what entry $i must be $min..$max');
  return value;
}

/// Entry [i] of [list] as a number.
num wireNum(List<Object?> list, int i, String what) {
  final value = list[i];
  if (value is! num || !value.isFinite) throw FormatException('$what entry $i must be a number');
  return value;
}
