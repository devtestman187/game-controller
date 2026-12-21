// A Godot map home with no feed behind it, for the host phone's tests.
// ignore_for_file: implementation_imports
import 'dart:async';

import 'package:party_host/party_host.dart' as party;
import 'package:party_host/src/godot/feed_codec.dart';

final class _Surface implements party.GodotSurface {
  @override
  Future<void> launch(int port, String token) async {}
  @override
  Future<void> front() async {}
  @override
  Future<void> back() async {}
  @override
  Future<void> park() async {}
  @override
  Future<void> finish() async {}
}

/// What the driver last told Godot.
typedef SentHome = ({String? startWords, bool? voteHere, int? myPick});

/// A map home with no feed behind it: the test types Godot's `input` into [input], reads what the driver sent in
/// [sent], and sets whether Godot is in front with [front].
final class FakeGodotHome extends party.GodotMapHome {
  FakeGodotHome() : super(surface: _Surface());

  final input = StreamController<GodotMessage>.broadcast();
  final sent = <SentHome>[];

  /// The look of every init the driver sent, in order (`day` or `night`).
  final looks = <String>[];
  bool front = false;
  int backs = 0;
  int ends = 0;

  @override
  Stream<GodotMessage> get reports => input.stream;

  @override
  bool get godotInFront => front;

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
  }) async {
    front = true;
    looks.add(init.look);
    sent.add((startWords: startWords, voteHere: voteHere, myPick: myPick));
  }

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
  }) {
    if (init != null) looks.add(init.look);
    sent.add((startWords: startWords, voteHere: voteHere, myPick: myPick));
  }

  @override
  void sendToBack() {
    backs++;
    front = false;
  }

  @override
  void leaveHome() => front = false;

  @override
  Future<void> endNight() async {
    ends++;
    front = false;
  }

  @override
  void dispose() {
    unawaited(input.close());
    super.dispose();
  }
}
