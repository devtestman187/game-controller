/// Where a joined phone's camera stands (opening1b): zoomed on the player's own road, or on the whole city. Pure geometry
/// on dart:ui; the map view takes the answer as its camera.
library;

import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import 'city_grid.dart';
import 'city_overlay_painter.dart' show cityTokenHeadUnits;

/// The least a token's head may be across on a phone, in px (the view's own floor).
const _minHeadDiameterPx = 24.0;

/// How far a token's box keeps from a button and from the edge of the free part of the screen, in px.
const _clearPx = 8.0;

/// The whole city sits this share of the screen's height below the middle, which leaves room for the top district's
/// roofs under the name pill and for the bottom district's.
const _wholeDropShare = 0.03;

/// The camera on the whole city: [tileWidth] px tiles with the board's middle in the middle of [visible].
CityCamera cityWholeCamera({required Size size, required Rect visible, required double tileWidth}) => CityCamera(
  tileWidth: tileWidth,
  focus: cityCellCentreUnits((gx: 6, gy: 6)),
  at: Offset(visible.center.dx, visible.center.dy + size.height * _wholeDropShare),
  visible: visible,
);

/// The camera on road [roadId]: [tileWidth] px tiles with the road, from its first tile to the Plaza, in the middle of
/// [visible], moved if the token on tile [tokenIndex] would stand under one of [keepClear] (the name pill and the button)
/// or outside [visible].
CityCamera cityRoadCamera({
  required Size size,
  required Rect visible,
  required String roadId,
  required int tokenIndex,
  required double tileWidth,
  List<Rect> keepClear = const [],
}) {
  final cells = cityRoadCells[roadId]!;
  final first = cityCellCentreUnits(cells.first);
  final last = cityCellCentreUnits(cells.last);
  final focus = (first + last) / 2;
  final unit = tileWidth / cityTileUnits;
  final token = cityCellCentreUnits(cells[tokenIndex.clamp(0, cells.length - 1)]);
  final radius = math.max(cityTokenHeadUnits * unit, _minHeadDiameterPx / 2);
  var at = visible.center;
  Rect boxAt(Offset at) => Rect.fromCenter(
    center: at + (token - focus) * unit - Offset(0, radius * 1.1),
    width: radius * 2.4,
    height: radius * 3.4,
  );
  for (var pass = 0; pass < 4; pass++) {
    var box = boxAt(at);
    for (final block in keepClear) {
      if (!box.overlaps(block.inflate(_clearPx))) continue;
      final down = block.bottom + _clearPx - box.top;
      final right = block.right + _clearPx - box.left;
      // Down first; sideways when the token would then leave the free part of the screen.
      at += box.bottom + down <= visible.bottom - _clearPx ? Offset(0, down) : Offset(right, 0);
      box = boxAt(at);
    }
    final inner = visible.deflate(_clearPx);
    at += Offset(
      math.max(inner.left - box.left, math.min(0, inner.right - box.right)),
      math.max(inner.top - box.top, math.min(0, inner.bottom - box.bottom)),
    );
  }
  return CityCamera(tileWidth: tileWidth, focus: focus, at: at, visible: visible);
}
