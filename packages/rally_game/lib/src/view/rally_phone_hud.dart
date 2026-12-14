/// The Wind-Up Rally phone's HUD in the follow view: the LAP pill, the place pill and the bolt pill top left with the
/// toasts under them, the mini-map top right. Everything slides past the app's readouts
/// ([ViewContext.hudRects]) like the TV's HUD does, and every size comes from the box's width with a
/// floor of 16 logical px for the text.
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:toy_look/toy_look.dart';

import '../sim/rally_view.dart';
import 'bolt_painter.dart';
import 'rally_camera.dart' show rallyFreeArea;
import 'rally_car_painter.dart' show RallyCarLook;
import 'rally_hud.dart' show RallyClearLayout;
import 'rally_minimap.dart';
import 'rally_toasts.dart';
import 'rally_viewer.dart' show rallyFallbackBody;

/// "1st", "2nd", "3rd", "4th", ... "11th", "12th", "13th", "21st".
String rallyOrdinal(int n) {
  final teen = n % 100 >= 11 && n % 100 <= 13;
  final suffix = teen
      ? 'th'
      : switch (n % 10) {
          1 => 'st',
          2 => 'nd',
          3 => 'rd',
          _ => 'th',
        };
  return '$n$suffix';
}

/// The phone HUD for the car [ownId] in [view]: [looks] gives each car's dot its color, [toasts] are
/// the news under the pills.
class RallyPhoneHud extends StatelessWidget {
  const RallyPhoneHud({
    super.key,
    required this.view,
    required this.ownId,
    required this.looks,
    this.toasts = const [],
    this.hudRects = const [],
    this.padRects = const [],
  });

  final RallyView view;
  final String ownId;
  final Map<String, RallyCarLook> looks;
  final List<RallyToast> toasts;
  final List<Rect> hudRects;

  /// The app's pads: with [hudRects] they bound the free area the HUD lives in (the camera's own).
  final List<Rect> padRects;

  /// Text size as a share of the box width, and its floor in logical px.
  static const _fontShare = 0.05;
  static const _fontFloor = 16.0;

  /// The mini-map's side as a share of the box width, and its floor in logical px.
  static const _mapShare = 0.26;
  static const _mapFloor = 72.0;

  /// The landscape column's text: a share of the column's height, floor 24 px of the 540 px design box (16 logical px
  /// on the smallest phone).
  static const _columnFontShare = 0.055;
  static const _columnFontFloor = 24.0;

  /// The drift bar's height as a share of the column's text size: 0.7 of the 24 px floor is 16.8 px of the design box, which
  /// is over 10 logical px on the smallest phone.
  static const _driftBarShare = 0.7;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final own = view.cars.where((c) => c.id == ownId).firstOrNull;
    if (own == null) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final font = math.max(_fontFloor, w * _fontShare);
        final pad = math.max(8.0, w * 0.02);
        final lap = math.min(own.lap + 1, view.laps);
        // Landscape: the pads leave only the column between them, and the HUD lives in it.
        final free = rallyFreeArea(box.biggest, padRects, hudRects);
        if (free.width < w - 1) return _column(look, free, own, lap);
        return Stack(
          children: [
            Positioned.fill(
              child: CustomSingleChildLayout(
                delegate: RallyClearLayout(
                  horizontal: -1,
                  sideInset: pad,
                  edgeInset: pad,
                  gap: pad,
                  hudRects: hudRects,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: pad,
                      runSpacing: pad * 0.5,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _pill(look, font, 'LAP $lap/${view.laps}', const ValueKey('phone-lap'), look.colors.paper),
                        _pill(
                          look,
                          font,
                          '${rallyOrdinal(own.place)} of ${view.cars.length}',
                          const ValueKey('phone-place'),
                          CityPalette.gold,
                        ),
                        _boltPill(look, font, own.bolts),
                      ],
                    ),
                    for (var i = 0; i < toasts.length; i++)
                      Padding(
                        padding: EdgeInsets.only(top: pad * 0.5),
                        child: Opacity(
                          key: ValueKey('toast-$i'),
                          opacity: (toasts[i].ttl / 0.3).clamp(0.0, 1.0),
                          child: rallyToastPill(look, font, toasts[i], w * 0.6),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Positioned.fill(
              child: CustomSingleChildLayout(
                delegate: RallyClearLayout(
                  horizontal: 1,
                  sideInset: pad,
                  edgeInset: pad,
                  gap: pad,
                  hudRects: hudRects,
                  width: math.max(_mapFloor, w * _mapShare),
                ),
                child: _map(look, math.max(_mapFloor, w * _mapShare)),
              ),
            ),
          ],
        );
      },
    );
  }

