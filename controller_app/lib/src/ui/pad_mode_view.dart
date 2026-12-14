import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:protocol/protocol.dart';

import '../layout.dart';
import '../layout_corner.dart';
import '../providers.dart';
import '../split_halves.dart';
import 'halves_mode_view.dart';
import 'pad_widgets.dart';
import 'tilt_view.dart';

/// D-pad, gyro and halves modes, laid out by [padLayout]: the D-pad (or the tilt
/// view) on the left, Select and Start in the middle, A/B/X/Y on the right.
class PadModeView extends ConsumerWidget {
  const PadModeView({super.key, this.gyro = false, this.halves = false});

  final bool gyro;

  /// The left thumb's area is the two big halves buttons, not a D-pad.
  final bool halves;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final input = ref.watch(padProvider);
    final mm = ref.watch(pxPerMmProvider);
    final showsGame = ref.watch(showsGameProvider);
    final hostedGameShown = ref.watch(gameShownProvider);
    final faceHidden = allFaceButtonsHidden(ref.watch(gameLayoutProvider.select((g) => g.hidden)));
    final text = Theme.of(context).textTheme;
    final splitOn = halves && ref.watch(splitHalvesProvider);
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = padLayoutClear(constraints.biggest, mm: mm);
        // A phone's landscape race, hosted or joined: one half at each edge of the screen, and no face square.
        final split = splitOn ? halvesSplitPads(constraints.biggest, mm: mm) : null;
        if (split != null) {
          return Stack(
            children: [
              Positioned.fromRect(rect: split.left, child: const HalvesModeView(only: -1)),
              Positioned.fromRect(rect: split.right, child: const HalvesModeView(only: 1)),
              Positioned.fromRect(
                rect: layout.select,
                child: SmallButton(button: ControllerButton.select, label: 'Select', size: layout.select.size),
              ),
              // A joined phone keeps its readout, in the free middle between the pads; the host phone's stays off.
              if (!hostedGameShown)
                Positioned(
                  left: layout.summary.left,
                  top: layout.summary.top,
                  width: layout.summary.width,
                  child: Text(
                    input.isNeutral ? 'Nothing pressed' : input.toString(),
                    key: const Key('inputSummary'),
                    style: text.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          );
        }
        return Stack(
          children: [
            if (halves)
              Positioned.fromRect(rect: layout.leftArea, child: const HalvesModeView())
            else if (gyro)
              Positioned.fromRect(
                rect: layout.leftArea,
                child: const Center(child: TiltView()),
              )
            else
              Positioned.fromRect(rect: layout.dpad, child: const DpadView()),
            Positioned.fromRect(
              rect: layout.select,
              child: SmallButton(button: ControllerButton.select, label: 'Select', size: layout.select.size),
            ),
            // Over a game, Start (Pause) is in the bar.
            if (!showsGame)
              Positioned.fromRect(
                rect: layout.start,
                child: SmallButton(button: ControllerButton.start, label: 'Start', size: layout.start.size),
              ),
            // Over the game this phone hosts the readout stays off, as the status pill does: the game is the picture.
            if (!hostedGameShown)
              Positioned(
                left: layout.summary.left,
                top: layout.summary.top,
                width: layout.summary.width,
                child: Text(
                  input.isNeutral ? 'Nothing pressed' : input.toString(),
                  key: const Key('inputSummary'),
                  style: text.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ),
            // All four buttons hidden: the square is not mounted, so it takes no touches.
            if (!faceHidden) Positioned.fromRect(rect: layout.faceButtons, child: const FaceButtonsView()),
          ],
        );
      },
    );
  }
}
