import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The screens and the City code take the time of day from ToyBoardTime (lighting standard T2), never from the
/// coming game's rule. This test fails when a file under lib/src/ui or lib/src/city names [comingGameIsDay] (which
/// covers comingGameIsDayNow) or calls boardTimeFor(. The files under lib/src/night (the provider, the root, the
/// broadcaster) are the readers and are not scanned.
const _banned = ['comingGameIsDay', 'boardTimeFor('];

/// The files that may name a banned word, each with the reason it may.
const _allowed = <String, String>{
  'lib/src/city/city_night.dart': 'defines CityNight.boardTimeFor, the one board-time rule the provider calls',
};

const _scanned = ['lib/src/ui', 'lib/src/city'];

void main() {
  test('no screen or City file reads the coming game time outside ToyBoardTime', () {
    final offenders = <String>[];
    for (final dir in _scanned) {
      for (final entity in Directory(dir).listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final path = entity.path.replaceAll('\\', '/');
        final text = File(entity.path).readAsStringSync();
        final hits = _banned.where(text.contains).toList();
        if (hits.isEmpty) continue;
        if (!_allowed.containsKey(path)) {
          offenders.add('$path (${hits.join(', ')})');
        }
      }
    }
    expect(
      offenders,
      isEmpty,
      reason: 'Read ToyBoardTime.of(context) instead of the coming game rule. Offending files: ${offenders.join('; ')}',
    );
  });

  test('every allow-list entry still names a banned word (no stale entries)', () {
    final stale = <String>[];
    for (final path in _allowed.keys) {
      final file = File(path);
      if (!file.existsSync()) {
        stale.add('$path (missing)');
        continue;
      }
      final text = file.readAsStringSync();
      if (!_banned.any(text.contains)) stale.add(path);
    }
    expect(stale, isEmpty, reason: 'Remove these allow-list entries: ${stale.join('; ')}');
  });
}
