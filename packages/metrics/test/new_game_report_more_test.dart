import 'package:metrics/metrics.dart';
import 'package:test/test.dart';

// Made-up schema 2 records for the second half of the report. Every expected
// value is counted by hand next to it. A group under 5 shows "few".

const phoneZ = {
  'type': 'phone',
  'app': 'new 1.1',
  'device': {'kind': 'phone', 'model': 'Phone Z'},
};
const joined = {'tries': 2, 'tookS': 3};

Map<String, Object?> rec(
  String id, {
  Object? host = const {'type': 'tv', 'app': 'new 1.0'},
  List<Object?> players = const [],
  List<Object?> rounds = const [],
  Object? pages,
  Object? scenes,
  Object? start,
  Object? errors,
}) => {
  'schema': 2,
  'id': id,
  'date': '2027-01-01',
  'durationS': 60,
  'host': host,
  'party': {
    'length': 'short',
    'ended': 'end',
    'way': 'alone',
    'players': 2,
    'settings': {'bump': 'soft'},
  },
  'players': players,
  'rounds': rounds,
  'pages': pages,
  'scenes': scenes,
  'start': start,
  'errors': errors,
};

/// The cells of the row [label] in the table under [title] (the line after
/// the title is the header; the table ends at the first blank line).
List<String>? rowIn(String report, String title, String label) {
  final lines = report.split('\n');
  final start = lines.indexWhere((l) => l.trim() == title);
  if (start < 0) return null;
  for (var i = start + 1; i < lines.length && lines[i].trim().isNotEmpty; i++) {
    final line = lines[i].trim();
    // A label may hold spaces ("TV One"): it is matched whole, then the cells.
    if (line == label || line.startsWith('$label ')) {
      final rest = line.substring(label.length).trim();
      return [
        label,
        for (final c in rest.split(RegExp(r'\s+')))
          if (c.isNotEmpty) c,
      ];
    }
  }
  return null;
}

/// Three parties (A, B, C), one damaged host (D) and one schema 1 record.
List<Map<String, Object?>> threeParties() => [
  rec(
    'a',
    host: {
      'type': 'tv',
      'app': 'new 1.0',
      'device': {'kind': 'tv', 'model': 'TV One'},
    },
    players: [
      {
        'player': 1,
        'local': true,
        'look': {'animal': 'cat', 'face': 'happy', 'hat': 'cap'},
        'fun': 3,
        'touch': {
          'rally': {
            'touches': 50,
            'presses': {'a': 10},
            'empty': {'c1': 4},
            'near': {'b1': 2},
            'slide': {'b1': 1},
            'rapid': {'a': 3},
          },
        },
      },
      {
        'player': 2,
        'device': {'kind': 'phone', 'model': 'Phone X'},
        'look': {'animal': 'dog', 'face': 'happy'},
        'fun': 2,
        'touch': {
          'rally': {
            'touches': 100,
            'empty': {'c1': 6, 'c2': 2},
            'near': {'b1': 5},
            'slide': <String, Object?>{},
            'rapid': {'a': 4},
          },
        },
        'errors': 1,
        'join': {
          'tries': 2,
          'tookS': 4,
          'failed': {'timeout': 1},
        },
      },
      {
        'player': 3,
        'look': {'animal': 'cat', 'face': 'sleepy', 'hat': 'cap'},
      },
    ],
    rounds: [
      {
        'game': 'rally',
        'frames': {'drawn': 100, 'late': 5, 'worstMs': 40},
      },
      {
        'game': 'shape',
        'frames': {'drawn': 50, 'late': 0, 'worstMs': 20},
      },
    ],
    pages: {'title': 10, 'lobby': 20},
    scenes: {
      'podium': {'shown': 1, 'skipped': 0},
      'trophy': {'shown': 0, 'skipped': 1},
    },
    start: {'loadS': 4, 'firstGameS': 30},
    errors: 2,
  ),
  rec(
    'b',
    host: {
      'type': 'phone',
      'app': 'new 1.1',
      'device': {'kind': 'phone', 'model': 'Phone X'},
    },
    players: [
      {
        'player': 1,
        'device': {'kind': 'phone'},
        'look': {'animal': 'cat', 'face': 'sleepy', 'hat': 'cap'},
        'fun': 1,
        'touch': {
          'shape': {
            'touches': 40,
            'empty': {'g1': 1, 'g2': 3},
            'near': <String, Object?>{},
            'slide': {'b': 2},
            'rapid': {'a': 0},
          },
        },
        'errors': 0,
      },
      {
        'player': 2,
        'local': true,
        'look': {'animal': 'cat', 'face': 'happy'},
        'fun': 3,
        'touch': {
          'shape': {
            'touches': 60,
            'empty': {'g1': 2},
            'near': {'b': 1},
            'slide': {'b': 3},
            'rapid': {'a': 1},
          },
        },
        'join': {'tries': 1, 'tookS': 2, 'failed': <String, Object?>{}},
      },
      'junk',
    ],
    rounds: [
      {
        'game': 'rally',
        'frames': {'drawn': 10, 'late': 1, 'worstMs': 60},
      },
    ],
    pages: {'title': 4, 'setup': 8},
    scenes: {
      'podium': {'shown': 1, 'skipped': 1},
    },
    start: {'loadS': 6},
    errors: 0,
  ),
  rec(
    'c',
    host: {
      'type': 'tablet',
      'app': 'new 1.0',
      'device': {'kind': 'tablet', 'model': 'Tab Y'},
    },
    players: [
      {
        'player': 1,
        'local': true,
        'look': {'animal': 'cat'},
        'fun': 3,
        'touch': {
          'rally': {'touches': 10},
        },
      },
      {
        'player': 2,
        'device': 'x',
        'join': {
          'tries': 3,
          'tookS': 'x',
          'failed': {'full': 2},
        },
      },
    ],
    rounds: [
      {
        'game': 'rally',
        'frames': {'drawn': 'x', 'late': 2, 'worstMs': 30},
      },
    ],
    pages: {'title': 'x'},
    start: {'loadS': 2, 'firstGameS': 12},
    errors: 'x',
  ),
  // Damaged host: no device, no app. Its local player has no device to use.
  rec(
    'd',
    host: 'tv',
    players: [
      {
        'player': 1,
        'local': true,
        'look': {'animal': 'dog'},
        'fun': 2,
        'touch': {
          'rally': {
            'touches': 20,
            'empty': {'c1': 2},
          },
        },
        'errors': 1,
      },
    ],
  ),
  // Schema 1: never counted.
  {
    'schema': 1,
    'id': 'old',
    'players': [
      {
        'player': 1,
        'look': {'animal': 'fish'},
      },
    ],
  },
];

