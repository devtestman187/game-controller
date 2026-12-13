import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart' show HostFrameInfo, PhoneText, ToyLookScope, ToySizes;

import '../gyro.dart';
import '../providers.dart';
import 'bar_modes.dart' show canPickMode, pickPadMode;

/// [dp] device pixels in the host's frame, which draws at a scale: the menu is a thumb-sized target on the phone, so its
/// sizes are device pixels, not frame pixels.
double menuPx(BuildContext context, double dp) => dp / (HostFrameInfo.maybeOf(context)?.scale ?? 1);

/// The height of every button in the host menu, in device pixels: a thumb-sized target.
const menuButtonHeightPx = 48.0;

/// A bordered button of the menu's right column (maphome-mockups P1m): its [label] and, for a screen it opens, a chevron.
class MenuButton extends StatelessWidget {
  const MenuButton({super.key, required this.label, required this.onTap, this.hasChevron = false});

  final String label;
  final VoidCallback onTap;
  final bool hasChevron;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: menuPx(context, 6)),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: menuPx(context, menuButtonHeightPx),
          padding: const EdgeInsets.symmetric(horizontal: ToySizes.space8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(ToySizes.cardCorner),
            border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: look.type.button.copyWith(fontSize: menuPx(context, 16), color: look.colors.ink),
                ),
              ),
              if (hasChevron) Icon(Icons.chevron_right, size: menuPx(context, 22), color: look.colors.ink),
            ],
          ),
        ),
      ),
    );
  }
}

/// The red filled button at the foot of the left column: white text on a deep red.
class MenuRedButton extends StatelessWidget {
  const MenuRedButton({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: menuPx(context, menuButtonHeightPx),
        decoration: BoxDecoration(
          color: Color.lerp(look.colors.bad, Colors.black, 0.4),
          borderRadius: BorderRadius.circular(ToySizes.cardCorner),
          border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
        ),
        child: Center(
          child: Text(
            label,
            style: look.type.button.copyWith(fontSize: menuPx(context, 17), color: Colors.white),
          ),
        ),
      ),
    );
  }
}

/// The controller mode as one bordered control of three segments, the one in use filled: the same three modes, the same
/// ones disabled and the same switch the top bar makes (it calls [canPickMode] and [pickPadMode]).
class MenuModeControl extends ConsumerWidget {
  const MenuModeControl({super.key, this.keyPrefix = 'hostMenuMode'});

  /// The keys of the three segments are `<keyPrefix>-<mode>`.
  final String keyPrefix;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ToyLookScope.of(context);
    final gyro = ref.watch(gyroProvider);
    final game = ref.watch(gameLayoutProvider);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(ToySizes.cardCorner),
        border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(ToySizes.cardCorner),
        child: Row(
          children: [
            for (final (i, mode) in [
              for (final m in PadMode.values)
                if (m != PadMode.halves || game.modes.contains(m.name)) m,
            ].indexed) ...[
              if (i > 0)
                ColoredBox(
                  color: look.colors.ink,
                  child: SizedBox(width: look.sizes.outlineWidth, height: menuPx(context, menuButtonHeightPx)),
                ),
              Expanded(
                child: Opacity(
                  opacity: canPickMode(mode, game, gyro) ? 1 : 0.45,
                  child: Semantics(
                    button: true,
                    selected: gyro.mode == mode,
                    child: GestureDetector(
                      key: Key('$keyPrefix-${mode.name}'),
                      behavior: HitTestBehavior.opaque,
                      onTap: canPickMode(mode, game, gyro) ? () => pickPadMode(context, ref, mode) : null,
                      child: ColoredBox(
                        color: gyro.mode == mode ? look.colors.caution : Colors.transparent,
                        child: SizedBox(
                          height: menuPx(context, menuButtonHeightPx),
                          child: Center(
                            child: Text(
                              PhoneText.modeName(mode.name),
                              maxLines: 1,
                              style: look.type.button.copyWith(fontSize: menuPx(context, 15), color: look.colors.ink),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The small pointer on the card's top edge, up to the dots button: paper with an ink edge on its two slanted sides.
class MenuPointer extends StatelessWidget {
  const MenuPointer({super.key});

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return CustomPaint(
      size: Size(menuPx(context, 18), menuPx(context, 9)),
      painter: _PointerPainter(paper: look.colors.paper, ink: look.colors.ink, width: look.sizes.outlineWidth),
    );
  }
}

class _PointerPainter extends CustomPainter {
  _PointerPainter({required this.paper, required this.ink, required this.width});

  final Color paper;
  final Color ink;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final tip = Offset(size.width / 2, 0);
    final fill = Path()
      ..moveTo(0, size.height + width)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(size.width, size.height + width)
      ..close();
    canvas.drawPath(fill, Paint()..color = paper);
    final edge = Path()
      ..moveTo(0, size.height)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(size.width, size.height);
    canvas.drawPath(
      edge,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_PointerPainter old) => old.paper != paper || old.ink != ink || old.width != width;
}
