/// The Wind-Up Rally phone's HUD in the follow view: one rounded race bar across the top of the free area (the LAP, the gold
/// place chip, the bolt with its count and the drift charge filling the rest of the row), the toasts under it, and the
/// mini-map top right under it. The free area is the camera's own ([rallyFreeArea]: between the app's pads and under its
/// readouts), so nothing covers a pad or a readout. The text sizes come from today's rules: a floor of 16 logical px in
/// portrait, a floor of 24 in the landscape column.
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:toy_look/toy_look.dart';

import '../sim/rally_view.dart';
import 'bolt_painter.dart';
import 'rally_camera.dart' show rallyFreeArea;
import 'rally_car_painter.dart' show RallyCarLook;
import 'rally_hud_look.dart';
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
/// the news under the race bar.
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

  /// Text size as a share of the box width, and its floor in logical px (the portrait rule).
  static const _fontShare = 0.05;
  static const _fontFloor = 16.0;

  /// The mini-map's side as a share of the box width, and its floor in logical px.
  static const _mapShare = 0.26;
  static const _mapFloor = 72.0;

  /// The landscape column's text: a share of the column's height, floor 24 px of the 540 px design box (16 logical px
  /// on the smallest phone).
  static const _columnFontShare = 0.055;
  static const _columnFontFloor = 24.0;

  /// The drift bar's height as a share of the text size: 0.7 of the 24 px floor is 16.8 px of the design box, which
  /// is over 10 logical px on the smallest phone.
  static const _driftBarShare = 0.7;

  /// The least width the drift charge gets on the bar's first row, in text sizes; a row with less room beside the LAP, the
  /// place chip and the bolt puts the charge on a second line inside the same bar.
  static const _driftMinFonts = 3.0;

  @override
  Widget build(BuildContext context) {
    final hudLook = RallyHudLook.maybeOf(context);
    // The app hides the HUD while a results card is up, so it never squeezes into the room the card leaves.
    if (hudLook?.hidden ?? false) return const SizedBox.shrink();
    final paperOpacity = hudLook?.opacity ?? 1.0;
    final look = ToyLookScope.of(context);
    final own = view.cars.where((c) => c.id == ownId).firstOrNull;
    if (own == null) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final free = rallyFreeArea(box.biggest, padRects, hudRects);
        // Landscape: the pads leave only the column between them, and the HUD lives in it.
        final column = free.width < w - 1;
        final font = column
            ? math.max(_columnFontFloor, free.height * _columnFontShare)
            : math.max(_fontFloor, w * _fontShare);
        final pad = column ? math.max(8.0, math.min(free.width, free.height) * 0.04) : math.max(8.0, w * 0.02);
        final inner = math.max(0.0, free.width - 2 * pad);
        final side = math.min(
          inner,
          column
              ? math.max(_mapFloor, math.min(free.width * 0.25, free.height * 0.4))
              : math.max(_mapFloor, w * _mapShare),
        );
        // The messages stop short of the map, so the two never meet.
        final stack = math.max(0.0, inner - side - pad);
        final lap = math.min(own.lap + 1, view.laps);
        return Stack(
          children: [
            Positioned.fromRect(
              rect: free,
              child: Padding(
                padding: EdgeInsets.all(pad),
                // The content is as tall as it needs: in a free area squeezed short (the results card, S3 hides the HUD
                // there) the rest is cut at the area's edge instead of overflowing onto a pad or readout.
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.topLeft,
                    minHeight: 0,
                    maxHeight: double.infinity,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _bar(look, font, inner, own, lap, paperOpacity),
                        SizedBox(height: pad * 0.5),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: stack,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (var i = 0; i < toasts.length; i++)
                                    Padding(
                                      padding: EdgeInsets.only(bottom: pad * 0.5),
                                      child: Opacity(
                                        key: ValueKey('toast-$i'),
                                        opacity: (toasts[i].ttl / 0.3).clamp(0.0, 1.0),
                                        child: rallyToastPill(look, font, toasts[i], stack, paperOpacity: paperOpacity),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            SizedBox(width: pad),
                            _map(look, side),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// The width [text] takes in the pill style at [font], one line.
  double _textWidth(ToyLook look, double font, String text) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: look.type.button.copyWith(fontSize: font),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width.ceilToDouble() + 1;
  }

  /// The race bar, [width] wide: one rounded paper bar holding, in a row, the LAP, the gold place chip, the bolt with its
  /// count and the drift charge filling the rest. The charge goes on a second line inside the bar only when the row has no
  /// room left for it at this text size. The bar carries `phone-race-bar`. Its paper is at [paperOpacity]; nothing else
  /// in it fades.
  Widget _bar(ToyLook look, double font, double width, RallyCarView own, int lap, double paperOpacity) {
    final ink = look.colors.ink;
    final outline = look.sizes.outlineWidth;
    final padH = font * 0.5;
    final gap = font * 0.6;
    final lapText = 'LAP $lap/${view.laps}';
    final placeText = '${rallyOrdinal(own.place)} of ${view.cars.length}';
    final lapW = _textWidth(look, font, lapText);
    final placeW = _textWidth(look, font, placeText) + 2 * font * 0.6 + 2 * outline;
    final boltW = font * statusBoltWidthShare / 0.75 + font * 0.2 + _textWidth(look, font, '${own.bolts}');
    final rowInner = width - 2 * (padH + outline);
    final needed = lapW + gap + placeW + gap + boltW + gap + font * _driftMinFonts;
    final wrap = needed > rowInner;
    final driftHeight = font * _driftBarShare;
    final items = <Widget>[
      Container(
        key: const ValueKey('phone-lap-pill'),
        child: Text(
          lapText,
          key: const ValueKey('phone-lap'),
          style: look.type.button.copyWith(fontSize: font, color: ink),
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      _pill(look, font, placeText, const ValueKey('phone-place'), CityPalette.gold),
      _boltItem(look, font, own.bolts),
    ];
    return Container(
      key: const ValueKey('phone-race-bar'),
      width: width,
      padding: EdgeInsets.symmetric(horizontal: padH, vertical: font * 0.2),
      decoration: BoxDecoration(
        color: paperOpacity >= 1.0
            ? look.colors.paper
            : look.colors.paper.withValues(alpha: look.colors.paper.a * paperOpacity.clamp(0.0, 1.0)),
        borderRadius: BorderRadius.circular(font * 0.9),
        border: Border.all(color: ink, width: outline),
      ),
      child: wrap
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // A Wrap, so a squeezed bar (a narrow free area) breaks the items onto more lines instead of overflowing.
                Wrap(
                  spacing: gap,
                  runSpacing: font * 0.2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: items,
                ),
                SizedBox(height: font * 0.2),
                _driftBar(look, driftHeight, double.infinity, own.driftCharge),
              ],
            )
          : Row(
              children: [
                for (final item in items) ...[item, SizedBox(width: gap)],
                Expanded(child: _driftBar(look, driftHeight, double.infinity, own.driftCharge)),
              ],
            ),
    );
  }

  /// The drift charge as a bar [width] wide: empty at 0, full at 1.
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

  /// The bolt and the car's [bolts] in the bar's text: the painted bolt in the ink, then the count. The item carries
  /// `phone-bolts-pill`, the bolt `phone-bolt`, the count `phone-bolts`.
  Widget _boltItem(ToyLook look, double font, int bolts) {
    final ink = look.colors.ink;
    return Row(
      key: const ValueKey('phone-bolts-pill'),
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
    );
  }

  /// A pill with an ink edge and ink text on [fill], one line. The pill carries `<key>-pill`.
  Widget _pill(ToyLook look, double font, String text, ValueKey<String> key, Color fill) {
    final ink = look.colors.ink;
    return Container(
      key: ValueKey('${key.value}-pill'),
      padding: EdgeInsets.symmetric(horizontal: font * 0.6, vertical: font * 0.2),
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
