import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart' as party;

import '../gyro.dart';
import '../layout_corner.dart';
import '../pill_layout.dart';
import '../providers.dart';
import 'map_shop_view.dart' show joinedMapProvider;
import 'status_pill.dart';

/// The status pill's room as an obstruction (topbar1 pill slice): a game's HUD keeps out of it as it keeps out of the
/// corner buttons, so the badge at the top center never sits over a readout. It is a rect only while the pill shows.
@immutable
class PillObstruction {
  const PillObstruction({required this.hasStatus, required this.mode, required this.mm, required this.buttonSize});

  /// The pill holds the game's status too, not the badge alone.
  final bool hasStatus;

  /// The pad mode, the density and the button size [pillMaxWidth] lays out the pill's room by.
  final PadMode mode;
  final double mm;
  final double buttonSize;

  /// The pill's rectangle in a screen of [box]: at the top center, the badge's width alone or, with a status, the most
  /// the pill may grow to.
  Rect rectIn(Size box) {
    final width = hasStatus ? pillMaxWidth(box, mode: mode, mm: mm, buttonSize: buttonSize) : pillBadgeOnlyPx;
    return Rect.fromLTWH((box.width - width) / 2, cornerTopPx, width, pillHeightPx);
  }

  @override
  bool operator ==(Object other) =>
      other is PillObstruction &&
      other.hasStatus == hasStatus &&
      other.mode == mode &&
      other.mm == mm &&
      other.buttonSize == buttonSize;

  @override
  int get hashCode => Object.hash(hasStatus, mode, mm, buttonSize);
}

/// The pill's obstruction, or null while the pill does not show: nothing in it, a map screen (its own rail) or a result
/// card over the screen (the floating corner draws nothing there either).
final pillObstructionProvider = Provider<PillObstruction?>((ref) {
  if (ref.watch(party.mapScreenProvider) || ref.watch(joinedMapProvider) != null) return null;
  if (ref.watch(viewResultProvider) != null) return null;
  final parts = ref.watch(pillPartsProvider);
  if (parts.isEmpty) return null;
  return PillObstruction(
    hasStatus: parts.status != null,
    mode: ref.watch(gyroProvider.select((g) => g.mode)),
    mm: ref.watch(pxPerMmProvider),
    buttonSize: ref.watch(stickSettingsProvider.select((s) => s.buttonSize)),
  );
});

/// [rects] with the pill's rect added in a screen of [box] while the pill shows ([pill] is not null).
List<Rect> withPill(List<Rect> rects, Size box, PillObstruction? pill) {
  if (pill == null || box.width <= 0 || box.height <= 0) return rects;
  return [...rects, pill.rectIn(box)];
}
