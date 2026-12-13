import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test_game/test_game.dart' show ArenaMode;
import 'package:toy_look/toy_look.dart';

import '../arena_settings_provider.dart';
import '../night/night_pick.dart';
import '../night/night_settings.dart';
import '../night/variant.dart';
import 'games_screen.dart';
import 'puzzle_choice.dart';
import 'variant_round.dart';

/// Opens the game a night's round picked, at the pick's map and tier: Shape Race's puzzle of the tier, or the Bumper
/// Round on the pick's map (the host presses Start on its waiting card, as today). Arena Race has no night round, so
/// nothing opens for it and null comes back. Otherwise the future completes when the game's screen is popped.
/// With [wipe] the game opens through the toy wipe (the night card's first round); otherwise the plain fade.
Future<Object?>? openNightPick(BuildContext context, WidgetRef ref, NightPick pick, {bool wipe = false}) {
  final variant = pick.variant;
  switch (variant.game) {
    case VariantGame.shapeRace:
      return openShapeRacePuzzle(context, ref, PuzzleChoice(level: variant.tier), wipe: wipe);
    case VariantGame.bumperRound:
      ref.read(arenaSettingsProvider.notifier)
        ..setMode(ArenaMode.bumper)
        ..setMap(variant.mapId);
      final navigator = Navigator.of(context);
      final screen = openVariantRound(variant.game, settings: ref.read(nightSettingsProvider));
      return wipe
          ? navigator.push<Object?>(ToyWipeRoute<Object?>(builder: (_) => screen))
          : navigator.push<Object?>(MaterialPageRoute<Object?>(builder: (_) => screen));
    case VariantGame.arenaRace:
    // Wind-Up Rally has no screen yet (slices 4c and 4d-2); no pool or offer reaches it, so nothing opens here.
    case VariantGame.windUpRally:
      return null;
  }
}
