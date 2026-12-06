import 'package:flutter/widgets.dart';

import '../city/art/city_grid.dart';
import 'device_pixels.dart';
import 'host_frame.dart';
import 'map_home_header.dart';
import 'map_shop/map_shop_body.dart' show railWidthPx;

/// Where Thumby's corner box stands on the stage, in stage units (picture T3): the lower left, 704 wide and 152 high. On a
/// 16:9 frame this is Thumby's whole room; the empty [ThumbySlot] holds it until his art arrives.
const mapHomeThumbyCorner = Rect.fromLTWH(96, 874, 704, 152);

/// The room round a seat's rail, in frame px.
const _railMarginPx = 8.0;
const _railSlotPx = railWidthPx + 2 * _railMarginPx;

/// The map home's room for Thumby (map-home B7). The map home is full-bleed, so it gives back what the frame reserves for
/// him (DESIGN section 3): the right pad [HostFrameInfo.extraW] when he has the side column, the bottom pad
/// [HostFrameInfo.extraH] when he has the strip, and the corner box on a 16:9 frame. The pads shrink the whole stage, so
/// the map, the lines, the header and the timer all keep out of them. The slot is empty (M17 draws him later) and
/// takes no room itself.
class MapHomeThumbyRoom extends StatelessWidget {
  /// Puts [child], the stage, in the room Thumby leaves it.
  const MapHomeThumbyRoom({super.key, required this.child, this.rail});

  /// The map home stage.
  final Widget child;

  /// The shop rail of a player at this screen, drawn at the right edge of the room with the stage left of it, or null.
  final Widget? rail;

  @override
  Widget build(BuildContext context) {
    final info = HostFrameInfo.maybeOf(context);
    final spot = info?.thumbySpot;
    final padRight = spot == ThumbySpot.side ? info!.extraW : 0.0;
    final padBottom = spot == ThumbySpot.strip ? info!.extraH : 0.0;
    // The rail is as wide as a thumb needs: dp on a phone-sized screen (the frame is drawn smaller than the device there),
    // frame px on a TV, where the frame is drawn larger.
    final scale = info?.scale ?? 1.0;
    final isSmall = scale < 1.0;
    final k = isSmall ? 1 / scale : 1.0;
    final slotPx = rail == null ? 0.0 : _railSlotPx * k;
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: Padding(
            padding: EdgeInsets.only(right: padRight, bottom: padBottom),
            child: rail == null
                ? child
                : Stack(
                    children: [
                      Positioned.fill(
                        child: Padding(
                          padding: EdgeInsets.only(right: slotPx),
                          child: child,
                        ),
                      ),
                      Positioned(
                        top: _railMarginPx * k,
                        right: _railMarginPx * k,
                        bottom: _railMarginPx * k,
                        width: railWidthPx * k,
                        child: isSmall ? DevicePixels(child: rail!) : rail!,
                      ),
                    ],
                  ),
          ),
        ),
        switch (spot) {
          ThumbySpot.side => Positioned(right: 0, top: 0, bottom: 0, width: padRight, child: _slot()),
          ThumbySpot.strip => Positioned(left: 0, right: 0, bottom: 0, height: padBottom, child: _slot()),
          // The corner (and a screen with no frame, which has no pads): the box at the stage's lower left.
          _ => Positioned.fill(
            child: Padding(
              padding: EdgeInsets.only(right: slotPx),
              child: LayoutBuilder(
                builder: (context, box) {
                  final rect = mapHomePlace(CityStage.fit(box.biggest), mapHomeThumbyCorner);
                  return Stack(
                    children: [Positioned(left: rect.left, top: rect.top, child: const ThumbySlot())],
                  );
                },
              ),
            ),
          ),
        },
      ],
    );
  }

  /// The empty slot at the start of its room, loose so it draws at its own (zero) size.
  Widget _slot() => const Align(alignment: Alignment.topLeft, child: ThumbySlot());
}
