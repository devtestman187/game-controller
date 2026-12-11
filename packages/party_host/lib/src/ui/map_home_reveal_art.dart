import 'package:flutter/material.dart';
import 'package:toy_look/toy_look.dart';

import '../city/art/city_grid.dart';
import 'city_sentence.dart';
import 'map_home_header.dart';

/// A sticker pill with one line of text, scaled down to fit; [dot] puts a colored dot before the words. The reveal's
/// "+1 tile" and gate result use it; [pillKey] is on the pill's box.
class MapHomeRevealPill extends StatelessWidget {
  /// Creates the pill on [stage], filled with [color].
  const MapHomeRevealPill({
    super.key,
    required this.stage,
    required this.color,
    required this.fontPx,
    this.text,
    this.parts,
    this.faceSize,
    this.pillKey,
    this.dot,
    this.wraps = false,
  }) : assert((text == null) != (parts == null), 'give the words or the sentence parts, not both');

  /// The sentence instead of [text]: words with each name as a face.
  final List<SentencePart>? parts;

  /// The faces' side in logical px, for [parts].
  final double? faceSize;

  /// Whether the words may take two lines at their size and the pill's width (a phone, where one line would have to
  /// shrink under the floor); else they stay on one line and shrink to the pill.
  final bool wraps;

  /// The stage the pill is drawn on.
  final CityStage stage;

  /// The pill's fill.
  final Color color;

  /// The text's size in logical px.
  final double fontPx;

  /// The words.
  final String? text;

  /// The key of the pill's box.
  final Key? pillKey;

  /// The color of a dot before the words, or null for none.
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    final words = parts ?? [SentencePart.words(text!)];
    final dotIcon = dot == null ? null : Icon(Icons.circle, size: fontPx * 0.6, color: dot);
    return DecoratedBox(
      key: pillKey,
      decoration: mapHomeSticker(stage, color, 28),
      child: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: wraps ? fontPx * 0.5 : 14 * stage.unit),
          child: wraps
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (dotIcon != null) ...[dotIcon, SizedBox(width: fontPx * 0.4)],
                    Flexible(
                      child: CitySentence(
                        parts: words,
                        style: mapHomeStyle(fontPx),
                        faceSize: faceSize,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                )
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (dotIcon != null) ...[dotIcon, SizedBox(width: 8 * stage.unit)],
                      CitySentence(
                        parts: words,
                        style: mapHomeStyle(fontPx),
                        faceSize: faceSize,
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

/// A tile's diamond, stroked in [color] to fill its box.
class MapHomeDiamondPainter extends CustomPainter {
  /// Creates the painter: a [width] px stroke in [color].
  const MapHomeDiamondPainter({required this.color, required this.width});

  /// The stroke's color.
  final Color color;

  /// The stroke's width.
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width, size.height / 2)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(0, size.height / 2)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(MapHomeDiamondPainter old) => old.color != color || old.width != width;
}

/// The thin ink lines from each pill to what it names.
class MapHomeLeaderPainter extends CustomPainter {
  /// Creates the painter: a [width] px line for each (from, to) of [lines].
  const MapHomeLeaderPainter(this.lines, {required this.width});

  /// The lines, from the pill to its target.
  final List<(Offset, Offset)> lines;

  /// The lines' width.
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..color = CityPalette.ink;
    for (final (from, to) in lines) {
      canvas.drawLine(from, to, paint);
    }
  }

  @override
  bool shouldRepaint(MapHomeLeaderPainter old) => true;
}
