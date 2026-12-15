import 'package:puzzle_game/puzzle_game.dart' show Level;

import '../night/night_settings.dart';
import '../night/variant.dart';

/// Every word the night setup screen and the start card's setup buttons show (M17 night2b d2g), in one place like
/// [NightText]: short common words, for a child reading from the couch.
abstract final class NightSetupText {
  static const title = 'Set up your night';

  // The rows' labels.
  static const nightType = 'Night type';
  static const howLong = 'How long';
  static const games = 'Games';
  static const easiest = 'Easiest';
  static const hardest = 'Hardest';
  static const whoPicks = 'Who picks the next game';

  // The chips' names.
  static const threeRounds = '3 rounds';
  static const fiveRounds = '5 rounds';
  static const quickNight = 'Quick night';
  static const cityRushNight = 'City Rush';
  static const shapeRace = 'Shape Race';
  static const bumperRound = 'Bumper Round';
  static const arenaRace = 'Arena Race';
  static const windUpRally = 'Wind-Up Rally';
  static const easy = 'Easy';
  static const medium = 'Medium';
  static const hard = 'Hard';

  // The picker's names, and the one line under the row that says what the chosen one does.
  static const pickerHost = 'I pick';
  static const pickerDirector = 'Night director';
  static const pickerShuffle = 'Shuffle';
  static const pickerPlaylist = 'Playlist';
  static const pickerHostHelp = 'You choose each game yourself, every time.';
  static const pickerDirectorHelp = 'The usual way: the night director picks each game and says why.';
  static const pickerShuffleHelp = 'A game picked by luck, none twice until all have been played.';
  static const pickerPlaylistHelp = 'Your chosen games, one after another, in the order listed.';
  static const pickerVoteHelp = 'Phones vote on the next game for 5 seconds. A tie or no vote picks one by luck.';
  static const pickerRotating = 'Rotating';
  static const pickerVote = 'Vote';

  /// The line under the night type row while City Rush is on.
  static const cityRushHelp = 'Five games. Bolts build your road to the Plaza.';

  // The buttons.
  static const done = 'Done';
  static const kidsNight = 'Kids night';

  /// The Wind-Up Rally rows: the laps and the steering help (the proposal's own words).
  static const laps = 'Laps';
  static const steeringHelp = 'Steering help';
  static const steeringOff = 'Off';
  static const steeringLight = 'Light';
  static const steeringStrong = 'Strong';

  /// The Drift row (owner-approved words).
  static const drift = 'Drift';
  static const driftQuick = 'Quick';
  static const driftNormal = 'Normal';
  static const driftSlow = 'Slow';

  /// A Drift chip's words.
  static String driftName(RallyDrift drift) => switch (drift) {
    RallyDrift.quick => driftQuick,
    RallyDrift.normal => driftNormal,
    RallyDrift.slow => driftSlow,
  };

  /// The Car speed row (owner-approved words).
  static const carSpeed = 'Car speed';

  /// The Car speed's minus (U+2212) and plus buttons.
  static const speedDown = '−';
  static const speedUp = '+';

  /// The Car speed's words: the speed and an x, as 1x, 1.25x and so on.
  static String speedName(double speed) => speed == speed.roundToDouble() ? '${speed.round()}x' : '${speed}x';

  /// The Car size row (owner-approved words).
  static const carSize = 'Car size';

  /// A Car size's words: the size as a whole percent, as 100%, 70% and so on.
  static String carSizeName(double size) => '${(size * 100).round()}%';

  /// A laps chip's words: the number of laps, as a plain number.
  static String lapsName(int laps) => '$laps';

  /// A steering help chip's words.
  static String steeringHelpName(RallySteeringHelp help) => switch (help) {
    RallySteeringHelp.off => steeringOff,
    RallySteeringHelp.light => steeringLight,
    RallySteeringHelp.strong => steeringStrong,
  };

  /// The cat's note: nights follow the host's own cat setting, so the screen has no cat row.
  static const catNote = 'The cat follows your Games settings';

  /// The switch row at the end of the setup list: the long opening plays again at the next start.
  static const showIntro = 'Show the intro';
  static const showIntroLine = 'Play the whole City Rush intro at the start, not the short one.';

  // The start card's.
  static const setUp = 'Set up';
  static const startTheNight = 'Start the night';
  static const gamesPickedForYou = 'Games are picked for you';

  /// What the chip for [game] says.
  static String gameName(VariantGame game) => switch (game) {
    VariantGame.shapeRace => shapeRace,
    VariantGame.bumperRound => bumperRound,
    VariantGame.arenaRace => arenaRace,
    VariantGame.windUpRally => windUpRally,
  };

  /// What a difficulty chip for [level] says.
  static String levelName(Level level) => switch (level) {
    Level.easy => easy,
    Level.medium => medium,
    Level.hard => hard,
  };

  /// What the chip for [picker] says.
  static String pickerName(NightPicker picker) => switch (picker) {
    NightPicker.host => pickerHost,
    NightPicker.director => pickerDirector,
    NightPicker.shuffle => pickerShuffle,
    NightPicker.playlist => pickerPlaylist,
    NightPicker.rotating => pickerRotating,
    NightPicker.vote => pickerVote,
  };

  /// The line that says what [picker] does, shown under the row.
  static String pickerHelp(NightPicker picker) => switch (picker) {
    NightPicker.host => pickerHostHelp,
    NightPicker.director => pickerDirectorHelp,
    NightPicker.shuffle => pickerShuffleHelp,
    NightPicker.playlist => pickerPlaylistHelp,
    NightPicker.vote => pickerVoteHelp,
    NightPicker.rotating => pickerHostHelp,
  };
}
