import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:toy_look/toy_look.dart';

import '../city/art/city_grid.dart';

/// The lock count's pill at the lower right of a stop with four players or fewer (T1a): "2 of 4 locked in", on [stage].
class MapHomeLockedPill extends StatelessWidget {
  /// Creates the pill; [fontPx] is the text's size in logical px.
  const MapHomeLockedPill({super.key, required this.stage, required this.text, required this.fontPx});

  /// The stage the pill is placed on.
  final CityStage stage;

  /// The count in words.
  final String text;

  /// The text's size in logical px.
  final double fontPx;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: CityPalette.paper,
      border: Border.all(color: CityPalette.ink, width: math.max(4 * stage.unit, 1)),
      borderRadius: BorderRadius.circular(40 * stage.unit),
      boxShadow: [BoxShadow(color: CityPalette.shadow, offset: Offset(0, 4 * stage.unit))],
    ),
    child: Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          key: const Key('mapHomeLocked'),
          maxLines: 1,
          style: ToyType.frame.button.copyWith(
            color: CityPalette.ink,
            fontSize: fontPx,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    ),
  );
}
