import 'dart:math';

import 'night_awards.dart';
import 'party_night.dart' show nightBumperRoundReady;

/// The games tonight may play: Shape Race always, and the Bumper Round while the Arena can host one. The awards are drawn
/// from these alone, so a card never names an award the night can't win (M14 f1, r5 finding 3).
const _nightGames = {NightAwardGame.puzzle, if (nightBumperRoundReady) NightAwardGame.bumper};

/// The three awards a night plays for, drawn from [random]: the start card's pick, shared with the map lobby so the two
/// cannot draw by different rules. The same [random] state gives the same three ([drawAwards]).
List<NightAward> pickNightAwards(Random random) => drawAwards(random, games: _nightGames);
