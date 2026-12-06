import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:protocol/protocol.dart' show ControllerButton;

import '../host/hosting.dart';
import '../layout_corner.dart';
import '../providers.dart';

/// Whether the floating Pause shows: over a game, and only if the game does not hide Start (the rule the bar's Start
/// button had). A host phone shows it while its own round runs; "Show on this device" has no pad, so none. A phone that
/// only watches, the menus and the picker hide it, so nobody can pause the TV for everyone from a menu.
final pauseShownProvider = Provider<bool>((ref) {
  if (ref.watch(gameLayoutProvider).hidden.contains(ControllerButton.start)) return false;
  final host = ref.watch(hostingProvider);
  if (host == null || !host.live) return ref.watch(showsGameProvider);
  if (!host.playsHere) return false;
  // The round's phase is a notifier in a provider: follow it by hand, as the pad's own signal does.
  final phase = ref.watch(party.roundPhaseProvider);
  void changed() => ref.invalidateSelf();
  phase.addListener(changed);
  ref.onDispose(() => phase.removeListener(changed));
  return phase.value != party.RoundPhase.none;
});

/// The floating group's room (topbar1): the corner Pause and the dots take, so frames, the choice list, the opening and
/// the game's HUD keep out of that corner only, not a strip across the screen.
@immutable
class CornerInsets {
  const CornerInsets({required this.pause});

  /// Pause shows beside the dots.
  final bool pause;

  /// The group's width: both buttons, or the dots alone.
  double get width => pause ? cornerGroupWidthPx : cornerButtonPx;

  /// The group's top: 4 px down.
  double get top => cornerTopPx;

  /// The group's height.
  double get height => cornerButtonPx;

  /// The group's bottom edge from the top of the screen.
  double get bottom => cornerTopPx + cornerButtonPx;

  /// How far the group's left edge is from the right edge of the screen: the room a header's right end leaves.
  double get fromRight => cornerRightPx + width;

  /// The group's rectangle in a screen of [box].
  Rect rectIn(Size box) => cornerRect(box, pause: pause);

  @override
  bool operator ==(Object other) => other is CornerInsets && other.pause == pause;

  @override
  int get hashCode => pause.hashCode;
}

final cornerInsetsProvider = Provider<CornerInsets>((ref) => CornerInsets(pause: ref.watch(pauseShownProvider)));
