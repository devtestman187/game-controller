import 'package:connection/connection.dart' show ClientStatus;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart' show ToyLookScope, ToySizes;

import '../gyro.dart';
import '../host/hosting.dart';
import '../layout.dart';
import '../layout_corner.dart';
import '../pill_layout.dart';
import '../providers.dart';
import 'corner_insets.dart';
import 'round_strip.dart';
import 'round_strip_slot.dart';

/// The words of the link banner (topbar1 pictures B1 and B1h).
const linkLostWords = 'Connection lost. Trying again';
const linkLostHostWords = 'Thumb Party TV link lost. Trying again';
const linkRetryWord = 'Retry now';

/// The banner's height, the round strip's.
const linkBannerHeightPx = roundStripHeightPx;

/// The Retry now button's width: the picture's 104 by 48.
const linkRetryWidthPx = 104.0;

/// The banner keeps this far from the corner buttons, as the round strip does from the pill.
const _cornerClearPx = 8.0;

/// The banner keeps this far from a pad control's touch area on the right hand (the face buttons and, in Sticks, RB).
const _padClearPx = 2.0;

/// The narrowest the banner is cut to, so its words and the button always have room.
const _minWidthPx = 200.0;

/// The link is down: the client is reconnecting. [hosting] tells a host phone, whose own player's link to its TV it is,
/// from a joined phone; [attempt] is the client's own count of tries (0 before the first).
typedef LinkLoss = ({bool hosting, int attempt});

/// Null while the link is up or was never made; otherwise what the banner and the corner need. It is the one place the
/// phone decides the link is down: the floating corner's red dot and its greyed Pause read it as the banner does.
final linkLossProvider = Provider<LinkLoss?>((ref) {
  final client = ref.watch(clientStateProvider);
  if (client.status != ClientStatus.reconnecting) return null;
  return (hosting: ref.watch(hostingProvider)?.live ?? false, attempt: client.attempt);
});

/// The round strip's slot (topbar1 Part B): the strip, or while the link is down the banner in its place, so the strip
/// (stale without a link) is hidden and comes back on reconnect. Fills its parent, the screen.
class LinkBannerSlot extends ConsumerWidget {
  const LinkBannerSlot({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loss = ref.watch(linkLossProvider);
    if (loss == null) return const RoundStripSlot(child: RoundStrip());
    final pause = ref.watch(cornerInsetsProvider).pause;
    final mode = ref.watch(gyroProvider.select((g) => g.mode));
    final mm = ref.watch(pxPerMmProvider);
    final buttonSize = ref.watch(stickSettingsProvider.select((s) => s.buttonSize));
    return LayoutBuilder(
      builder: (context, box) {
        final right = linkBannerRight(box.biggest, pause: pause, mode: mode, mm: mm, buttonSize: buttonSize);
        return Align(
          alignment: Alignment.topLeft,
          child: Padding(
            padding: const EdgeInsets.only(left: stripLeftPx, top: cornerTopPx),
            child: SizedBox(
              width: right - stripLeftPx,
              child: _Banner(loss: loss),
            ),
          ),
        );
      },
    );
  }
}

/// Where the banner's right end is on a screen of [box] (it starts at [stripLeftPx], like the strip): 8 before the
/// corner buttons, and no closer than [_padClearPx] to a touch area of the right hand's controls, which the banner's
/// 48 px reach over at the top (the face buttons' circles in D-pad and Gyro, RB in Sticks). The left hand is not
/// kept clear: with no link its pad does nothing, and the banner starts at the screen's edge as the strip does.
double linkBannerRight(
  Size box, {
  required bool pause,
  required PadMode mode,
  double mm = phonePxPerMm,
  double buttonSize = 0.75,
}) {
  final shapes = _rightHandShapes(box, mode, mm, buttonSize);
  var right = cornerRect(box, pause: pause).left - _cornerClearPx;
  bool clear(double r) {
    final banner = ControlShape.rect(Rect.fromLTRB(stripLeftPx, cornerTopPx, r, cornerTopPx + linkBannerHeightPx));
    return shapes.every((s) => banner.distanceTo(s) >= _padClearPx);
  }

  while (right > stripLeftPx + _minWidthPx && !clear(right)) {
    right -= 1;
  }
  return right;
}

/// The right hand's touch areas: A, B, X and Y as four circles of 0.26 of the square, and the other controls right of
/// the middle, in the layout [mode] has on [box].
List<ControlShape> _rightHandShapes(Size box, PadMode mode, double mm, double buttonSize) {
  final middle = box.width / 2;
  if (mode == PadMode.sticks) {
    return [
      for (final control in stickLayoutClear(box, mm: mm, buttonSize: buttonSize).controls.values)
        if (control.center.dx >= middle) control,
    ];
  }
  final layout = padLayoutClear(box, mm: mm);
  final face = FaceGeometry.classic;
  return [
    for (final entry in layout.controls.entries)
      if (entry.key != 'A/B/X/Y' && entry.value.center.dx >= middle) entry.value,
    for (final center in face.centers.values)
      ControlShape.circle(
        Rect.fromCircle(
          center: layout.faceButtons.topLeft + center * layout.faceButtons.width,
          radius: face.touch * layout.faceButtons.width,
        ),
      ),
  ];
}

/// The amber bar: a red dot, the words with the count, and on a joined phone the Retry now button at its right end. A
/// host phone's has no button: its link is its own player's and comes back by itself.
class _Banner extends ConsumerWidget {
  const _Banner({required this.loss});

  final LinkLoss loss;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ToyLookScope.of(context);
    final style = look.type.button.copyWith(color: look.colors.ink);
    final shape = BorderRadius.circular(linkBannerHeightPx / 2);
    final words = loss.hosting ? linkLostHostWords : linkLostWords;
    return Container(
      key: const Key('linkBanner'),
      height: linkBannerHeightPx,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: look.colors.caution, borderRadius: shape),
      foregroundDecoration: BoxDecoration(
        borderRadius: shape,
        border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
      ),
      child: Row(
        children: [
          const SizedBox(width: ToySizes.space16),
          DecoratedBox(
            decoration: BoxDecoration(
              color: look.colors.bad,
              shape: BoxShape.circle,
              border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
            ),
            child: const SizedBox.square(dimension: 18),
          ),
          const SizedBox(width: ToySizes.space12),
          Expanded(
            child: Text(
              loss.attempt > 0 ? '$words (${loss.attempt})' : words,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
          if (!loss.hosting) _RetryNow(style: style),
        ],
      ),
    );
  }
}

/// The Retry now button: asks the client to try again now. It never connects anew, which would reset the attempt count
/// the banner shows.
class _RetryNow extends ConsumerWidget {
  const _RetryNow({required this.style});

  final TextStyle style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ToyLookScope.of(context);
    return GestureDetector(
      key: const Key('linkRetryNow'),
      behavior: HitTestBehavior.opaque,
      onTap: () => ref.read(connectionActionsProvider).retryNow(),
      child: Container(
        width: linkRetryWidthPx,
        height: linkBannerHeightPx,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: look.colors.paper,
          border: Border(
            left: BorderSide(color: look.colors.ink, width: look.sizes.outlineWidth),
          ),
        ),
        child: Text(linkRetryWord, maxLines: 1, style: style),
      ),
    );
  }
}
