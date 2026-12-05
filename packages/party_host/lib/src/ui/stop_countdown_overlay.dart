import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:toy_look/toy_look.dart';

import '../text/shop_text.dart';

/// The digit's ink height as a share of the stop view's body height (`body.maxHeight` of its layout). One share
/// gives the digit heights of the pictures (countdown-mockups round 2, "Measured": 137 px at 960x540, 100 at 852x393,
/// 87 at 640x360, about 25 % of the frame height) at all three frames; countdown_render_test.dart measures them.
const stopCountdownBodyShare = 0.343;

/// The ink height of a Fredoka 700 digit over its font size, measured on the real font by countdown_render_test.dart.
const stopCountdownInkRatio = 0.7125;

/// The block (label, gap, digit) is held to this share of the panel's height and to [_maxWidthShare] of its width.
const _maxHeightShare = 0.85;
const _maxWidthShare = 0.9;

// The picture's own proportions, all as shares of the digit's ink height.
const _labelShare = 0.21;
const _gapShare = 0.07;
const _digitOutlineShare = 0.083;

/// The label's outline width as a share of the label's font size.
const _labelOutlineShare = 0.2;

/// The label's paper color in the pictures: the cream of #FFF6E0, a shade off the city palette's paper.
const _labelColor = Color(0xFFFFF6E0);

/// The glow behind the text in the pictures: #0E0926 at 62 % in the middle, 50 % at 0.55 of the radius, 0 at the edge.
const _glowRgb = Color(0xFF0E0926);
const _glowCenterAlpha = 0.62;
const _glowMidAlpha = 0.5;
const _glowMidStop = 0.55;

// The glow ellipse's radii: half the block plus a share of the digit's ink height.
const _glowRxDigitShare = 0.55;
const _glowRyDigitShare = 0.4;

/// A measuring size for the text, in px: text lays out in proportion to its size.
const _measurePx = 100.0;

/// The "Building in" count on the map panel: the label over the number, in Fredoka with an ink outline, on a soft dark
/// glow, centered on the panel it is laid out in. Mount it over the map in a [ClipRect] and an [IgnorePointer]; it is
/// drawn last, and the glow stays inside the panel.
///
/// The digit's ink is [stopCountdownBodyShare] of [bodyPx], held so the whole block takes at most 85 % of the panel's
/// height and 90 % of its width. The text ignores the system's text scale.
class StopCountdownOverlay extends StatelessWidget {
  /// Creates the overlay of [seconds], sized from [bodyPx], the height of the stop view's body.
  const StopCountdownOverlay({super.key, required this.seconds, required this.bodyPx});

  /// The number shown.
  final int seconds;

  /// The height of the body the stop view lays out in, in px.
  final double bodyPx;

  @override
  Widget build(BuildContext context) {
    final type = ToyType.frame.title;
    final digitStyle = type.copyWith(fontWeight: FontWeight.w700, fontVariations: const [FontVariation('wght', 700)]);
    return MediaQuery.withNoTextScaling(
      child: Semantics(
        liveRegion: true,
        label: '${ShopText.buildingIn} $seconds',
        excludeSemantics: true,
        child: LayoutBuilder(
          builder: (context, panel) {
            final m = _Metrics.of(seconds, type, digitStyle);
            // The ink height, held so the block fits the panel.
            final ink = math.min(
              stopCountdownBodyShare * bodyPx,
              math.min(
                _maxHeightShare * panel.maxHeight / m.blockHeightPerInk,
                _maxWidthShare * panel.maxWidth / m.blockWidthPerInk,
              ),
            );
            return _paint(m, ink, type, digitStyle);
          },
        ),
      ),
    );
  }

