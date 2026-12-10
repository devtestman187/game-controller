import 'package:connection/connection.dart';
import 'package:flutter/widgets.dart';
import 'package:toy_look/toy_look.dart';

import '../city/stop_controller.dart';
import '../text/shop_text.dart';
import 'gate_banner.dart';
import 'host_frame.dart';

/// The left column's width, in frame px, under which the banner's why line is cut to one row so the banner stays
/// short beside the countdown and the map.
const _wideLeftColumnPx = 900.0;

/// The logical widths between which a screen is a small TV (the 1280x800 class).
const _smallTvMinWidthLp = 1280.0;
const _smallTvMaxWidthLp = 1600.0;

/// The gate banner: who picks and why while the pick is open, the rival's name once the gate is placed (the build),
/// else null. The caller leaves it out at the reveal. [wrapWhy] lets the why line wrap instead of ending in an ellipsis.
Widget? stopBanner(
  StopController controller,
  Map<String, GamePlayer> players,
  String Function(String) nameOf,
  ToyColors colors, {
  bool wrapWhy = false,
}) {
  final picker = controller.gatePicker;
  final target = controller.gateTarget;
  final Widget Function(int? maxWhyLines) banner;
  if (picker != null) {
    banner = (maxWhyLines) => GateBanner(
      key: const Key('gateBanner'),
      headline: ShopText.gatePickBanner(nameOf(picker)),
      why: ShopText.gateWhy(nameOf(picker), controller.roundNumber),
      dotColor: stopPickerColor(players[picker], colors),
      maxWhyLines: maxWhyLines,
    );
  } else if (target != null) {
    banner = (_) => GateBanner(key: const Key('gateBanner'), headline: ShopText.gatePlaced(nameOf(target)));
  } else {
    return null;
  }
  // The room the banner gets is what it is cut to, so the why line is one row where that is narrow. With [wrapWhy] (the
  // host phone's banner, a narrow box on the map) the why line wraps to as many rows as it needs and is never cut.
  return LayoutBuilder(
    builder: (context, constraints) {
      final cutToOne = !wrapWhy && constraints.maxWidth < _wideLeftColumnPx && !_isSmallTv(context);
      return banner(cutToOne ? 1 : null);
    },
  );
}

/// Whether the screen is a small TV (1280 to 1599 logical px wide): its banner box is wide enough at the TV floor for
/// the words to wrap to two rows, so they are never cut to one.
bool _isSmallTv(BuildContext context) {
  final info = HostFrameInfo.maybeOf(context);
  if (info == null) return false;
  final widthLp = info.frame.width * info.scale;
  return widthLp >= _smallTvMinWidthLp && widthLp < _smallTvMaxWidthLp;
}

/// The picker's badge color: their chosen character's, else the palette color of their number (0 when [player] is
/// not on the roster), the same expression the badge paints.
Color stopPickerColor(GamePlayer? player, ToyColors colors) {
  final number = player?.number ?? 0;
  final chosen = player?.character;
  final character = chosen == null ? null : ToyCharacter.of(chosen, number);
  return character?.colourIn(colors) ?? colors.player(number);
}