/// Five phone players in party E, and four more parties (F1 to F4) on the
/// same phone model. Every expected value is counted by hand in the test.
List<Map<String, Object?>> fivePlayers() {
  Map<String, Object?> fox(int n, Object? touch, [Map<String, Object?> more = const {}]) => {
    'player': n,
    'device': {'kind': 'phone'},
    'look': {'animal': 'fox'},
    'fun': 3,
    'join': joined,
    'touch': {'rally': touch},
    ...more,
  };
  return [
    rec(
      'e',
      host: phoneZ,
      players: [
        fox(
          1,
          {
            'touches': 50,
            'presses': {'a': 10},
            'empty': {'c1': 4},
            'near': {'b1': 2},
            'slide': {'b1': 1},
            'rapid': {'a': 3},
          },
          {'errors': 1},
        ),
        fox(2, {
          'touches': 50,
          'empty': {'c1': 6, 'c2': 2},
          'near': {'b1': 5},
          'slide': <String, Object?>{},
          'rapid': {'a': 4},
        }),
        fox(3, {
          'touches': 50,
          'empty': <String, Object?>{},
          'near': <String, Object?>{},
          'slide': {'b1': 2},
          'rapid': {'a': 0},
        }),
        fox(4, {'touches': 50}),
        fox(5, {
          'touches': 'x',
          'empty': {'c1': 3},
          'near': {'b1': 1},
          'slide': {'b1': 1},
          'rapid': {'a': 1},
        }),
      ],
      rounds: [
        {
          'game': 'rally',
          'frames': {'drawn': 100, 'late': 5, 'worstMs': 40},
        },
        {
          'game': 'rally',
          'frames': {'drawn': 100, 'late': 0, 'worstMs': 55},
        },
        {
          'game': 'shape',
          'frames': {'drawn': 50, 'late': 5, 'worstMs': 20},
        },
        {
          'game': 'shape',
          'frames': {'drawn': 50, 'late': 0, 'worstMs': 30},
        },
        {
          'game': 'rally',
          'frames': {'drawn': 100, 'late': 10, 'worstMs': 70},
        },
        {'game': 'rally'},
      ],
      pages: {'end': 10},
      scenes: {
        'podium': {'shown': 1, 'skipped': 0},
      },
      start: {'loadS': 2, 'firstGameS': 5},
      errors: 1,
    ),
    rec(
      'f1',
      host: phoneZ,
      pages: {'end': 20},
      scenes: {
        'podium': {'shown': 1, 'skipped': 1},
      },
      start: {'loadS': 4, 'firstGameS': 10},
      errors: 0,
    ),
    rec(
      'f2',
      host: phoneZ,
      players: [
        {'player': 1, 'errors': 3},
      ],
      pages: {'end': 30},
      scenes: {
        'podium': {'shown': 0, 'skipped': 1},
      },
      start: {'loadS': 4},
      errors: 2,
    ),
    rec(
      'f3',
      host: phoneZ,
      pages: {'end': 40},
      scenes: {
        'podium': {'shown': 1, 'skipped': 0},
      },
      start: {'loadS': 6, 'firstGameS': 20},
      errors: 0,
    ),
    rec(
      'f4',
      host: phoneZ,
      pages: {'end': 50},
      scenes: {
        'podium': {'shown': 1, 'skipped': 0},
      },
      start: {'loadS': 6, 'firstGameS': 25},
      errors: 1,
    ),
  ];
}