  Widget _paint(_Metrics m, double ink, TextStyle type, TextStyle digitStyle) {
    final labelPx = _labelShare * ink;
    final gap = _gapShare * ink;
    final width = m.blockWidthPerInk * ink;
    final height = m.blockHeightPerInk * ink;
    final digitPx = ink / stopCountdownInkRatio;
    return Stack(
      fit: StackFit.expand,
      children: [
        CustomPaint(
          key: const Key('stopCountdownGlow'),
          painter: _GlowPainter(blockWidth: width, blockHeight: height, ink: ink),
        ),
        Center(
          child: SizedBox(
            key: const Key('stopCountdownBlock'),
            width: width,
            height: height,
            child: Column(
              children: [
                SizedBox(
                  key: const Key('stopCountdownLabel'),
                  width: width,
                  height: labelPx,
                  child: _outlined(
                    ShopText.buildingIn,
                    type.copyWith(fontSize: labelPx, height: 1),
                    _labelColor,
                    labelPx * _labelOutlineShare,
                  ),
                ),
                SizedBox(height: gap),
                SizedBox(
                  key: const Key('stopCountdownNumber'),
                  width: width,
                  height: ink,
                  child: OverflowBox(
                    alignment: Alignment.topCenter,
                    maxHeight: double.infinity,
                    child: Transform.translate(
                      offset: Offset(0, -m.baselinePerInk * ink + ink),
                      child: _outlined(
                        '$seconds',
                        digitStyle.copyWith(fontSize: digitPx, height: 1),
                        CityPalette.gold,
                        _digitOutlineShare * ink,
                        textKey: const Key('stopCountdownDigit'),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// [text] in [style] and [fill], with an ink outline [width] wide painted under the fill.
  Widget _outlined(String text, TextStyle style, Color fill, double width, {Key? textKey}) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Text(
          text,
          softWrap: false,
          style: style.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = width
              ..strokeJoin = StrokeJoin.round
              ..color = CityPalette.ink,
          ),
        ),
        Text(
          text,
          key: textKey,
          softWrap: false,
          style: style.copyWith(color: fill),
        ),
      ],
    );
  }
}

/// The text's sizes per px of the digit's ink height, measured once on the real font at [_measurePx].
final class _Metrics {
  const _Metrics({required this.blockWidthPerInk, required this.blockHeightPerInk, required this.baselinePerInk});

  /// The block's width, outline included, per px of ink.
  final double blockWidthPerInk;

  /// The block's height (label, gap, digit's ink) per px of ink.
  final double blockHeightPerInk;

  /// The distance from the top of the digit's line to its baseline, per px of ink.
  final double baselinePerInk;

  static _Metrics of(int seconds, TextStyle label, TextStyle digit) {
    const ink = _measurePx;
    final labelPainter = TextPainter(
      text: TextSpan(
        text: ShopText.buildingIn,
        style: label.copyWith(fontSize: _labelShare * ink, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final digitPainter = TextPainter(
      text: TextSpan(
        text: '$seconds',
        style: digit.copyWith(fontSize: ink / stopCountdownInkRatio, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final labelWidth = labelPainter.width + _labelOutlineShare * _labelShare * ink;
    final digitWidth = digitPainter.width + _digitOutlineShare * ink;
    final baseline = digitPainter.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    labelPainter.dispose();
    digitPainter.dispose();
    return _Metrics(
      blockWidthPerInk: math.max(labelWidth, digitWidth) / ink,
      blockHeightPerInk: (_labelShare + _gapShare) + 1,
      baselinePerInk: baseline / ink,
    );
  }
}

/// The soft dark ellipse behind the text, centered on the panel.
final class _GlowPainter extends CustomPainter {
  const _GlowPainter({required this.blockWidth, required this.blockHeight, required this.ink});

  final double blockWidth;
  final double blockHeight;
  final double ink;

  @override
  void paint(Canvas canvas, Size size) {
    final rx = 0.5 * blockWidth + _glowRxDigitShare * ink;
    final ry = 0.5 * blockHeight + _glowRyDigitShare * ink;
    // A unit circle stretched to the ellipse, so the gradient's stops follow it.
    final shader = RadialGradient(
      colors: [
        _glowRgb.withValues(alpha: _glowCenterAlpha),
        _glowRgb.withValues(alpha: _glowMidAlpha),
        _glowRgb.withValues(alpha: 0),
      ],
      stops: const [0, _glowMidStop, 1],
    ).createShader(Rect.fromCircle(center: Offset.zero, radius: 1));
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(rx, ry)
      ..drawCircle(Offset.zero, 1, Paint()..shader = shader)
      ..restore();
  }

  @override
  bool shouldRepaint(_GlowPainter old) =>
      old.blockWidth != blockWidth || old.blockHeight != blockHeight || old.ink != ink;
}
