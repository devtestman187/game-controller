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
