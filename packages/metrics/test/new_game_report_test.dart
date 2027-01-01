import 'package:metrics/metrics.dart';
import 'package:test/test.dart';

// Made-up schema 2 records. Every expected value is counted by hand below
// each table. A group under 5 shows "few" in its stat cells.

Map<String, Object?> record(String id, Object? party, {Object? durationS = 0, List<Object?> rounds = const []}) => {
  'schema': 2,
  'id': id,
  'date': '2027-01-01',
  'durationS': durationS,
  'host': {'type': 'tv', 'app': 'new 1.0'},
  'party': party,
  'rounds': rounds,
};

/// The cells of the row [label] in the table under [title] (the line after
/// the title is the header; the table ends at the first blank line).
List<String>? rowIn(String report, String title, String label) {
  final lines = report.split('\n');
  final start = lines.indexWhere((l) => l.trim() == title);
  if (start < 0) return null;
  for (var i = start + 1; i < lines.length && lines[i].trim().isNotEmpty; i++) {
    final cells = lines[i].trim().split(RegExp(r'\s+'));
    if (cells.first == label) return cells;
  }
  return null;
}

/// Seven parties (P1 to P7), one damaged record (P5) and one schema 1 record.
List<Map<String, Object?>> sevenParties() => [
  record(
    'p1',
    {
      'length': 'short',
      'ended': 'end',
      'endedIn': 'podium',
      'way': 'alone',
      'players': 2,
      'afterS': 120,
      'settings': {'bump': 'soft'},
    },
    durationS: 300,
    rounds: [
      {
        'game': 'rally',
        'timeS': 90,
        'players': 2,
        'leads': 2,
        'gapS': 1.5,
        'each': [
          {
            'player': 1,
            'place': 1,
            'gravelTrips': 2,
            'gravelS': 3,
            'drift1': 4,
            'drift2': 1,
            'jumps': 2,
            'puddles': 1,
            'cones': 1,
          },
          {
            'player': 2,
            'place': 2,
            'gravelTrips': 0,
            'gravelS': 0,
            'drift1': 1,
            'drift2': 0,
            'jumps': 0,
            'puddles': 0,
            'cones': 2,
          },
        ],
      },
      {
        'game': 'shape',
        'timeS': 60,
        'players': 2,
        'puzzle': 'star',
        'done': true,
        'leftS': 40,
        'each': [
          {'player': 1, 'wrong': 3, 'emptyGrabs': 1, 'idleMaxS': 12, 'hints': 0},
          {'player': 2, 'wrong': 1, 'emptyGrabs': 0, 'idleMaxS': 20, 'hints': 1},
        ],
      },
    ],
  ),
  record(
    'p2',
    {
      'length': 'short',
      'ended': 'left',
      'endedIn': 'rally',
      'way': 'screen',
      'players': 3,
      'afterS': 900,
      'settings': {'bump': 'hard'},
    },
    durationS: 600,
    rounds: [
      {
        'game': 'rally',
        'timeS': 80,
        'players': 1,
        'each': [
          {'player': 1, 'place': 3, 'gravelTrips': 1, 'gravelS': 2, 'drift1': 0, 'jumps': 1, 'puddles': 2, 'cones': 0},
        ],
      },
    ],
  ),
  record(
    'p3',
    {
      'length': 'long',
      'ended': 'closed',
      'way': 'phone',
      'players': 2,
      'settings': {'bump': 'soft'},
    },
    durationS: 1200,
    rounds: [
      {
        'game': 'shape',
        'timeS': 100,
        'players': 2,
        'puzzle': 'star',
        'done': false,
        'leftS': 0,
        'each': [
          {'player': 1, 'wrong': 2, 'emptyGrabs': 3, 'idleMaxS': 30, 'hints': 2},
        ],
      },
      {
        'game': 'rally',
        'timeS': 70,
        'players': 2,
        'leads': 1,
        'gapS': 0.5,
        'each': [
          {
            'player': 1,
            'place': 1,
            'gravelTrips': 1,
            'gravelS': 1,
            'drift1': 2,
            'drift2': 2,
            'jumps': 0,
            'puddles': 0,
            'cones': 1,
          },
          {'player': 2, 'place': 2},
        ],
      },
    ],
  ),
  // Damaged: the party is not a map, the duration is text, a round is junk.
  {
    'schema': 2,
    'id': 'p5',
    'date': '2027-01-01',
    'durationS': 'x',
    'host': 'tv',
    'party': 'oops',
    'rounds': [
      'junk',
      {'game': 'rally', 'each': 'no'},
    ],
  },
  record('p4', {
    'length': 'short',
    'ended': 'end',
    'endedIn': 'podium',
    'way': 'alone',
    'players': 2,
    'afterS': 600,
    'settings': {'bump': 'soft'},
  }, durationS: 180),
  record('p6', {
    'length': 'short',
    'ended': 'end',
    'endedIn': 'podium',
    'way': 'screen',
    'players': 4,
    'afterS': 30,
    'settings': {'bump': 'soft'},
  }, durationS: 240),
  record('p7', {
    'length': 'short',
    'ended': 'end',
    'endedIn': 'rally',
    'way': 'alone',
    'players': 2,
    'afterS': 599,
    'settings': {'bump': 'soft'},
  }, durationS: 600),
  // Schema 1: never counted in the new tables.
  {
    'schema': 1,
    'id': 'old',
    'party': {'length': 'short', 'ended': 'end', 'way': 'alone', 'players': 2},
  },
];

