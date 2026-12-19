import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/godot/feed_codec.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/night_vote.dart';

import 'city_rig.dart';
import 'maphome_tv_support.dart';
import 'systest_support.dart';

// S-godot-home-2d (docs/test/system-test-plan.md): one City Rush night with the vote as picker is played with the 2D map
// home on screen and the Godot home driver attached to the same night. At the scoreboard with the vote and at the next
// game's how-to card, what the 2D map home writes (read from its widgets by key) is the same as the last `home` message,
// and a few players' numbers are also compared with literals worked out by hand from the rules.

final class _NoSurface implements GodotSurface {
  @override
  Future<void> launch(int port, String token) async {}
  @override
  Future<void> front() async {}
  @override
  Future<void> back() async {}
  @override
  Future<void> finish() async {}
}

/// A [GodotMapHome] that keeps the last `home` message the driver gave it, as the JSON the feed would carry, and starts
/// no server.
final class _KeepHome extends GodotMapHome {
  _KeepHome() : super(surface: _NoSurface());

  /// The last `home` message's payload, through JSON.
  Map<String, Object?>? last;

  void _keep(FeedHome home) => last = jsonDecode(jsonEncode(home.payload())) as Map<String, Object?>;

  @override
  Future<void> enterHome({
    required FeedInit init,
    required Map<String, Object?> city,
    FeedVote? vote,
    FeedWait? wait,
    required String title,
    String? line,
    String? startWords,
    bool? voteHere,
    int? myPick,
    FeedHomeFields fields = const FeedHomeFields(),
  }) async => _keep(
    FeedHome(
      seq: 0,
      city: city,
      vote: vote,
      wait: wait,
      title: title,
      line: line,
      startWords: startWords,
      voteHere: voteHere,
      myPick: myPick,
      fields: fields,
    ),
  );

  @override
  void update({
    required Map<String, Object?> city,
    FeedVote? vote,
    FeedWait? wait,
    required String title,
    String? line,
    String? startWords,
    bool? voteHere,
    int? myPick,
    FeedHomeFields fields = const FeedHomeFields(),
  }) => _keep(
    FeedHome(
      seq: 0,
      city: city,
      vote: vote,
      wait: wait,
      title: title,
      line: line,
      startWords: startWords,
      voteHere: voteHere,
      myPick: myPick,
      fields: fields,
    ),
  );
}

/// The text of the one widget [finder] finds, or null when it finds none.
String? _text(WidgetTester tester, Finder finder) {
  if (finder.evaluate().isEmpty) return null;
  return tester.widget<Text>(finder).data;
}

/// The first text inside the widget with the key [name], or null when there is none.
String? _firstTextIn(WidgetTester tester, String name) {
  final inside = find.descendant(of: key(name), matching: find.byType(Text));
  if (inside.evaluate().isEmpty) return null;
  return tester.widget<Text>(inside.first).data;
}

/// One standing as the 2D screen writes it, read by the keys of its own layout: the TV's lines (`mapHomeRank-`,
/// `mapHomeToGo-`, `mapHomeBolts-`) or the host phone's chips (`hostHomeChip-` holds the rank's text, then
/// `hostHomeToGo-` and `hostHomeBolts-`).
({String? rank, String? toGo, String? bolts}) _twoDStanding(WidgetTester tester, String id, {required bool tv}) => tv
    ? (
        rank: _text(tester, key('mapHomeRank-$id')),
        toGo: _text(tester, key('mapHomeToGo-$id')),
        bolts: _text(tester, key('mapHomeBolts-$id')),
      )
    : (
        rank: _firstTextIn(tester, 'hostHomeChip-$id'),
        toGo: _text(tester, key('hostHomeToGo-$id')),
        bolts: _text(tester, key('hostHomeBolts-$id')),
      );

