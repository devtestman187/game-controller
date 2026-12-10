import 'package:flutter/material.dart';
import 'package:toy_look/toy_look.dart';

import '../text/map_home_text.dart';
import '../text/night_setup_text.dart';
import '../text/night_text.dart';
import 'map_home_way_on.dart' show MapHomeWaitBar;
import 'map_shop/map_shop_cards.dart';
import 'map_shop/map_shop_rail.dart' show RailBoltsTile, RailDotsTile;

const _gapPx = 2.0;

/// The tall green tile of the way on: a thumb-sized target, two lines of text at most.
const _wayTileHeightPx = 76.0;

/// The rail of the host phone's home between games (P3, P3b): the three dots, the seat's Bolts when this phone has a
/// player, and [wayOn] at the bottom (the next game and Start, the host's two game buttons, or Back to games). It is the
/// shop's rail with the shop gone, so the map and the buttons keep the places they have at the stop.
class HostHomeRail extends StatelessWidget {
  /// Creates the rail; [bolts] is null when the phone has no player of its own, and [wayOn] null leaves the bottom empty.
  const HostHomeRail({super.key, required this.bolts, required this.isMenuOpen, required this.onDots, this.wayOn});

  /// The Bolts the phone's player holds, or null.
  final int? bolts;

  /// Whether the dots' menu is open.
  final bool isMenuOpen;

  /// The dots' tap.
  final VoidCallback onDots;

  /// What stands at the bottom, already waiting for the how-to card; null for nothing.
  final Widget? wayOn;

  @override
  Widget build(BuildContext context) => Column(
    key: const Key('mapShopRail'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          const Expanded(child: SizedBox.shrink()),
          const SizedBox(width: _gapPx),
          Expanded(
            child: RailDotsTile(isOpen: isMenuOpen, onTap: onDots),
          ),
        ],
      ),
      const SizedBox(height: _gapPx),
      if (bolts != null) RailBoltsTile(bolts: bolts!),
      Expanded(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: SingleChildScrollView(reverse: true, child: wayOn ?? const SizedBox.shrink()),
        ),
      ),
    ],
  );
}

/// A green tile of the way on, [_wayTileHeightPx] high, with up to two lines of [label]; [onTap] null mutes it.
class _WayTile extends StatelessWidget {
  const _WayTile({super.key, required this.label, required this.icon, required this.onTap});

  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return RailTile(
      height: _wayTileHeightPx,
      fill: look.colors.good,
      isInert: onTap == null,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: ToySizes.space4, vertical: ToySizes.space4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22, color: look.colors.ink),
            const SizedBox(width: ToySizes.space4),
            Flexible(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: look.type.button.copyWith(fontSize: railBigTextPx, color: look.colors.ink, height: 1.1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The way on when the night picks the next game (P3): the card with the game, how long until it starts and the filling
/// bar, and Start game N under it. Put it inside a [MapHomeAtHowTo].
class HostHomeNext extends StatelessWidget {
  /// Creates the card for round [round], whose game [nextText] names (null while a vote has not picked it).
  const HostHomeNext({
    super.key,
    required this.round,
    required this.nextText,
    required this.wait,
    required this.onStart,
  });

  /// The round the button starts, counting from 1.
  final int round;

  /// The "Next: game" line, or null while the vote has not settled it.
  final String? nextText;

  /// How long the how-to card waits before the game starts by itself.
  final Duration wait;

  /// Starts the round now.
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RailTile(
          key: const Key('mapHomeNextCard'),
          height: railTileHeightPx,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: ToySizes.space4, vertical: ToySizes.space8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Two lines at most, at the small text size: "Next: Bumper" / "Round" fits the rail's width at 14.5.
                Text(
                  nextText ?? MapHomeText.nextVoteWinner,
                  key: const Key('mapHomeNext'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: look.type.button.copyWith(fontSize: railSmallTextPx, color: look.colors.ink, height: 1.1),
                ),
                const SizedBox(height: ToySizes.space4),
                MapHomeWaitBar(key: ValueKey(round), wait: wait, unit: 0.75, secondsLabel: MapHomeText.startsIn),
              ],
            ),
          ),
        ),
        const SizedBox(height: _gapPx),
        _WayTile(
          key: const Key('mapHomeStartGame'),
          label: MapHomeText.startGame(round),
          icon: Icons.play_arrow,
          onTap: onStart,
        ),
      ],
    );
  }
}

/// The way on where the host picks the game (P3b): "Start game N" over the two game buttons. Put it inside a
/// [MapHomeAtHowTo].
class HostHomeGames extends StatelessWidget {
  /// Creates the buttons for round [round]; [onBumperRound] null mutes the Bumper Round.
  const HostHomeGames({super.key, required this.round, required this.onShapeRace, required this.onBumperRound});

  /// The round the pick starts, counting from 1.
  final int round;

  /// Starts a Shape Race round.
  final VoidCallback onShapeRace;

  /// Starts a Bumper Round, or null while the Arena cannot host one.
  final VoidCallback? onBumperRound;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RailTile(
          height: railTileHeightPx,
          child: Center(
            child: RailText(MapHomeText.startGame(round), size: railBigTextPx, color: look.colors.ink),
          ),
        ),
        const SizedBox(height: _gapPx),
        _WayTile(
          key: const Key('nightShapeRace'),
          label: NightSetupText.shapeRace,
          icon: Icons.extension,
          onTap: onShapeRace,
        ),
        const SizedBox(height: _gapPx),
        _WayTile(
          key: const Key('nightBumper'),
          label: NightText.bumperRound,
          icon: Icons.sports_baseball,
          onTap: onBumperRound,
        ),
      ],
    );
  }
}

/// The final scores' one button (P3, final): the night is over, so it goes back to the games.
class HostHomeBack extends StatelessWidget {
  /// Creates the button.
  const HostHomeBack({super.key, required this.onTap});

  /// Ends the night and leaves for the game picker.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) =>
      _WayTile(key: const Key('nightBackToGames'), label: NightText.backToGames, icon: Icons.arrow_back, onTap: onTap);
}
