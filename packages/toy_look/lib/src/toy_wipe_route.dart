import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'toy_background.dart';
import 'toy_look_scope.dart';

/// How many stripes the wipe has, one per player color.
const _stripeCount = 6;

/// How far the stripes lean (radians), so they run diagonally across the screen.
const _lean = 0.35;

/// A page route that wipes to the new page with six diagonal stripes in the
/// player colors: in the first quarter second the stripes grow to cover the old
/// page, in the second they shrink away to show the new page. With
/// disable-animations on, the new page is shown as it is, with no stripes.
class ToyWipeRoute<T> extends PageRoute<T> {
  ToyWipeRoute({required this.builder, super.settings});

  /// Builds the page this route shows.
  final WidgetBuilder builder;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 500);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 500);

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) =>
      builder(context);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // Every page stands on its own sky, as with the fade route; the sky is
    // never faded. It stays hidden with the page until the stripes cover it.
    if (MediaQuery.disableAnimationsOf(context)) return ToyBackground(child: child);
    final colors = ToyLookScope.of(context).colors;
    final stripeColors = [for (var n = 1; n <= _stripeCount; n++) colors.player(n)];
    return AnimatedBuilder(
      animation: animation,
      child: ToyBackground(child: child),
      builder: (context, child) {
        final t = animation.value;
        // 0 to 1 while covering, then 1 back to 0 while revealing.
        final progress = t < 0.5 ? t / 0.5 : 1 - (t - 0.5) / 0.5;
        return Stack(
          fit: StackFit.passthrough,
          children: [
            Offstage(offstage: t < 0.5, child: child),
            if (progress > 0)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    key: const Key('toyWipeStripes'),
                    painter: _WipePainter(progress: progress, colors: stripeColors),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Paints the stripes at [progress] (0 none, 1 the screen fully covered).
class _WipePainter extends CustomPainter {
  _WipePainter({required this.progress, required this.colors});

  final double progress;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final reach = math.sqrt(size.width * size.width + size.height * size.height);
    final band = reach / _stripeCount;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-_lean);
    for (var i = 0; i < _stripeCount; i++) {
      // Each stripe starts a little after the one before, and all are whole at 1.
      final local = (progress * 1.5 - i * 0.1).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final rect = Rect.fromLTWH(-reach / 2, -reach / 2 + i * band, reach * local, band + 1);
      canvas.drawRect(rect, Paint()..color = colors[i]);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WipePainter old) => old.progress != progress || old.colors != colors;
}