/// Compares the 2D map home on screen with the last `home` message, then returns the message for the literals.
Map<String, Object?> _compare(WidgetTester tester, _KeepHome home, {required bool tv, required String where}) {
  final msg = home.last;
  expect(msg, isNotNull, reason: '$where: the driver has sent a home message');
  final standings = (msg!['standings']! as List<Object?>).cast<Map<String, Object?>>();
  for (final s in standings) {
    final id = s['id']! as String;
    final shown = _twoDStanding(tester, id, tv: tv);
    expect(shown.rank, '${s['rank']}', reason: '$where: rank of $id');
    expect(shown.toGo, '${s['toGo']}', reason: '$where: tiles to go of $id');
    expect(shown.bolts, '${s['bolts']}', reason: '$where: Bolts of $id');
  }
  if (tv) {
    expect(_text(tester, key('mapHomeTitle')), msg['title'], reason: '$where: the header title');
    expect(_text(tester, key('mapHomeHeaderLine')), msg['line'], reason: '$where: the header line');
  } else {
    expect(msg.containsKey('line'), isFalse, reason: '$where: a hosting phone sends no header line');
    expect(_firstTextIn(tester, 'railBolts'), (msg['me']! as Map<String, Object?>)['words'], reason: '$where: rail');
  }
  return msg;
}

/// The next-game card: its text, its round line and (host phone only) its seconds, against the message's `next`.
Map<String, Object?> _compareNext(WidgetTester tester, Map<String, Object?> msg, {required bool tv, String? where}) {
  final next = msg['next']! as Map<String, Object?>;
  expect(_text(tester, key('mapHomeNext')), next['text'], reason: '$where: the next-game line');
  if (tv) {
    final round = find.descendant(of: key('howToTitleCard'), matching: find.byType(Text)).first;
    expect(tester.widget<Text>(round).data, next['round'], reason: '$where: the round line');
    expect(key('mapHomeStartsIn'), findsNothing, reason: '$where: the TV card has no seconds');
    expect(next.containsKey('startsIn'), isFalse, reason: '$where: no startsIn for the TV');
  } else {
    expect(_text(tester, key('mapHomeStartsIn')), next['startsIn'], reason: '$where: the seconds');
  }
  return next;
}

