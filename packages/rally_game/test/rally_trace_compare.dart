/// How a fresh recording is compared with a committed trace, and what a set of
/// traces covers.
library;

// Room for the last bits of sine and arctangent to differ between machines.
const double _tolerance = 1e-9;

/// The first difference between two decoded JSON values as `path: got, want`,
/// or null. Fractional numbers may differ by up to 1e-9; all else is exact.
String? traceDiff(Object? committed, Object? fresh, [String path = r'$']) {
  if (committed is Map<String, Object?> && fresh is Map<String, Object?>) {
    return _mapDiff(committed, fresh, path);
  }
  if (committed is List<Object?> && fresh is List<Object?>) {
    if (committed.length != fresh.length) {
      return '$path: length ${committed.length}, fresh ${fresh.length}';
    }
    for (var i = 0; i < committed.length; i++) {
      final diff = traceDiff(committed[i], fresh[i], '$path[$i]');
      if (diff != null) return diff;
    }
    return null;
  }
  final same = committed is double && fresh is double
      ? (committed - fresh).abs() <= _tolerance
      : committed.runtimeType == fresh.runtimeType && committed == fresh;
  return same ? null : '$path: $committed, fresh $fresh';
}

String? _mapDiff(Map<String, Object?> committed, Map<String, Object?> fresh, String path) {
  if (committed.length != fresh.length || !committed.keys.every(fresh.containsKey)) {
    return '$path: keys ${committed.keys.toList()}, fresh ${fresh.keys.toList()}';
  }
  for (final key in committed.keys) {
    final diff = traceDiff(committed[key], fresh[key], '$path.$key');
    if (diff != null) return diff;
  }
  return null;
}

// Mark names that stand for a thing of the item world.
const _itemMarks = {'bolt', 'shield', 'cone', 'puddle'};

/// What the traces show happening: car counts, help settings, items hit, boost
/// levels, the rabbit, catch-up, the last call and how races ended.
Set<String> traceCoverage(Iterable<Map<String, Object?>> traces) {
  final seen = <String>{};
  for (final trace in traces) {
    final settings = trace['settings']! as Map<String, Object?>;
    seen
      ..add('cars:${(settings['cars']! as List<Object?>).length}')
      ..add('help:${settings['help']}')
      ..add('end:${trace['end']}');
    for (final mark in trace['marks']! as List<Object?>) {
      final name = (mark! as List<Object?>)[2]! as String;
      if (_itemMarks.contains(name)) {
        seen.add('item:$name');
      } else if (name.startsWith('boost')) {
        seen.add('boost:${name.substring(5)}');
      } else {
        seen.add(name);
      }
    }
    final events = trace['events']! as List<Object?>;
    if (events.any((e) => (e! as List<Object?>)[2] == 'padBoost')) seen.add('item:pad');
  }
  return seen;
}
