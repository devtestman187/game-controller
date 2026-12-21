import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/godot/feed_codec.dart';

import 'maphome_tv_support.dart';

// The pieces the S-godot-home-2d play tests share (godot_home_matches_2d_test.dart, godot_home_gaps_test.dart): a map home
// that keeps the driver's last `home` message, and readers of the 2D screen's own texts.

final class _NoSurface implements GodotSurface {
  @override
  Future<void> launch(int port, String token) async {}
  @override
  Future<void> front() async {}
  @override
  Future<void> park() async {}
  @override
  Future<void> back() async {}
  @override
  Future<void> finish() async {}
}

/// A [GodotMapHome] that keeps the last `home` message the driver gave it, as the JSON the feed would carry, and starts
/// no server.
final class KeepHome extends GodotMapHome {
  /// A map home with no surface, that has seen no message yet.
  KeepHome() : super(surface: _NoSurface());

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
    FeedInit? init,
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
String? textOf(WidgetTester tester, Finder finder) {
  if (finder.evaluate().isEmpty) return null;
  return tester.widget<Text>(finder).data;
}

/// The TV's vote strip (the last `home` message) against the 2D strip on screen: while the vote is open, the call to vote,
/// the seconds and the offered games; once it has settled, the result. With no `voteStrip` in the message, no vote is on screen.
void compareVoteStrip(WidgetTester tester, KeepHome home, {required String where}) {
  final strip = home.last!['voteStrip'] as Map<String, Object?>?;
  final shown = key('mapHomeVoteStrip');
  if (strip == null) {
    expect(
      find.descendant(of: shown, matching: find.byType(DecoratedBox)),
      findsNothing,
      reason: '$where: no vote on screen',
    );
    return;
  }
  if (strip.containsKey('result')) {
    expect(textOf(tester, key('mapHomeVoteResult')), strip['result'], reason: '$where: the settled result');
    return;
  }
  expect(
    find.descendant(of: shown, matching: find.text(strip['words']! as String)),
    findsOneWidget,
    reason: '$where: the call to vote',
  );
  expect(textOf(tester, key('mapHomeVoteSeconds')), strip['seconds'], reason: '$where: the seconds left');
  expect(textOf(tester, key('mapHomeVoteGames')), strip['games'], reason: '$where: the offered games');
}

/// The first text inside the widget with the key [name], or null when there is none.
String? firstTextIn(WidgetTester tester, String name) {
  final inside = find.descendant(of: key(name), matching: find.byType(Text));
  if (inside.evaluate().isEmpty) return null;
  return tester.widget<Text>(inside.first).data;
}
