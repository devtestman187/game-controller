import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart' show ToyLookScope, ToySizes, toyAccessoryHeadroom;
import 'package:protocol/protocol.dart' show PlayerCharacter, StatusMessage;

import '../gyro.dart';
import '../layout_corner.dart';
import '../pill_layout.dart';
import '../providers.dart';
import 'bar_connection.dart';
import 'status_panel.dart';

/// What the status pill holds right now: the player's own number and character (the badge), and the game's status when
/// it shows (the panel). Nothing in it means no pill.
class PillParts {
  const PillParts({this.player, this.character, this.status});

  /// This phone's player number, or null before the host names one.
  final int? player;

  /// The colour and accessory the host gave this player.
  final PlayerCharacter? character;

  /// The game's status, only while a TV is linked and no game is drawn on this phone (a shown game draws its own, m12
  /// §2.7); null otherwise.
  final StatusMessage? status;

  bool get isEmpty => player == null && status == null;

  @override
  bool operator ==(Object other) =>
      other is PillParts && other.player == player && other.character == character && other.status == status;

  @override
  int get hashCode => Object.hash(player, character, status);
}

final pillPartsProvider = Provider<PillParts>((ref) {
  final player = ref.watch(clientStateProvider.select((s) => s.player));
  final character = ref.watch(clientStateProvider.select((s) => s.character));
  final connected = ref.watch(clientStateProvider.select((s) => s.isConnected));
  final status = ref.watch(gameStatusProvider);
  final gameShown = ref.watch(showsGameProvider);
  return PillParts(
    player: player,
    character: character,
    status: connected && !gameShown && !status.isHidden ? status : null,
  );
});

/// The disc's inset in the pill: the badge's disc is 33 in a 42 capsule.
const _badgeInsetPx = (pillHeightPx - playerBadgeDiameter) / 2;

/// The status pill (topbar1 pill slice): the player's badge and the game's status panel in one paper capsule with the
/// look's ink edge, at the top center with the corner buttons' top, filled with bad while the status warns. Its width
/// is its content's, up to [pillMaxWidth], so it never meets a pad control, the corner buttons or the round strip; a
/// narrow room cuts the text with an ellipsis and the bar to the text (the short form). It fills its parent, which is the
/// screen, and takes touches only where it is drawn.
class StatusPill extends ConsumerWidget {
  const StatusPill({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final parts = ref.watch(pillPartsProvider);
    if (parts.isEmpty) return const SizedBox.shrink();
    final mode = ref.watch(gyroProvider.select((g) => g.mode));
    final mm = ref.watch(pxPerMmProvider);
    final buttonSize = ref.watch(stickSettingsProvider.select((s) => s.buttonSize));
    // Over a game the controls take the saved opacity, and the corner and the pill follow them.
    final opacity = ref.watch(showsGameProvider) ? ref.watch(controlsSettingsProvider).opacity : 1.0;
    return LayoutBuilder(
      builder: (context, box) {
        final room = pillMaxWidth(box.biggest, mode: mode, mm: mm, buttonSize: buttonSize);
        return Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.only(top: cornerTopPx),
            child: Opacity(
              opacity: opacity,
              child: _PillBody(parts: parts, room: room),
            ),
          ),
        );
      },
    );
  }
}

class _PillBody extends StatelessWidget {
  const _PillBody({required this.parts, required this.room});

  final PillParts parts;

  /// The most the pill may be wide.
  final double room;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final player = parts.player;
    // Too little room for a status beside a badge: the badge stays alone.
    final status = room >= pillStatusMinPx || player == null ? parts.status : null;
    final warning = status?.warning ?? false;
    // The ink edge is part of the capsule's 42, and the container adds it to the padding.
    final edge = look.sizes.outlineWidth;
    return Container(
      key: const Key('statusPill'),
      height: pillHeightPx,
      constraints: BoxConstraints(maxWidth: room),
      padding: EdgeInsets.only(
        left: (player == null ? ToySizes.space12 : _badgeInsetPx) - edge,
        right: (status == null ? _badgeInsetPx : ToySizes.space12) - edge,
      ),
      decoration: ShapeDecoration(
        color: warning ? look.colors.bad : look.colors.paper,
        shape: StadiumBorder(
          side: BorderSide(color: look.colors.ink, width: look.sizes.outlineWidth),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (player != null)
            // The disc fills the capsule's height less its inset; the accessory stands above it, out of the capsule.
            SizedBox.square(
              dimension: playerBadgeDiameter,
              child: OverflowBox(
                minHeight: 0,
                maxHeight: playerBadgeDiameter + toyAccessoryHeadroom(playerBadgeDiameter),
                alignment: Alignment.bottomCenter,
                child: PlayerBadge(number: player, character: parts.character),
              ),
            ),
          if (player != null && status != null) const SizedBox(width: ToySizes.space8),
          if (status != null)
            Flexible(
              child: StatusPanel(status: status, barMinWidth: room < pillShortBelowPx ? 0 : null),
            ),
        ],
      ),
    );
  }
}