void main() {
  test('parties, rally and shape groups on seven made-up parties', () {
    final report = newGameReport(sevenParties());

    // Short: P1, P2, P4, P6, P7 = 5 parties; finished 4 (P2 left); P1 and
    // P6 and P7 came within 10 minutes (afterS 120, 30, 599) of 5 known
    // (P2 900, P4 600 are not under 600); mean minutes (300+600+180+240+600)/5/60.
    expect(rowIn(report, 'Parties by length', 'short'), ['short', '5', '4', '1', '0', '3/5', '6.4']);
    // Long and unknown have one party each: the stat cells read "few".
    expect(rowIn(report, 'Parties by length', 'long'), ['long', '1', 'few', 'few', 'few', 'few', 'few']);
    expect(rowIn(report, 'Parties by length', 'unknown'), ['unknown', '1', 'few', 'few', 'few', 'few', 'few']);

    expect(rowIn(report, 'Where parties ended', 'podium'), ['podium', '3', 'few']);
    expect(rowIn(report, 'Where parties ended', 'rally'), ['rally', '2', 'few']);
    expect(rowIn(report, 'Where parties ended', 'unknown'), ['unknown', '2', 'few']);

    expect(rowIn(report, 'Ways of playing', 'alone'), ['alone', '3', 'few']);
    expect(rowIn(report, 'Ways of playing', 'screen'), ['screen', '2', 'few']);
    expect(rowIn(report, 'Ways of playing', 'phone'), ['phone', '1', 'few']);

    expect(rowIn(report, 'Number of players', '2'), ['2', '4', 'few']);
    expect(rowIn(report, 'Number of players', '3'), ['3', '1', 'few']);
    expect(rowIn(report, 'Number of players', '4'), ['4', '1', 'few']);

    // Rally rounds: R1 (P1, soft), R3 (P2, hard), R5 (P3, soft), and the
    // damaged round (unknown bump).
    expect(rowIn(report, 'Rally by bump strength', 'soft'), [
      'soft',
      '2',
      'few',
      'few',
      'few',
      'few',
      'few',
      'few',
      'few',
      'few',
    ]);
    expect(rowIn(report, 'Rally by bump strength', 'hard'), [
      'hard',
      '1',
      'few',
      'few',
      'few',
      'few',
      'few',
      'few',
      'few',
      'few',
    ]);
    // Places: place 1 in R1 and R5, place 2 in R1 and R5, place 3 in R3.
    expect(rowIn(report, 'Rally places', '1'), ['1', '2', 'few']);
    expect(rowIn(report, 'Rally places', '2'), ['2', '2', 'few']);
    expect(rowIn(report, 'Rally places', '3'), ['3', '1', 'few']);

    // Shape rounds: S1 (P1) and S2 (P3), both puzzle "star".
    expect(rowIn(report, 'Shape Race by puzzle', 'star'), ['star', '2', 'few', 'few', 'few', 'few', 'few', 'few']);
  });

  test('rally and shape numbers on five made-up rally and five shape rounds', () {
    final rally = [
      {
        'game': 'rally',
        'leads': 2,
        'gapS': 1.0,
        'each': [
          {
            'player': 1,
            'place': 1,
            'gravelTrips': 2,
            'gravelS': 3,
            'drift1': 4,
            'drift2': 1,
            'jumps': 2,
            'puddles': 1,
            'cones': 1,
          },
          {
            'player': 2,
            'place': 2,
            'gravelTrips': 0,
            'gravelS': 0,
            'drift1': 1,
            'drift2': 0,
            'jumps': 0,
            'puddles': 0,
            'cones': 2,
          },
        ],
      },
      {
        'game': 'rally',
        'leads': 0,
        'gapS': 2.0,
        'each': [
          {
            'player': 1,
            'place': 1,
            'gravelTrips': 1,
            'gravelS': 1,
            'drift1': 0,
            'drift2': 0,
            'jumps': 1,
            'puddles': 0,
            'cones': 0,
          },
          {
            'player': 2,
            'place': 2,
            'gravelTrips': 3,
            'gravelS': 4,
            'drift1': 2,
            'drift2': 2,
            'jumps': 0,
            'puddles': 1,
            'cones': 1,
          },
        ],
      },
      {
        'game': 'rally',
        'leads': 1,
        'each': [
          {
            'player': 1,
            'place': 1,
            'gravelTrips': 0,
            'gravelS': 0,
            'drift1': 3,
            'drift2': 0,
            'jumps': 1,
            'puddles': 0,
            'cones': 0,
          },
          {'player': 2, 'place': 2, 'jumps': 2},
        ],
      },
      {
        'game': 'rally',
        'leads': 3,
        'gapS': 0.5,
        'each': [
          {
            'player': 1,
            'place': 1,
            'gravelTrips': 2,
            'gravelS': 2,
            'drift1': 1,
            'drift2': 1,
            'jumps': 0,
            'puddles': 2,
            'cones': 0,
          },
          {
            'player': 2,
            'place': 2,
            'gravelTrips': 1,
            'gravelS': 1,
            'drift1': 0,
            'drift2': 0,
            'jumps': 3,
            'puddles': 0,
            'cones': 0,
          },
        ],
      },
      {
        'game': 'rally',
        'gapS': 3.0,
        'each': [
          {
            'player': 1,
            'place': 1,
            'gravelTrips': 1,
            'gravelS': 0.5,
            'drift1': 2,
            'drift2': 0,
            'jumps': 0,
            'puddles': 0,
            'cones': 2,
          },
          {
            'player': 2,
            'place': 2,
            'gravelTrips': 0,
            'gravelS': 0,
            'drift1': 0,
            'drift2': 0,
            'jumps': 1,
            'puddles': 1,
            'cones': 0,
          },
        ],
      },
    ];
    final shape = [
      {
        'game': 'shape',
        'puzzle': 'star',
        'done': true,
        'leftS': 40,
        'each': [
          {'player': 1, 'wrong': 3, 'emptyGrabs': 1, 'idleMaxS': 12, 'hints': 0},
          {'player': 2, 'wrong': 1, 'emptyGrabs': 0, 'idleMaxS': 20, 'hints': 1},
        ],
      },
      {
        'game': 'shape',
        'puzzle': 'star',
        'done': false,
        'leftS': 0,
        'each': [
          {'player': 1, 'wrong': 2, 'emptyGrabs': 3, 'idleMaxS': 30, 'hints': 2},
        ],
      },
      {
        'game': 'shape',
        'puzzle': 'star',
        'done': true,
        'leftS': 26,
        'each': [
          {'player': 1, 'wrong': 0, 'emptyGrabs': 0, 'idleMaxS': 5, 'hints': 0},
          {'player': 2, 'wrong': 4, 'idleMaxS': 8},
        ],
      },
      {
        'game': 'shape',
        'puzzle': 'star',
        'each': [
          {'player': 1, 'wrong': 1, 'emptyGrabs': 2, 'idleMaxS': 15, 'hints': 1},
        ],
      },
      {
        'game': 'shape',
        'puzzle': 'star',
        'done': true,
        'leftS': 10,
        'each': [
          {'player': 1, 'wrong': 2, 'emptyGrabs': 0, 'idleMaxS': 9, 'hints': 0},
          {'player': 2, 'wrong': 0, 'emptyGrabs': 1, 'idleMaxS': 3, 'hints': 3},
        ],
      },
    ];
    final report = newGameReport([
      record(
        'p8',
        {
          'length': 'short',
          'ended': 'end',
          'way': 'alone',
          'players': 2,
          'settings': {'bump': 'soft'},
        },
        durationS: 100,
        rounds: [...rally, ...shape],
      ),
    ]);

    // Soft: 5 rounds. Leads present in 4 rounds: (2+0+1+3)/4 = 1.5.
    // Gap in 4 rounds: (1.0+2.0+0.5+3.0)/4 = 1.625, shown 1.6.
    // Gravel trips over 9 entries: 10/9 = 1.1. Gravel s: 11.5/9 = 1.3.
    // Drift 1: 13/9 = 1.4. Drift 2: 4/9 = 0.4. Jumps over 10 entries: 10/10 = 1.
    // Obstacles (puddles+cones, entries with both keys): 11/9 = 1.2.
    expect(rowIn(report, 'Rally by bump strength', 'soft'), [
      'soft',
      '5',
      '1.5',
      '1.6',
      '1.1',
      '1.3',
      '1.4',
      '0.4',
      '1',
      '1.2',
    ]);
    // Place 1 and place 2 in all five rounds.
    expect(rowIn(report, 'Rally places', '1'), ['1', '5']);
    expect(rowIn(report, 'Rally places', '2'), ['2', '5']);

    // Star: 5 rounds. Done in 3 of the 4 rounds that say (S1, S3, S5).
    // Time left: (40+0+26+10)/4 = 19. Wrong drops: 13/8 = 1.6.
    // Empty grabs: 7/7 = 1. Longest wait: max 30. Hints: 7/7 = 1.
    expect(rowIn(report, 'Shape Race by puzzle', 'star'), ['star', '5', '3/4', '19', '1.6', '1', '30', '1']);
  });

  test('no records gives the headings with no data', () {
    final report = newGameReport([]);
    expect(report, contains('Parties by length'));
    expect(report, contains('(no data)'));
  });
}
