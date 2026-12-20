import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/godot/feed_codec.dart';
import 'package:party_host/src/godot/godot_sample_home.dart';

void main() {
  test('the sample init encodes, decodes back, and seats p1..p8 in order', () {
    final init = godotSampleInit();
    expect(decodeFeed(jsonEncode(init.toJson()))?.toJson(), init.toJson());
    expect(init.look, 'night');
    expect(init.lightsPer, 2);
    expect(init.headlights, false);
    expect(init.players.map((p) => p.id), ['p1', 'p2', 'p3', 'p4', 'p5', 'p6', 'p7', 'p8']);
    expect(init.players.map((p) => p.seat), [0, 1, 2, 3, 4, 5, 6, 7]);
  });

  test('the sample home encodes under 4096 UTF-8 bytes and decodes back', () {
    final home = godotSampleHome();
    final text = jsonEncode(home.toJson());
    expect(utf8.encode(text).length, lessThan(4096));
    expect(decodeFeed(text)?.toJson(), home.toJson());
    expect(home.seq, 1);
  });

  test('the sample home has no vote, wait, line or words', () {
    final json = godotSampleHome().toJson();
    for (final key in ['vote', 'wait', 'line', 'startWords', 'voteHere', 'myPick']) {
      expect(json.containsKey(key), isFalse, reason: key);
    }
  });

  test('the sample city has one gate and eight tokens on eight different roads', () {
    final city = godotSampleHome().city;
    expect(city['gate'], isNotNull);
    final tokens = [for (final t in city['tokens'] as List) t as Map<String, Object?>];
    expect(tokens, hasLength(8));
    expect({for (final t in tokens) t['roadId']}, hasLength(8));
  });
}
