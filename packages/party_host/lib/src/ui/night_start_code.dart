import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:toy_look/toy_look.dart';

import '../providers.dart';
import '../text/host_text.dart';

/// The pairing code in the night's start card header (topbar1, picture S1): the paper pill the join screen's header has
/// ([JoinScreen]'s code chip), with the word and the four figures, so a player at the table can read what to type
/// before the night starts. It only says the code: a tap does nothing and it takes no focus. It follows the host's
/// state, so a new code from the menu shows at once.
class NightStartCode extends ConsumerWidget {
  const NightStartCode({super.key, this.scale = 1});

  /// How much larger than the start card's pill the code is drawn: its type, padding and gaps all grow by this.
  final double scale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ToyLookScope.of(context);
    final code = ref.watch(hostStateProvider.select((s) => s.host.pairingCode));
    final buttonType = look.type.button.copyWith(fontSize: look.type.button.fontSize! * scale);
    final bodyType = look.type.body.copyWith(fontSize: look.type.body.fontSize! * scale);
    final style = buttonType.copyWith(color: look.colors.ink, fontFeatures: const [FontFeature.tabularFigures()]);
    return ToyCard(
      key: const Key('nightStartCode'),
      padding: EdgeInsets.symmetric(horizontal: ToySizes.space8 * scale, vertical: ToySizes.space8 * scale),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(HostText.code, style: bodyType.copyWith(color: look.colors.inkSoft)),
          SizedBox(width: ToySizes.space8 * scale),
          // The look's face has no tabular figures (the feature above is only asked for), so its digits differ in width
          // and a random code made the pill up to 27 px wider or narrower. The figures stand in a box as wide as the
          // widest digit takes, so the pill is the same for every code and its clearance of the status pill is too.
          SizedBox(
            width: code.length * _widestDigit(context, style),
            child: Text(code, style: style, textAlign: TextAlign.center, maxLines: 1, softWrap: false),
          ),
        ],
      ),
    );
  }

  /// The width of the widest of the ten digits in [style], at the screen's text scale.
  static double _widestDigit(BuildContext context, TextStyle style) {
    final scaler = MediaQuery.textScalerOf(context);
    var widest = 0.0;
    for (var digit = 0; digit < 10; digit++) {
      final painter = TextPainter(
        text: TextSpan(text: '$digit', style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      widest = math.max(widest, painter.width);
      painter.dispose();
    }
    return widest;
  }
}