void main() {
  test('looks, controls, pictures, fun, pages, scenes, start, joining and errors on three made-up parties', () {
    final report = newGameReport(threeParties());

    // Animals: cat in A1, A3, B1, B2 and C1 (5); dog in A2 and D1 (2); the
    // schema 1 fish is left out.
    expect(rowIn(report, 'Animals picked', 'cat'), ['cat', '5']);
    expect(rowIn(report, 'Animals picked', 'dog'), ['dog', '2', 'few']);
    expect(rowIn(report, 'Animals picked', 'fish'), isNull);
    // Faces: happy in A1, A2 and B2 (3); sleepy in A3 and B1 (2).
    expect(rowIn(report, 'Faces picked', 'happy'), ['happy', '3', 'few']);
    expect(rowIn(report, 'Faces picked', 'sleepy'), ['sleepy', '2', 'few']);
    // Hats: cap in A1, A3 and B1 (3).
    expect(rowIn(report, 'Hats picked', 'cap'), ['cap', '3', 'few']);

    // Controls: phone = A2 (own device), B1 (own device), B2 (local, host
    // phone) = 3; tv = A1 (local, host tv) = 1; tablet = C1 = 1. A3 has no
    // device and is remote; C2's device is damaged; D1 has no host device.
    expect(rowIn(report, 'Controls by device kind', 'phone'), ['phone', '3', 'few', 'few', 'few', 'few', 'few']);
    expect(rowIn(report, 'Controls by device kind', 'tv'), ['tv', '1', 'few', 'few', 'few', 'few', 'few']);
    expect(rowIn(report, 'Controls by device kind', 'tablet'), ['tablet', '1', 'few', 'few', 'few', 'few', 'few']);

    // Pictures by host model: TV One has two rounds with frames; Phone X one;
    // Tab Y's round has a damaged drawn count, so it is left out.
    expect(rowIn(report, 'Late pictures by device model', 'TV One'), ['TV One', '2', 'few', 'few', 'few', 'few']);
    expect(rowIn(report, 'Late pictures by device model', 'Phone X'), ['Phone X', '1', 'few', 'few', 'few', 'few']);
    expect(rowIn(report, 'Late pictures by device model', 'Tab Y'), isNull);

    // Fun: 1 in B1; 2 in A2 and D1; 3 in A1, B2 and C1. A3 and C2 gave none.
    expect(rowIn(report, 'Fun answers', '1'), ['1', '1', 'few']);
    expect(rowIn(report, 'Fun answers', '2'), ['2', '2', 'few']);
    expect(rowIn(report, 'Fun answers', '3'), ['3', '3', 'few']);

    // Pages: title in A (10) and B (4); C's title is damaged. Lobby in A (20);
    // setup in B (8). Title's mean is 7.
    expect(rowIn(report, 'Seconds on each page', 'title'), ['title', '2', 'few', 'few']);
    expect(rowIn(report, 'Seconds on each page', 'lobby'), ['lobby', '1', 'few', 'few']);
    expect(rowIn(report, 'Seconds on each page', 'setup'), ['setup', '1', 'few', 'few']);

    // Scenes: podium shown in A (1, skipped 0) and B (1, skipped 1): 2 parties.
    // Trophy in A (shown 0, skipped 1): 1 party.
    expect(rowIn(report, 'Scenes shown and skipped', 'podium'), ['podium', '2', 'few', 'few', 'few']);
    expect(rowIn(report, 'Scenes shown and skipped', 'trophy'), ['trophy', '1', 'few', 'few', 'few']);

    // Start by host model: TV One (A), Phone X (B), Tab Y (C); D's host has no
    // device, so it is left out. B has no first-game time.
    expect(rowIn(report, 'Start by host device model', 'TV One'), ['TV One', '1', 'few', 'few']);
    expect(rowIn(report, 'Start by host device model', 'Phone X'), ['Phone X', '1', 'few', 'few']);
    expect(rowIn(report, 'Start by host device model', 'Tab Y'), ['Tab Y', '1', 'few', 'few']);

    // Joining: A2 (tries 2, took 4), B2 (tries 1, took 2), C2 (tries 3, took
    // damaged) = 3 players. Failures: timeout by A2 (1); full by C2 (2).
    expect(rowIn(report, 'Joining', 'all'), ['all', '3', 'few', 'few']);
    expect(rowIn(report, 'Join failures by reason', 'timeout'), ['timeout', '1', 'few']);
    expect(rowIn(report, 'Join failures by reason', 'full'), ['full', '1', 'few']);

    // Errors by app: new 1.0 = A and C (2 parties); new 1.1 = B (1 party).
    // D has no app, so it is left out.
    expect(rowIn(report, 'Errors by app version', 'new 1.0'), ['new 1.0', '2', 'few', 'few']);
    expect(rowIn(report, 'Errors by app version', 'new 1.1'), ['new 1.1', '1', 'few', 'few']);
  });

  test('controls, pictures, fun, pages, scenes, start, joining and errors on five made-up parties', () {
    final report = newGameReport(fivePlayers());

    expect(rowIn(report, 'Animals picked', 'fox'), ['fox', '5']);

    // Touches over p1 to p4 (p5's touches are damaged): 4 x 50 = 200.
    // Empty per 100: (4 + 8 + 0) x 100 / (50 x 3) = 8 (p4 has no empty map).
    // Near per 100: (2 + 5 + 0) x 100 / 150 = 4.67, shown 4.7.
    // Slide per 100: (1 + 0 + 2) x 100 / 150 = 2.
    // Rapid per 100: (3 + 4 + 0) x 100 / 150 = 4.67, shown 4.7.
    expect(rowIn(report, 'Controls by device kind', 'phone'), ['phone', '5', '200', '8', '4.7', '2', '4.7']);

    // Rounds by model: five with frames (the sixth has none). Drawn 400,
    // late 20, late 20 x 100 / 400 = 5, worst 70.
    expect(rowIn(report, 'Late pictures by device model', 'Phone Z'), ['Phone Z', '5', '400', '20', '5', '70']);

    expect(rowIn(report, 'Fun answers', '3'), ['3', '5']);

    // End page: 10, 20, 30, 40, 50 = mean 30, longest 50.
    expect(rowIn(report, 'Seconds on each page', 'end'), ['end', '5', '30', '50']);

    // Podium: shown 1 + 1 + 0 + 1 + 1 = 4; skipped 0 + 1 + 1 + 0 + 0 = 2;
    // skipped 2 x 100 / 6 = 33.3.
    expect(rowIn(report, 'Scenes shown and skipped', 'podium'), ['podium', '5', '4', '2', '33.3']);

    // Start by host model: load 2, 4, 4, 6, 6 = mean 4.4. First game 5, 10,
    // 20, 25 (F2 has none) = mean 15.
    expect(rowIn(report, 'Start by host device model', 'Phone Z'), ['Phone Z', '5', '4.4', '15']);

    // Joining: five players, tries 2 and took 3 each.
    expect(rowIn(report, 'Joining', 'all'), ['all', '5', '2', '3']);

    // new 1.1: five parties. Party errors 1 + 0 + 2 + 0 + 1 = 4. Player errors
    // 1 (E, p1) + 3 (F2, p1) = 4.
    expect(rowIn(report, 'Errors by app version', 'new 1.1'), ['new 1.1', '5', '4', '4']);
  });

  test('damaged records do not throw, and no records give the headings', () {
    final damaged = [
      {
        'schema': 2,
        'id': 'x',
        'host': {'device': 'x', 'app': 3},
        'players': 'x',
        'pages': ['x'],
        'scenes': {'podium': 'x'},
        'start': 'x',
        'errors': 'x',
        'rounds': [
          {'game': 'rally', 'frames': 'x'},
        ],
      },
      {
        'schema': 2,
        'id': 'y',
        'players': [
          {
            'look': 'x',
            'touch': 'x',
            'device': 7,
            'join': {'tries': 'x', 'failed': 'x'},
          },
        ],
      },
    ];
    late String report;
    expect(() => report = newGameReport(damaged), returnsNormally);
    expect(report, contains('Controls by device kind'));
    expect(report, contains('(no data)'));
    expect(newGameReport([]), contains('Errors by app version'));
  });
}
