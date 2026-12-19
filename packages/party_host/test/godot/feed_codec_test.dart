import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/godot/feed_codec.dart';
import 'package:party_host/src/night/city_broadcaster.dart';

const _players = [
  FeedPlayer(id: 'p0', name: 'Ada', color: 0xFFE53935, seat: 0),
  FeedPlayer(id: 'p1', name: 'Ben', color: 0xFF1E88E5, seat: 1),
];

List<FeedMessage> _feedMessages() => [
  const FeedInit(look: 'night', lightsPer: 3, headlights: true, players: _players),
  const FeedHome(
    seq: 4,
    city: {'roadLength': 12, 'tokens': <Object?>[]},
    vote: FeedVote(options: ['Riverside', 'Hill'], counts: [2, 1], leftMs: 9000),
    wait: FeedWait(totalMs: 30000, leftMs: 12000),
    title: 'Pick a road',
    line: 'Two players want the ferry.',
  ),
  const FeedHome(seq: 5, city: {}, title: 'Waiting'),
  const FeedShow(seq: 6),
  const FeedHide(seq: 7),
  const FeedBye(),
];

List<GodotMessage> _godotMessages() => [
  const GodotHello(token: '0123456789abcdef0123456789abcdef'),
  const GodotReady(),
  const GodotShown(seq: 4, ms: 120),
  const GodotStats(fps: 60, p95Ms: 16.5, draws: 412),
];

