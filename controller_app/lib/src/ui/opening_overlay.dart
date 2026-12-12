import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart'
    show CityMapView, CityOpeningMarks, CitySnapshot, OpeningText, ToyButton, ToyLookScope, ToySizes;
import 'package:protocol/protocol.dart' show PlayerCharacter;

import '../providers.dart';
import 'bar_connection.dart' show PlayerBadge;
import 'choices_screen.dart';
import 'corner_insets.dart';
import 'map_shop_text.dart';
import 'phone_city.dart';

/// The room between the cards and the map, and round the frame, in logical pixels.
const _gapPx = 12.0;

/// The room kept under the floating corner before the map starts, in logical pixels.
const _cornerClearPx = 4.0;

/// The cards' column, in logical pixels, at 852 wide and in the compact 640 layout.
const _cardsWidthPx = 300.0;
const _cardsWidthCompactPx = 232.0;

/// Below this window width the frame is compact.
const _compactBelowPx = 700.0;

/// The joined phone's round screens over the pad: the opening while it runs, and the choice round (the map shop or
/// today's plain list). Both are drawn here so the controller screen mounts one widget.
class JoinedOverlays extends ConsumerWidget {
  const JoinedOverlays({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Held from the start, so a message that arrives before its screen needs it is not missed: the night's total for the
    // stop's pill, and the city the opening and the map shop draw.
    ref
      ..listen(nightGamesProvider, (previous, next) {})
      ..listen(cityProvider, (previous, next) {});
    return const Stack(
      children: [
        Positioned.fill(child: OpeningOverlay()),
        Positioned.fill(child: ChoicesOverlay()),
      ],
    );
  }
}

/// The opening on a joined phone (opening1b, mock-up 4): this phone's own spot, the goal, and the city with its own
/// road lit. Nothing while no opening is set. The map keeps under the floating corner. The phone has a Next button (one
/// tap sends one Next to the host) and a Skip button (one tap sends one Skip).
class OpeningOverlay extends ConsumerWidget {
  const OpeningOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final opening = ref.watch(openingProvider);
    if (opening == null) return const SizedBox.shrink();
    final look = ToyLookScope.of(context);
    final city = ref.watch(cityProvider);
    final me = ref.watch(identityProvider).controllerId;
    final own = city?.tokens.where((t) => t.playerId == me).firstOrNull;
    final player = ref.watch(clientStateProvider.select((s) => s.player));
    final character = ref.watch(clientStateProvider.select((s) => s.character));
    final corner = ref.watch(cornerInsetsProvider);
    return Material(
      key: const Key('openingOverlay'),
      color: look.colors.background,
      child: LayoutBuilder(
        builder: (context, box) => Padding(
          padding: const EdgeInsets.all(_gapPx),
          child: Row(
            children: [
              SizedBox(
                width: box.maxWidth < _compactBelowPx ? _cardsWidthCompactPx : _cardsWidthPx,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (own != null) ...[
                      _SpotCard(
                        name: ref.watch(identityProvider).name,
                        district: OpeningText.districtName(own.roadId),
                        number: player ?? opening.seat + 1,
                        character: character,
                      ),
                      const SizedBox(height: _gapPx),
                    ],
                    Expanded(
                      child: _GoalCard(players: opening.players, games: opening.games),
                    ),
                    const SizedBox(height: _gapPx),
                    // One tap, one send: the phone does not know which card the host shows, so it is never held back.
                    Row(
                      children: [
                        Expanded(
                          child: ToyButton(
                            key: const Key('openingNext'),
                            label: OpeningText.next,
                            onPressed: ref.read(clientProvider).sendOpeningNext,
                          ),
                        ),
                        const SizedBox(width: _gapPx),
                        Expanded(
                          child: ToyButton(
                            key: const Key('openingSkip'),
                            label: OpeningText.skipPhone,
                            onPressed: ref.read(clientProvider).sendOpeningSkip,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (city != null) ...[
                const SizedBox(width: _gapPx),
                // The map starts under the floating corner, which stands over the right-hand side.
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(top: corner.bottom + _cornerClearPx - _gapPx),
                    child: _OpeningMap(
                      snapshot: city,
                      me: own?.playerId,
                      ownColor: ownPlayerColor(ref, look),
                      ownSlot: ownPlayerSlot(ref),
                      daylight: opening.daylight,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The cream card of the frame: paper in an ink outline with the look's corners.
class _Paper extends StatelessWidget {
  const _Paper({super.key, required this.child, this.color});

  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? look.colors.paper,
        borderRadius: BorderRadius.circular(ToySizes.cardCorner),
        border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
      ),
      child: Padding(padding: const EdgeInsets.all(ToySizes.space12), child: child),
    );
  }
}

class _SpotCard extends StatelessWidget {
  const _SpotCard({required this.name, required this.district, required this.number, required this.character});

  final String name;
  final String district;
  final int number;
  final PlayerCharacter? character;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return _Paper(
      key: const Key('openingSpot'),
      child: Row(
        children: [
          PlayerBadge(number: number, character: character),
          const SizedBox(width: ToySizes.space12),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(name, style: look.type.title.copyWith(color: look.colors.ink)),
                  Text(MapShopText.yourSpot, style: look.type.body.copyWith(color: look.colors.inkSoft)),
                  Text(district, style: look.type.button.copyWith(color: look.colors.ink)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The goal: "Build your road." and the night's win line, or the solo line when this is the only player.
class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.players, required this.games});

  final int players;
  final int games;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final line = players == 1 ? OpeningText.reachPlaza(games) : OpeningText.closestWins(games);
    return _Paper(
      key: const Key('openingGoal'),
      color: look.colors.caution,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: 220,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  OpeningText.buildYourRoad,
                  textAlign: TextAlign.center,
                  style: look.type.title.copyWith(color: look.colors.ink),
                ),
                const SizedBox(height: ToySizes.space8),
                Text(
                  line,
                  textAlign: TextAlign.center,
                  style: look.type.title.copyWith(color: look.colors.ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The city with only this phone's token, its road lit and a "You" tag, in a rounded frame.
class _OpeningMap extends StatelessWidget {
  const _OpeningMap({
    required this.snapshot,
    required this.me,
    required this.ownColor,
    required this.ownSlot,
    required this.daylight,
  });

  final CitySnapshot snapshot;

  /// Whether the map is a day board, as the host sent it for the coming game.
  final bool daylight;
  final String? me;
  final Color? ownColor;

  /// This phone's colour slot (1 to 6), or null for the seat's.
  final int? ownSlot;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final own = me;
    final shown = phoneCitySnapshot(snapshot, onlyToken: own);
    return DecoratedBox(
      key: const Key('openingMap'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(ToySizes.cardCorner),
        border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(ToySizes.cardCorner),
        child: CityMapView(
          snapshot: shown,
          daylight: daylight,
          colorOf: own == null ? null : (id) => id == own ? ownColor : null,
          slotOf: own == null ? null : (id) => id == own ? ownSlot : null,
          opening: own == null
              ? null
              : CityOpeningMarks(names: {own: MapShopText.you}, landing: {own: 1}, litProgress: 1, leadLines: false),
        ),
      ),
    );
  }
}
