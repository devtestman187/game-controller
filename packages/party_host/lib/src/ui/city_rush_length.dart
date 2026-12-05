import 'package:flutter/material.dart';
import 'package:toy_look/toy_look.dart';

import '../text/night_text.dart';

/// The length of a City Rush night: a non-interactive pill that says the five games, since the length is no choice
/// (flow4a must-have 2). The start card's header shows it where a Quick night has its round chips, and the night
/// setup's "How long" row shows it in place of its chips.
class CityRushLength extends StatelessWidget {
  const CityRushLength({super.key});

  @override
  Widget build(BuildContext context) => ToyPill(
    key: const Key('nightCityRushLength'),
    label: NightText.cityRushGames,
    fill: ToyLookScope.of(context).colors.focus,
  );
}