void main() {
  group('the envelope', () {
    test('Dart messages have the literal wire shape', () {
      expect(const FeedShow(seq: 3).toJson(), {'v': 1, 't': 'show', 'seq': 3});
      expect(const FeedBye().toJson(), {'v': 1, 't': 'bye'});
    });

    test('Godot messages have the literal wire shape', () {
      expect(const GodotShown(seq: 3, ms: 120).toJson(), {'v': 1, 't': 'shown', 'seq': 3, 'ms': 120});
      expect(const GodotReady().toJson(), {'v': 1, 't': 'ready'});
    });

    test('every Dart message round-trips through toJson and decodeFeed', () {
      for (final message in _feedMessages()) {
        final decoded = decodeFeed(jsonEncode(message.toJson()));
        expect(decoded, isNotNull, reason: '${message.toJson()['t']} decodes');
        expect(decoded!.toJson(), message.toJson());
      }
    });

    test('every Godot message round-trips through toJson and decodeGodot', () {
      for (final message in _godotMessages()) {
        final decoded = decodeGodot(jsonEncode(message.toJson()));
        expect(decoded, isNotNull, reason: '${message.toJson()['t']} decodes');
        expect(decoded!.toJson(), message.toJson());
      }
    });

    test('a wrong v decodes to null in both directions', () {
      expect(decodeFeed('{"v":2,"t":"show","seq":1}'), isNull);
      expect(decodeFeed('{"v":1.0,"t":"show","seq":1}'), isNull);
      expect(decodeGodot('{"v":2,"t":"ready"}'), isNull);
      expect(decodeGodot('{"t":"ready"}'), isNull);
    });

    test('an unknown t decodes to null', () {
      expect(decodeFeed('{"v":1,"t":"dragon"}'), isNull);
      expect(decodeGodot('{"v":1,"t":"dragon"}'), isNull);
    });

    test('a message of the other direction decodes to null', () {
      expect(decodeGodot('{"v":1,"t":"show","seq":1}'), isNull);
      expect(decodeFeed('{"v":1,"t":"ready"}'), isNull);
    });

    test('a missing or wrong-typed field decodes to null', () {
      expect(decodeFeed('{"v":1,"t":"show"}'), isNull);
      expect(decodeFeed('{"v":1,"t":"show","seq":"1"}'), isNull);
      expect(decodeFeed('{"v":1,"t":"init","look":"night","lightsPer":3,"headlights":true}'), isNull);
      expect(decodeFeed('{"v":1,"t":"init","look":"dusk","lightsPer":3,"headlights":true,"players":[]}'), isNull);
      expect(decodeFeed('{"v":1,"t":"home","seq":1,"city":{},"title":"x","vote":{"options":["a"]}}'), isNull);
      expect(decodeGodot('{"v":1,"t":"shown","seq":1}'), isNull);
      expect(decodeGodot('{"v":1,"t":"stats","fps":60,"p95Ms":"slow","draws":1}'), isNull);
      expect(decodeGodot('{"v":1,"t":"hello","token":7}'), isNull);
    });

    test('garbage decodes to null and never throws', () {
      for (final frame in ['', 'not json', '[1,2]', '"x"', '{', 'null']) {
        expect(decodeFeed(frame), isNull, reason: 'feed: $frame');
        expect(decodeGodot(frame), isNull, reason: 'godot: $frame');
      }
    });
  });

  group('the phone fields of home and leave', () {
    test('home carries startWords, voteHere and myPick exactly when set', () {
      const plain = FeedHome(seq: 1, city: {}, title: 'x');
      expect(plain.toJson(), {'v': 1, 't': 'home', 'seq': 1, 'city': <String, Object?>{}, 'title': 'x'});
      const full = FeedHome(seq: 2, city: {}, title: 'x', startWords: 'Start game 3', voteHere: true, myPick: 2);
      expect(full.toJson(), {
        'v': 1,
        't': 'home',
        'seq': 2,
        'city': <String, Object?>{},
        'title': 'x',
        'startWords': 'Start game 3',
        'voteHere': true,
        'myPick': 2,
      });
      const no = FeedHome(seq: 3, city: {}, title: 'x', voteHere: false);
      expect(no.toJson()['voteHere'], false);
    });

    test('home with the phone fields decodes from a literal frame, a wrong type decodes to null', () {
      final home =
          decodeFeed(
                '{"v":1,"t":"home","seq":2,"city":{},"title":"x","startWords":"Start game 3","voteHere":true,"myPick":2}',
              )!
              as FeedHome;
      expect(home.startWords, 'Start game 3');
      expect(home.voteHere, isTrue);
      expect(home.myPick, 2);
      final bare = decodeFeed('{"v":1,"t":"home","seq":2,"city":{},"title":"x"}')! as FeedHome;
      expect(bare.startWords, isNull);
      expect(bare.voteHere, isNull);
      expect(bare.myPick, isNull);
      expect(decodeFeed('{"v":1,"t":"home","seq":2,"city":{},"title":"x","startWords":5}'), isNull);
      expect(decodeFeed('{"v":1,"t":"home","seq":2,"city":{},"title":"x","voteHere":"yes"}'), isNull);
      expect(decodeFeed('{"v":1,"t":"home","seq":2,"city":{},"title":"x","myPick":"card-a"}'), isNull);
      expect(decodeFeed('{"v":1,"t":"home","seq":2,"city":{},"title":"x","myPick":1.5}'), isNull);
    });

    test('input leave has the literal wire shape and decodes', () {
      expect(const GodotInput(what: 'leave').toJson(), {'v': 1, 't': 'input', 'what': 'leave'});
      final leave = decodeGodot('{"v":1,"t":"input","what":"leave"}');
      expect((leave! as GodotInput).what, 'leave');
      expect(godotInputKinds, ['start', 'next', 'vote', 'leave']);
    });
  });

  group('the input message', () {
    test('has the literal wire shape', () {
      expect(const GodotInput(what: 'start').toJson(), {'v': 1, 't': 'input', 'what': 'start'});
      expect(const GodotInput(what: 'next').toJson(), {'v': 1, 't': 'input', 'what': 'next'});
      expect(const GodotInput(what: 'vote', index: 2).toJson(), {'v': 1, 't': 'input', 'what': 'vote', 'i': 2});
    });

    test('decodes start, next and vote from literal frames', () {
      final start = decodeGodot('{"v":1,"t":"input","what":"start"}');
      expect(start, isA<GodotInput>());
      expect((start! as GodotInput).what, 'start');
      expect((decodeGodot('{"v":1,"t":"input","what":"next"}')! as GodotInput).what, 'next');
      final vote = decodeGodot('{"v":1,"t":"input","what":"vote","i":3}')! as GodotInput;
      expect(vote.what, 'vote');
      expect(vote.index, 3);
    });

    test('a malformed input decodes to null and never throws', () {
      for (final frame in [
        '{"v":1,"t":"input"}',
        '{"v":1,"t":"input","what":"dance"}',
        '{"v":1,"t":"input","what":7}',
        '{"v":1,"t":"input","what":"vote"}',
        '{"v":1,"t":"input","what":"vote","i":"1"}',
        '{"v":1,"t":"input","what":"vote","i":1.5}',
        '{"v":1,"t":"input","what":"vote","i":-1}',
        '{"v":2,"t":"input","what":"start"}',
      ]) {
        expect(decodeGodot(frame), isNull, reason: frame);
      }
    });

    test('an input is not a Dart-to-Godot message', () {
      expect(decodeFeed('{"v":1,"t":"input","what":"start"}'), isNull);
    });
  });

  group('the home fields of the 2D map home', () {
    const full = FeedHome(
      seq: 9,
      city: {},
      title: 'After game 3 of 5',
      line: 'Last game!',
      fields: FeedHomeFields(
        lastGame: true,
        lastRound: 'Last game!',
        standings: [
          FeedStanding(id: 'p0', rank: 1, toGo: 2, bolts: 7),
          FeedStanding(id: 'p1', rank: 1, toGo: 2, bolts: 7),
        ],
        me: FeedMe(id: 'p0', words: '7 Bolts'),
        next: FeedNext(round: 'Game 4', text: 'Next: Bumper Round', startsIn: 'Starts in 6 s'),
        structures: [FeedStructure(id: 'p0', kind: 'trophyKiosk', gx: 3, gy: 4)],
        bridge: FeedBridge(open: true, words: 'Bridge open'),
      ),
    );

    test('have the literal wire shape, and a plain home carries none', () {
      expect(full.toJson(), {
        'v': 1,
        't': 'home',
        'seq': 9,
        'city': <String, Object?>{},
        'title': 'After game 3 of 5',
        'line': 'Last game!',
        'lastGame': true,
        'lastRound': 'Last game!',
        'standings': [
          {'id': 'p0', 'rank': 1, 'toGo': 2, 'bolts': 7},
          {'id': 'p1', 'rank': 1, 'toGo': 2, 'bolts': 7},
        ],
        'me': {'id': 'p0', 'words': '7 Bolts'},
        'next': {'round': 'Game 4', 'text': 'Next: Bumper Round', 'startsIn': 'Starts in 6 s'},
        'structures': [
          {'id': 'p0', 'kind': 'trophyKiosk', 'gx': 3, 'gy': 4},
        ],
        'bridge': {'open': true, 'words': 'Bridge open'},
      });
      expect(const FeedHome(seq: 1, city: {}, title: 'x').toJson(), {
        'v': 1,
        't': 'home',
        'seq': 1,
        'city': <String, Object?>{},
        'title': 'x',
      });
      const noStart = FeedHome(
        seq: 2,
        city: {},
        title: 'x',
        fields: FeedHomeFields(
          next: FeedNext(round: 'Game 2', text: 'Next: the vote winner'),
        ),
      );
      expect((noStart.toJson()['next']! as Map).containsKey('startsIn'), isFalse);
    });

    test('decode from a literal frame, and every wrong type drops the frame', () {
      final home = decodeFeed(jsonEncode(full.toJson()))! as FeedHome;
      expect(home.fields.lastGame, isTrue);
      expect(home.fields.lastRound, 'Last game!');
      expect(home.fields.standings!.last.bolts, 7);
      expect(home.fields.me!.words, '7 Bolts');
      expect(home.fields.next!.startsIn, 'Starts in 6 s');
      expect(home.fields.structures!.single.gy, 4);
      expect(home.fields.bridge!.open, isTrue);
      final bare = decodeFeed('{"v":1,"t":"home","seq":2,"city":{},"title":"x"}')! as FeedHome;
      expect(bare.fields.lastGame, isFalse);
      expect(bare.fields.lastRound, isNull);
      expect(bare.fields.standings, isNull);
      const head = '{"v":1,"t":"home","seq":2,"city":{},"title":"x",';
      for (final bad in [
        '"lastGame":"yes"',
        '"lastRound":1',
        '"lastRound":true',
        '"standings":{}',
        '"standings":[{"id":"p0","rank":"1","toGo":2,"bolts":7}]',
        '"standings":[{"id":"p0","rank":1,"toGo":2}]',
        '"me":{"id":"p0"}',
        '"me":{"id":1,"words":"x"}',
        '"next":{"round":"Game 4"}',
        '"next":{"round":"Game 4","text":"x","startsIn":6}',
        '"structures":[{"id":"p0","kind":"trophyKiosk","gx":3}]',
        '"structures":[{"id":"p0","kind":2,"gx":3,"gy":4}]',
        '"bridge":{"open":"yes","words":"x"}',
        '"bridge":{"open":true}',
      ]) {
        expect(decodeFeed('$head$bad}'), isNull, reason: bad);
      }
    });

    test('init carries the district names, and wrong types drop the frame', () {
      const init = FeedInit(
        look: 'night',
        lightsPer: 2,
        headlights: false,
        players: _players,
        districts: {'cog-hill': 'Cog Hill', 'pepper-park': 'Pepper Park'},
      );
      expect(init.toJson()['districts'], {'cog-hill': 'Cog Hill', 'pepper-park': 'Pepper Park'});
      expect(
        const FeedInit(
          look: 'day',
          lightsPer: 2,
          headlights: false,
          players: _players,
        ).toJson().containsKey('districts'),
        isFalse,
      );
      final back = decodeFeed(jsonEncode(init.toJson()))! as FeedInit;
      expect(back.districts, {'cog-hill': 'Cog Hill', 'pepper-park': 'Pepper Park'});
      const head = '{"v":1,"t":"init","look":"day","lightsPer":2,"headlights":false,"players":[],';
      expect(decodeFeed('$head"districts":["Cog Hill"]}'), isNull);
      expect(decodeFeed('$head"districts":{"cog-hill":3}}'), isNull);
    });

    test('init carries still only when it is true; absent is still off, any other value drops the frame', () {
      const still = FeedInit(look: 'day', lightsPer: 2, headlights: false, players: _players, still: true);
      expect(still.toJson()['still'], isTrue);
      expect(
        const FeedInit(look: 'day', lightsPer: 2, headlights: false, players: _players).toJson().containsKey('still'),
        isFalse,
      );
      expect((decodeFeed(jsonEncode(still.toJson())) as FeedInit).still, isTrue);
      const whole = '{"v":1,"t":"init","look":"day","lightsPer":2,"headlights":false,"players":[]';
      expect((decodeFeed('$whole}') as FeedInit).still, isFalse);
      expect((decodeFeed('$whole,"still":true}') as FeedInit).still, isTrue);
      expect(decodeFeed('$whole,"still":false}'), isNull);
      expect(decodeFeed('$whole,"still":1}'), isNull);
      expect(decodeFeed('$whole,"still":"yes"}'), isNull);
    });
  });

  /// A home with every field filled, for [players] players, as the busiest night sends it.
  FeedHome busiest(int players, {FeedVoteStrip? strip}) {
    final ids = [for (var i = 0; i < players; i++) 'p$i'];
    final night = CityNight.start(playerIds: ids);
    for (var i = 0; i < players; i++) {
      for (var save = 0; save <= i; save++) {
        night.saveBolts('p$i');
      }
    }
    return FeedHome(
      seq: 12,
      city: cityStateOf(night)!.toPayload(),
      vote: const FeedVote(
        options: ['Shapes Easy', 'Shapes Med', 'Pinball', 'Block Castle', 'Wind-Up', 'Toy Factory'],
        counts: [2, 1, 0, 3, 0, 1],
        leftMs: 9000,
      ),
      wait: const FeedWait(totalMs: 30000, leftMs: 12000),
      title: 'After game 4 of 5',
      line: 'Closest to the Plaza leads',
      fields: FeedHomeFields(
        lastGame: true,
        lastRound: 'Last game!',
        standings: [for (var i = 0; i < players; i++) FeedStanding(id: ids[i], rank: i + 1, toGo: 5, bolts: 100 + i)],
        me: const FeedMe(id: 'p0', words: '100 Bolts'),
        next: const FeedNext(round: 'Game 5', text: 'Next: the vote winner', startsIn: 'Starts in 6 s'),
        structures: [
          for (var i = 0; i < 12; i++) FeedStructure(id: ids[i % players], kind: 'shapeHexagon', gx: 11, gy: 12),
        ],
        bridge: const FeedBridge(open: true, words: 'Bridge open'),
        voteStrip: strip,
      ),
    );
  }

  group('the vote strip of the TV home', () {
    const open = FeedVoteStrip.open(words: 'Vote on your phones!', seconds: '24 s', games: 'Pinball or Shapes Med');
    const settled = FeedVoteStrip.settled(result: 'Pinball wins!');

    test('an open strip has the literal wire shape', () {
      const home = FeedHome(
        seq: 1,
        city: {},
        title: 'x',
        fields: FeedHomeFields(voteStrip: open),
      );
      expect(home.toJson()['voteStrip'], {
        'words': 'Vote on your phones!',
        'seconds': '24 s',
        'games': 'Pinball or Shapes Med',
      });
    });

    test('a settled strip has the literal wire shape', () {
      const home = FeedHome(
        seq: 1,
        city: {},
        title: 'x',
        fields: FeedHomeFields(voteStrip: settled),
      );
      expect(home.toJson()['voteStrip'], {'result': 'Pinball wins!'});
    });

    test('a home without a strip carries no voteStrip key', () {
      expect(const FeedHome(seq: 1, city: {}, title: 'x').toJson().containsKey('voteStrip'), isFalse);
    });

    test('both shapes decode from literal frames, and a bare home has none', () {
      const head = '{"v":1,"t":"home","seq":2,"city":{},"title":"x",';
      final o =
          decodeFeed(
                '$head"voteStrip":{"words":"Vote on your phones!","seconds":"24 s","games":"Pinball or Shapes Med"}}',
              )!
              as FeedHome;
      expect(o.fields.voteStrip!.words, 'Vote on your phones!');
      expect(o.fields.voteStrip!.seconds, '24 s');
      expect(o.fields.voteStrip!.games, 'Pinball or Shapes Med');
      expect(o.fields.voteStrip!.result, isNull);
      final s = decodeFeed('$head"voteStrip":{"result":"Pinball wins!"}}')! as FeedHome;
      expect(s.fields.voteStrip!.result, 'Pinball wins!');
      expect(s.fields.voteStrip!.words, isNull);
      final bare = decodeFeed('{"v":1,"t":"home","seq":2,"city":{},"title":"x"}')! as FeedHome;
      expect(bare.fields.voteStrip, isNull);
    });

    test('a wrong-typed or incomplete strip drops the frame', () {
      const head = '{"v":1,"t":"home","seq":2,"city":{},"title":"x",';
      for (final bad in [
        '"voteStrip":"Pinball wins!"',
        '"voteStrip":{}',
        '"voteStrip":{"words":1,"seconds":"24 s","games":"Pinball or Shapes Med"}',
        '"voteStrip":{"words":"Vote on your phones!","seconds":"24 s"}',
        '"voteStrip":{"result":5}',
      ]) {
        expect(decodeFeed('$head$bad}'), isNull, reason: bad);
      }
    });

    test('the worst strip on a 6-player home stays under 4096 UTF-8 bytes', () {
      // The two longest vote titles (12 characters each) in the widest shape, open and settled.
      const worstOpen = FeedVoteStrip.open(
        words: 'Vote on your phones!',
        seconds: '30 s',
        games: 'Spinning Top or Block Castle',
      );
      const worstSettled = FeedVoteStrip.settled(result: 'Spinning Top wins!');
      for (final strip in [worstOpen, worstSettled]) {
        final home = busiest(6, strip: strip);
        final bytes = utf8.encode(jsonEncode(home.toJson())).length;
        // ignore: avoid_print
        print('six players, vote strip: $bytes bytes');
        expect(bytes, lessThan(4096));
        expect(decodeFeed(jsonEncode(home.toJson()))?.toJson(), home.toJson());
      }
    });
  });

  test('a FeedHome with every field filled for 6 players stays under 4096 UTF-8 bytes', () {
    final home = busiest(6);
    final bytes = utf8.encode(jsonEncode(home.toJson())).length;
    // ignore: avoid_print
    print('six players, everything filled: $bytes bytes');
    expect(bytes, lessThan(4096));
    expect(decodeFeed(jsonEncode(home.toJson()))?.toJson(), home.toJson());
  });

  test('the 8-player size is measured', () {
    final bytes = utf8.encode(jsonEncode(busiest(8).toJson())).length;
    // ignore: avoid_print
    print('eight players, everything filled: $bytes bytes');
    expect(bytes, lessThan(6144));
  });

  test('a FeedHome for a 6-player night stays under 4096 UTF-8 bytes', () {
    final night = CityNight.start(playerIds: [for (var i = 0; i < 6; i++) 'p$i']);
    for (var i = 0; i < 6; i++) {
      for (var save = 0; save <= i; save++) {
        night.saveBolts('p$i');
      }
    }
    final home = FeedHome(
      seq: 12,
      city: cityStateOf(night)!.toPayload(),
      vote: const FeedVote(
        options: ['Riverside Ferry', 'Brokenbridge Lane', 'Hilltop Road', 'Market Street'],
        counts: [2, 1, 0, 3],
        leftMs: 9000,
      ),
      wait: const FeedWait(totalMs: 30000, leftMs: 12000),
      title: 'Choose the next tile',
      line: 'Six players are on the road tonight.',
    );
    final bytes = utf8.encode(jsonEncode(home.toJson())).length;
    expect(bytes, lessThan(4096));
    expect(decodeFeed(jsonEncode(home.toJson()))?.toJson(), home.toJson());
  });
}