/// Plays game 1 of a night of [players] to the scoreboard (vote open and voted), compares, goes on through the stop (every
/// seat saves) and compares again at the next game's how-to card, now and 2.2 s later.
Future<void> _night(WidgetTester tester, {required bool tv, required int players}) async {
  final rig = tv
      ? await openTv(tester, players, picker: NightPicker.vote)
      : await CityRig.open(tester, remotePhones: players - 1, picker: NightPicker.vote, mount: true);
  final home = _KeepHome();
  final container = rig.container;
  // The TV has no taps, as in the app; a hosting phone has them (nothing here taps).
  final taps = tv ? null : GodotTaps(start: () {}, vote: (_) {});
  container.read(Provider<void>((ref) => attachGodotHome(ref, home, taps: taps)));
  final seats = rig.seats;
  expect(seats.length, players);

  // Game 1: the seats finish in seat order, so places 1 to 4 pay 5, 3, 2 and 1 Bolts and the rest 1 each.
  final scoreboard = <Map<String, Object?>>[];
  await rig.play(
    rig.solo({for (final (i, id) in seats.indexed) id: players - i}),
    atMapHome: () async {
      // The 2D scoreboard opens the vote of game 2; the remote phones vote (all but the last for card 1).
      await rig.t.until(() => rig.t.phones.every((p) => p.offers.isNotEmpty && p.offers.last.round == 2));
      for (final (i, phone) in rig.t.phones.indexed) {
        phone.vote(i == rig.t.phones.length - 1 ? 0 : 1);
      }
      await rig.t.until(
        () =>
            (container.read(nightVoteProvider)?.counts.values.fold<int>(0, (a, b) => a + b) ?? 0) ==
            rig.t.phones.length,
        limit: const Duration(seconds: 2),
      );
      await tester.pump();
      scoreboard.add(_compare(tester, home, tv: tv, where: 'scoreboard'));
    },
  );
  for (final (i, id) in seats.indexed) {
    rig.pay({id: rig.placeBolts(i + 1, 1)});
  }
  expect(scoreboard, hasLength(1), reason: 'the scoreboard was compared once');
  final board = scoreboard.single;

  // The scoreboard's literals, by hand from the rules: first place 5 Bolts, then 3, 2 and 1; places 4 to 8 pay 1 each and
  // are level (rank 4); nobody has moved, so every seat is the road's length less one tile from the Plaza.
  final toGo = rig.night.rules.roadLength - 1;
  final byId = {
    for (final s in (board['standings']! as List<Object?>).cast<Map<String, Object?>>()) s['id']! as String: s,
  };
  expect(board['title'], 'After game 1 of 5');
  expect(byId.keys.toSet(), seats.toSet());
  expect(byId[seats[0]], {'id': seats[0], 'rank': 1, 'toGo': toGo, 'bolts': 5});
  expect(byId[seats[1]], {'id': seats[1], 'rank': 2, 'toGo': toGo, 'bolts': 3});
  expect(byId[seats[2]], {'id': seats[2], 'rank': 3, 'toGo': toGo, 'bolts': 2});
  expect(byId[seats[3]], {'id': seats[3], 'rank': 4, 'toGo': toGo, 'bolts': 1});
  if (players == 8) {
    expect(byId[seats[7]], {'id': seats[7], 'rank': 4, 'toGo': toGo, 'bolts': 1}, reason: 'level players share a rank');
  }
  expect(board.containsKey('next'), isFalse, reason: 'no next-game card at the scoreboard');
  if (tv) {
    expect(board['line'], 'Closest to the Plaza leads');
    expect(board.containsKey('me'), isFalse);
  } else {
    expect(board['me'], {'id': seats[0], 'words': '5 Bolts'});
  }

  // The stop: every seat saves (2 Bolts each), no tile is built.
  await rig.finishStop(1, picks: everyoneSaves(rig));
  await tester.pump();
  final howTo = _compare(tester, home, tv: tv, where: 'how-to card');
  final next = _compareNext(tester, howTo, tv: tv, where: 'how-to card');
  final after = {
    for (final s in (howTo['standings']! as List<Object?>).cast<Map<String, Object?>>()) s['id']! as String: s,
  };
  expect(howTo['title'], 'After game 1 of 5');
  expect(after[seats[0]], {'id': seats[0], 'rank': 1, 'toGo': toGo, 'bolts': 7});
  expect(after[seats[1]], {'id': seats[1], 'rank': 2, 'toGo': toGo, 'bolts': 5});
  expect(after[seats[3]], {'id': seats[3], 'rank': 4, 'toGo': toGo, 'bolts': 3});
  expect(next['round'], 'Game 2');
  expect(next['text'], startsWith('Next: '));
  expect(howTo.containsKey('lastRound'), isFalse, reason: 'game 2 is not the last game');
  if (tv) {
    expect(howTo['line'], 'Closest to the Plaza leads');
  } else {
    expect(howTo['me'], {'id': seats[0], 'words': '7 Bolts'});
    expect(next['startsIn'], 'Starts in 6 s');
    // A little under 4 s of the 6 s wait are left 2.2 s on, in both (the card counts up to the next whole second).
    await tester.pump(const Duration(milliseconds: 2200));
    final later = _compare(tester, home, tv: tv, where: 'how-to card, 2.2 s later');
    final laterNext = _compareNext(tester, later, tv: tv, where: 'how-to card, 2.2 s later');
    expect(laterNext['startsIn'], 'Starts in 4 s');
  }
  expect(tester.takeException(), isNull);
  await tester.pumpWidget(const SizedBox.shrink());
}

void main() {
  systestWidgets('S-godot-home-2d: the TV with 8 players, the feed says what the 2D map home says', (tester) async {
    await _night(tester, tv: true, players: 8);
  });

  systestWidgets('S-godot-home-2d: a hosting phone with 4 players, the feed says what the 2D map home says', (
    tester,
  ) async {
    await _night(tester, tv: false, players: 4);
  });
}
