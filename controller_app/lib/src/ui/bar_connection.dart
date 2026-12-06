import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart' as party show PlayerBadge;
import 'package:party_host/party_host.dart' show PhoneText, ToyLook, ToyLookScope, toyAccessoryHeadroom;
import 'package:protocol/protocol.dart' show PlayerCharacter;

import '../providers.dart';

/// The link's state as a dot (P6, M13 3c): the menu's connection row. A badge's disc, in the state's colour with the
/// look's ink edge, so the text beside it never changes colour with the link.
class ConnectionDot extends ConsumerWidget {
  const ConnectionDot({super.key});

  /// The dot's diameter, the size the chip's avatar always drew.
  static const dotSize = LinkDot.dotSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(clientStateProvider.select((s) => s.status));
    return LinkDot(status: status);
  }
}

/// The link's dot for a [status] the caller already has, as the Connect
/// screen's chip draws it beside its word.
class LinkDot extends StatelessWidget {
  const LinkDot({super.key, required this.status});

  final ClientStatus status;

  /// The dot's diameter, the size the chip's avatar always drew.
  static const dotSize = 12.0;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return CustomPaint(
      size: const Size.square(dotSize),
      painter: LinkDotPainter(look: look, color: linkDotColor(look, status)),
    );
  }
}

/// A link's state as a colour (M13 3c, rule 4): good when connected, caution
/// on the way, focus for a code to enter, and paper when there is no link (a
/// faded ink dot was lost on the Night sky, Claude's review).
Color linkDotColor(ToyLook look, ClientStatus status) => switch (status) {
  ClientStatus.connected => look.colors.good,
  ClientStatus.reconnecting || ClientStatus.connecting || ClientStatus.pairing => look.colors.caution,
  ClientStatus.waitingForCode => look.colors.focus,
  ClientStatus.idle || ClientStatus.failed => look.colors.paper,
};

/// The share of the dot's radius its paper core takes: a state disc stays a
/// badge with a paper middle, and the core holds the edge's 3:1 on its own
/// (M16 item 4).
const _coreShare = 0.42;

/// Paints [LinkDot]: the state's disc with the look's ink edge, as a badge is
/// drawn, so a dot reads on the pad and on the sky alike; a paper core on top,
/// as the mock-up's third frame draws it.
class LinkDotPainter extends CustomPainter {
  const LinkDotPainter({required this.look, required this.color});

  /// The look whose edge colour and width the dot is drawn with.
  final ToyLook look;

  /// The state's fill.
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - look.sizes.outlineWidth / 2;
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = look.sizes.outlineWidth
      ..color = look.colors.ink;
    canvas
      ..drawCircle(centre, radius, Paint()..color = color)
      ..drawCircle(centre, radius, edge)
      ..drawCircle(centre, radius * _coreShare, Paint()..color = look.colors.paper);
  }

  @override
  bool shouldRepaint(LinkDotPainter oldDelegate) => oldDelegate.look != look || oldDelegate.color != color;
}

/// The player badge's diameter, in logical pixels: the disc plus the room its
/// character's accessory needs above it ([toyAccessoryHeadroom]: 14.85 here)
/// is 47.85 (M13 step 8, rule 7).
const playerBadgeDiameter = 33.0;

/// The player's own badge (M13 step 8, rule 7): the look's
/// [party.PlayerBadge], a [party.ToyBadge] wearing the player's character as
/// the TV's join badge does, in a box tall enough for the accessory to stand
/// above the disc instead of being cut off.
class PlayerBadge extends StatelessWidget {
  const PlayerBadge({super.key, required this.number, this.character});

  final int number;

  /// The colour and accessory the host gave this player (M14 L7), or null for
  /// their number's default.
  final PlayerCharacter? character;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: PhoneText.youArePlayer(number),
    child: SizedBox(
      key: const Key('playerBadge'),
      width: playerBadgeDiameter,
      height: playerBadgeDiameter + toyAccessoryHeadroom(playerBadgeDiameter),
      // The disc sits at the bottom of the headroom's box, so the accessory
      // draws above it.
      child: Align(
        alignment: Alignment.bottomCenter,
        child: party.PlayerBadge(number: number, size: playerBadgeDiameter, character: character),
      ),
    ),
  );
}
