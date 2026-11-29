import 'package:flutter/material.dart';
import 'package:toy_look/toy_look.dart';

import '../text/night_text.dart';
import 'host_button.dart';
import 'night_footer_buttons.dart';

/// The scoreboard's footer text when the night picks the next game: `Next: game, why`.
class NightNextText extends StatelessWidget {
  const NightNextText({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return Text(
      text,
      key: const Key('nightNextText'),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.end,
      style: look.type.body.copyWith(color: look.colors.ink),
    );
  }
}

/// The scoreboard's one button when the night picks the next game: it starts that game now instead of waiting.
class NightStartNowButton extends StatelessWidget {
  const NightStartNowButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: nightFooterButtonWidthFor(context, NightText.startNow),
    child: HostButton(
      key: const Key('nightStartNow'),
      label: NightText.startNow,
      icon: Icons.play_arrow,
      autofocus: true,
      onPressed: onPressed,
    ),
  );
}
