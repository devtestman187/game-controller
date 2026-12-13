import 'dart:math';

import 'night_awards.dart';
import 'party_night.dart' show nightBumperRoundReady;
import 'variant.dart';

/// The games tonight may play: Shape Race always, and the Bumper Round while the Arena can host one. The awards are drawn
/// from these alone, so a card never names an award the night can't win (M14 f1, r5 finding 3).
const _nightGames = {VariantGame.shapeRace, if (nightBumperRoundReady) VariantGame.bumperRound};

/// The games the awards are drawn from: [_nightGames], and the Wind-Up Rally when [rallyPlayable] (this host offers it
/// and the night's pool plays it).
Set<VariantGame> nightAwardGames({required bool rallyPlayable}) => {
  ..._nightGames,
  if (rallyPlayable) VariantGame.windUpRally,
};

/// The award game a night game earns for. Arena Race has no night round, so it earns none.
NightAwardGame? _awardGameOf(VariantGame game) => switch (game) {
  VariantGame.shapeRace => NightAwardGame.puzzle,
  VariantGame.bumperRound => NightAwardGame.bumper,
  VariantGame.windUpRally => NightAwardGame.rally,
  VariantGame.arenaRace => null,
};

/// The three awards a night plays for, drawn from [random]: the start card's pick, shared with the map lobby so the two
/// cannot draw by different rules. Bolt Hog is drawn only when [games] holds the Wind-Up Rally (a night that may play
/// it); the default is the games every night has. The same [random] state gives the same three ([drawAwards]).
List<NightAward> pickNightAwards(Random random, {Set<VariantGame> games = _nightGames}) =>
    drawAwards(random, games: {for (final game in games) ?_awardGameOf(game)});