  /// The landscape HUD, inside the [free] area (everything right of the left pad, under the top bar): the pills, the drift
  /// bar and the toasts stacked at its top left, the mini-map in its top right corner. Nothing leaves the area, so nothing
  /// covers a pad or the top bar.
  Widget _column(ToyLook look, Rect free, RallyCarView own, int lap) {
    final font = math.max(_columnFontFloor, free.height * _columnFontShare);
    final pad = math.max(8.0, math.min(free.width, free.height) * 0.04);
    final inner = math.max(0.0, free.width - 2 * pad);
    final side = math.min(inner, math.max(_mapFloor, math.min(free.width * 0.25, free.height * 0.4)));
    // The left stack stops short of the map, so the two never meet.
    final stack = math.max(0.0, inner - side - pad);
    return Stack(
      children: [
        Positioned.fromRect(
          rect: free,
          child: Stack(
            children: [
              Positioned(
                left: pad,
                top: pad,
                width: stack,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _pill(look, font, 'LAP $lap/${view.laps}', const ValueKey('phone-lap'), look.colors.paper),
                    SizedBox(height: pad * 0.5),
                    _pill(
                      look,
                      font,
                      '${rallyOrdinal(own.place)} of ${view.cars.length}',
                      const ValueKey('phone-place'),
                      CityPalette.gold,
                    ),
                    SizedBox(height: pad * 0.5),
                    _boltPill(look, font, own.bolts),
                    SizedBox(height: pad * 0.5),
                    _driftBar(look, font * _driftBarShare, stack, own.driftCharge),
                    for (var i = 0; i < toasts.length; i++)
                      Padding(
                        padding: EdgeInsets.only(top: pad * 0.5),
                        child: Opacity(
                          key: ValueKey('toast-$i'),
                          opacity: (toasts[i].ttl / 0.3).clamp(0.0, 1.0),
                          child: rallyToastPill(look, font, toasts[i], stack),
                        ),
                      ),
                  ],
                ),
              ),
              Positioned(right: pad, top: pad, width: side, height: side, child: _map(look, side)),
            ],
          ),
        ),
      ],
    );
  }

  /// The drift charge as a bar the width of the column: empty at 0, full at 1.
  Widget _driftBar(ToyLook look, double height, double width, double charge) {
    final ink = look.colors.ink;
    final radius = BorderRadius.circular(height / 2);
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        key: const ValueKey('statusProgress'),
        decoration: BoxDecoration(
          color: look.colors.paper,
          borderRadius: radius,
          border: Border.all(color: ink, width: look.sizes.outlineWidth),
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: charge.clamp(0.0, 1.0),
              heightFactor: 1,
              // A green darkened toward the ink: the plain good green is only 2:1 on the paper track, this is over 3:1.
              child: ColoredBox(color: Color.lerp(look.colors.good, ink, 0.45)!),
            ),
          ),
        ),
      ),
    );
  }

  Widget _map(ToyLook look, double side) {
    final dots = <RallyMiniDot>[
      for (final car in view.cars)
        (tile: Offset(car.x, car.y), color: looks[car.id]?.body ?? rallyFallbackBody, own: car.id == ownId),
    ];
    return SizedBox(
      key: const ValueKey('phone-minimap'),
      width: side,
      height: side,
      child: RallyMiniMap(track: view.track, dots: dots, side: side, ink: look.colors.ink, paper: look.colors.paper),
    );
  }

  /// The bolt pill: the painted bolt in the pill's ink, then the car's [bolts] in the other pills' text. The pill is paper
  /// like the LAP pill and carries `phone-bolts-pill`, the bolt `phone-bolt`, the count `phone-bolts`.
  Widget _boltPill(ToyLook look, double font, int bolts) {
    final ink = look.colors.ink;
    return Container(
      key: const ValueKey('phone-bolts-pill'),
      padding: EdgeInsets.symmetric(horizontal: font * 0.4, vertical: font * 0.3),
      decoration: BoxDecoration(
        color: look.colors.paper,
        borderRadius: BorderRadius.circular(font * 2),
        border: Border.all(color: ink, width: look.sizes.outlineWidth),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            key: const ValueKey('phone-bolt'),
            width: font * statusBoltWidthShare / 0.75,
            height: font,
            child: CustomPaint(painter: StatusBoltPainter(ink)),
          ),
          SizedBox(width: font * 0.2),
          Text(
            '$bolts',
            key: const ValueKey('phone-bolts'),
            style: look.type.button.copyWith(fontSize: font, color: ink),
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  /// A pill with an ink edge and ink text on [fill], one line. The pill carries `<key>-pill`.
  Widget _pill(ToyLook look, double font, String text, ValueKey<String> key, Color fill) {
    final ink = look.colors.ink;
    return Container(
      key: ValueKey('${key.value}-pill'),
      padding: EdgeInsets.symmetric(horizontal: font * 0.6, vertical: font * 0.3),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(font * 2),
        border: Border.all(color: ink, width: look.sizes.outlineWidth),
      ),
      child: Text(
        text,
        key: key,
        style: look.type.button.copyWith(fontSize: font, color: ink),
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
