import 'package:flutter/widgets.dart';
import 'package:rally_game/rally_game.dart' show DriftTiming, SteeringHelp;

import '../night/night_settings.dart';
import '../night/variant.dart';
import 'game_screen.dart';
import 'rally_game_screen.dart';

/// Test only: when set, a Wind-Up Rally round runs this many laps instead of the night settings' laps (the setup offers
/// 3 to 5, so a short on-device race cannot come from the settings). Null in the app.
@visibleForTesting
int? rallyLapsForTest;

/// The screen that plays a night round of [variant]: Wind-Up Rally's, with the laps, the steering help, the drift and the timer
/// scale of [settings], or the Arena's for the Bumper Round and the Arena's own rounds. Every place that opens an
/// Arena-style round builds its screen here, so a game never opens on another game's screen. Shape Race has its own
/// screens and is not opened through this.
Widget openVariantRound(VariantGame variant, {NightSettings settings = const NightSettings()}) => switch (variant) {
  VariantGame.windUpRally => RallyGameScreen(
    laps: rallyLapsForTest ?? settings.rallyLaps,
    help: switch (settings.steeringHelp) {
      RallySteeringHelp.off => SteeringHelp.off,
      RallySteeringHelp.light => SteeringHelp.light,
      RallySteeringHelp.strong => SteeringHelp.strong,
    },
    drift: switch (settings.drift) {
      RallyDrift.quick => DriftTiming.quick,
      RallyDrift.normal => DriftTiming.normal,
      RallyDrift.slow => DriftTiming.slow,
    },
    timerScale: settings.timerScale,
    speed: settings.rallySpeed,
    carSize: settings.rallyCarSize,
  ),
  VariantGame.shapeRace || VariantGame.arenaRace || VariantGame.bumperRound => const GameScreen(),
};
