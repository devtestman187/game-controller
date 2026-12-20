import 'package:connection/connection.dart' show GamePlayer;

import '../city/art/city_marks.dart' show cityDistrictNames;
import '../city/board.dart' show Gate, GateKind;
import '../city/city_night.dart';
import '../night/city_broadcaster.dart' show cityStateOf;
import '../text/night_text.dart';
import '../ui/map_home_words.dart' show mapHomeTitle;
import 'feed_codec.dart';

/// The made-up player ids of the sample: eight seats, in slot order.
const _sampleIds = ['p1', 'p2', 'p3', 'p4', 'p5', 'p6', 'p7', 'p8'];

/// Tiles built per sample player, in the order of [_sampleIds]: a few roads, each with its own count.
const _sampleBuilds = <(String, int)>[('p1', 2), ('p2', 1), ('p3', 3), ('p4', 1)];

/// The table for the loading screen: the night look, two lights per player, the eight seats, and the city names.
/// Sample data only: no real player, nickname or id.
FeedInit godotSampleInit() => FeedInit(
  look: 'night',
  lightsPer: 2,
  headlights: false,
  players: [
    for (var seat = 0; seat < _sampleIds.length; seat++)
      FeedPlayer(
        id: _sampleIds[seat],
        name: NightText.playerName(null, seat + 1),
        color: GamePlayer(id: _sampleIds[seat], number: seat + 1).color,
        seat: seat,
      ),
  ],
  districts: cityDistrictNames,
);

/// The first picture of the 2D map home, shown while Godot loads: the sample city and its header, with no vote,
/// wait, line or words. `seq` is 1.
FeedHome godotSampleHome() {
  final night = _sampleNight();
  return FeedHome(
    seq: 1,
    city: cityStateOf(night)!.toPayload(),
    title: mapHomeTitle(isFinal: false, game: night.gamesPlayed, games: night.rules.nightGames),
  );
}

/// A night of eight sample players, a gate on the first player's road, and a few built tiles on several roads.
CityNight _sampleNight() {
  final night = CityNight.start(playerIds: _sampleIds);
  final firstRoad = night.tokenOf(_sampleIds.first)!.roadId;
  night.board.placeGate(Gate(roadId: firstRoad, tileIndex: 3, kind: GateKind.brokenBridge));
  for (final (id, count) in _sampleBuilds) {
    // Saved Bolts pay for the builds; four saves is more than the largest build costs at eight players.
    for (var save = 0; save < 4; save++) {
      night.saveBolts(id);
    }
    night.build(id, count);
  }
  return night;
}
