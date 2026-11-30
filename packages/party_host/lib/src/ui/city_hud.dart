import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:toy_look/toy_look.dart';

import '../city/art/city_grid.dart';
import '../city/art/city_map_view.dart';
import '../text/shop_text.dart';
import 'city_hud_dial.dart';
import 'host_frame.dart';

/// The HUD's rooms on the screen, from [cityHudRects]: the title pill, the timer dial's square, the legend
/// card, the locked-in pill and the "Time is up" caption pill under the dial.
typedef CityHudRects = ({Rect title, Rect dial, Rect legend, Rect locked, Rect timeUp});

// The rooms, in stage units (docs/briefs/m17/hud4c/SPEC.md). The phone host gets wider pills and a bigger dial.
const _titleLeft = 48.0;
const _titleTop = 36.0;
const _titleWidth = 640.0;
const _titleWidthPhone = 720.0;
const _titleHeight = 82.0;
const _dialCentre = Offset(1782, 126);
const _dialRadius = 90.0;
const _dialRadiusPhone = 110.0;
const _legendLeft = 48.0;
const _legendTop = 780.0;
const _legendWidth = 360.0;
const _legendWidthPhone = 470.0;
const _legendHeight = 150.0;
const _lockedRight = 1860.0;
const _lockedTop = 830.0;
const _lockedWidth = 420.0;
const _lockedWidthPhone = 460.0;
const _lockedHeight = 64.0;

/// The caption under the dial: its gap to the dial, its width and its least height, in stage units.
const _timeUpGapUnits = 16.0;
const _timeUpWidthUnits = 260.0;
const _timeUpHeightUnits = 38.0;

/// How much taller than its text the caption pill is at least, so a floored font still fits.
const _timeUpLineShare = 1.4;

// The text sizes in stage units (TV and tablet, phone host); the floors are in physical px.
const _titleUnits = 38.0;
const _lockedUnits = 32.0;
const _lockedUnitsPhone = 40.0;
const _timeUpUnits = 26.0;
const _legendUnits = 26.0;
const _legendUnitsPhone = 36.0;
const _digitsUnits = 58.0;
const _digitsUnitsPhone = 72.0;
const _minTextPx = 12.0;
const _minDigitsPx = 24.0;

/// The side padding inside the title and locked-in pills, in stage units.
const _pillPadUnits = 16.0;

/// The pill outline and the sticker shadow's drop, in stage units: the map's own.
const _outlineUnits = 4.0;
const _stickerDropUnits = 4.0;
const _minOutlinePx = 1.0;

/// The legend card's corner radius, its rows' centers below its top, where its text starts and its
/// tile's left inset, in stage units.
const _legendRadiusUnits = 24.0;
const _legendRowUnits = [48.0, 102.0];
const _legendTextLeftUnits = 110.0;
const _legendTileLeftUnits = 22.0;
const _legendRowHeightUnits = 50.0;
const _legendRightPadUnits = 12.0;

/// The font size in stage units: [baseUnits], or more when that would draw under [minPx] physical px.
double _fontUnits(CityStage stage, double baseUnits, double minPx, double pixelRatio) =>
    math.max(baseUnits, minPx / (stage.unit * pixelRatio));

/// The screen rectangles of the HUD's pieces on [stage]: stage units times its scale plus its origin.
///
/// [phone] is the phone host (wider pills, bigger dial); [pixelRatio] is physical px per frame px, which
/// sets how tall the caption must be for its floored font.
CityHudRects cityHudRects({required CityStage stage, required bool phone, required double pixelRatio}) {
  Rect place(double left, double top, double width, double height) => Rect.fromLTWH(
    stage.origin.dx + left * stage.unit,
    stage.origin.dy + top * stage.unit,
    width * stage.unit,
    height * stage.unit,
  );
  final radius = phone ? _dialRadiusPhone : _dialRadius;
  final lockedWidth = phone ? _lockedWidthPhone : _lockedWidth;
  final timeUpHeight = math.max(
    _timeUpHeightUnits,
    _fontUnits(stage, _timeUpUnits, _minTextPx, pixelRatio) * _timeUpLineShare,
  );
  return (
    title: place(_titleLeft, _titleTop, phone ? _titleWidthPhone : _titleWidth, _titleHeight),
    dial: place(_dialCentre.dx - radius, _dialCentre.dy - radius, 2 * radius, 2 * radius),
    legend: place(_legendLeft, _legendTop, phone ? _legendWidthPhone : _legendWidth, _legendHeight),
    locked: place(_lockedRight - lockedWidth, _lockedTop, lockedWidth, _lockedHeight),
    timeUp: place(
      _dialCentre.dx - _timeUpWidthUnits / 2,
      _dialCentre.dy + radius + _timeUpGapUnits,
      _timeUpWidthUnits,
      timeUpHeight,
    ),
  );
}

/// The build stop's HUD (M17 hud4c), drawn over the map's stage: the title pill, the timer dial, the legend
/// card and the locked-in pill, each in its own room of the 1920x1080 stage so none meets a board tile. It
/// fills its parent, which must give it a bounded size, and takes no touches.
class CityHud extends StatelessWidget {
  /// Creates the HUD. The dial's ring shows [secondsLeft] of [totalSeconds]; [game] of [games] is the title;
  /// [locked] of [seats] is the locked-in pill; [isReveal] shows "0" and "Time is up" and hides the pill.
  const CityHud({
    super.key,
    required this.secondsLeft,
    required this.totalSeconds,
    required this.game,
    required this.games,
    required this.locked,
    required this.seats,
    required this.isReveal,
  });

  /// The seconds left of the pick.
  final int secondsLeft;

  /// The seconds the pick lasts in all, the ring's full circle.
  final int totalSeconds;

  /// The stop's game number in the night, from 1.
  final int game;

  /// The games in the night.
  final int games;

  /// The seats that have locked in.
  final int locked;

  /// The seats in the party.
  final int seats;

  /// Whether the pick is over and the stop's results show.
  final bool isReveal;

  @override
  Widget build(BuildContext context) {
    // Device dp per frame px, then physical px per frame px: the same sum as CityMapView, so both agree on the phone.
    final scale = HostFrameInfo.maybeOf(context)?.scale ?? 1.0;
    final pixelRatio = scale * View.of(context).devicePixelRatio;
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stage = CityStage.fit(constraints.biggest);
          final phone = cityTileDesignUnits * stage.unit * pixelRatio < cityPhoneTileMaxPx;
          return _pieces(stage, phone, pixelRatio);
        },
      ),
    );
  }

  /// The four pieces on [stage], placed by [cityHudRects].
  Widget _pieces(CityStage stage, bool phone, double pixelRatio) {
    final rects = cityHudRects(stage: stage, phone: phone, pixelRatio: pixelRatio);
    double units(double base, double minPx) => _fontUnits(stage, base, minPx, pixelRatio) * stage.unit;
    final digitsPx = units(phone ? _digitsUnitsPhone : _digitsUnits, _minDigitsPx);
    return Stack(
      children: [
        Positioned.fromRect(
          rect: rects.title,
          child: _Pill(
            textKey: const Key('cityHudTitle'),
            stage: stage,
            text: ShopText.stopTitle(game, games),
            fontPx: units(_titleUnits, _minTextPx),
          ),
        ),
        Positioned.fromRect(
          rect: rects.dial,
          child: CityHudDial(
            fraction: isReveal || totalSeconds <= 0 ? 0 : secondsLeft / totalSeconds,
            digits: isReveal ? '0' : '$secondsLeft',
            digitsPx: digitsPx,
            unit: stage.unit,
            digitsKey: const Key('stopTimer'),
          ),
        ),
        if (isReveal)
          Positioned.fromRect(
            rect: rects.timeUp,
            child: _Pill(
              textKey: const Key('stopTimeUp'),
              stage: stage,
              text: ShopText.timeUp,
              fontPx: units(_timeUpUnits, _minTextPx),
            ),
          )
        else
          Positioned.fromRect(
            rect: rects.locked,
            child: _Pill(
              textKey: const Key('cityHudLocked'),
              stage: stage,
              text: ShopText.lockedCount(locked, seats),
              fontPx: units(phone ? _lockedUnitsPhone : _lockedUnits, _minTextPx),
            ),
          ),
        Positioned.fromRect(
          rect: rects.legend,
          child: _Legend(stage: stage, fontPx: units(phone ? _legendUnitsPhone : _legendUnits, _minTextPx)),
        ),
      ],
    );
  }
}

/// The text style of every HUD text: Fredoka 600 in ink at [fontPx] logical px.
TextStyle _style(double fontPx) =>
    ToyType.frame.button.copyWith(color: CityPalette.ink, fontSize: fontPx, decoration: TextDecoration.none);

/// The sticker look of the HUD's pills and card: paper with an ink outline and a dropped shadow.
BoxDecoration _sticker(CityStage stage, double radiusUnits) => BoxDecoration(
  color: CityPalette.paper,
  border: Border.all(color: CityPalette.ink, width: math.max(_outlineUnits * stage.unit, _minOutlinePx)),
  borderRadius: BorderRadius.circular(radiusUnits * stage.unit),
  boxShadow: [BoxShadow(color: CityPalette.shadow, offset: Offset(0, _stickerDropUnits * stage.unit))],
);

/// A pill with one line of text, centered and scaled down to fit. Its key goes on the text.
class _Pill extends StatelessWidget {
  const _Pill({required this.textKey, required this.stage, required this.text, required this.fontPx});

  final Key textKey;
  final CityStage stage;
  final String text;
  final double fontPx;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => DecoratedBox(
        decoration: _sticker(stage, constraints.maxHeight / 2 / stage.unit),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: _pillPadUnits * stage.unit),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(text, key: textKey, style: _style(fontPx), maxLines: 1, softWrap: false),
            ),
          ),
        ),
      ),
    );
  }
}

/// The legend card: a built and an unbuilt tile, each with its words.
class _Legend extends StatelessWidget {
  const _Legend({required this.stage, required this.fontPx});

  final CityStage stage;
  final double fontPx;

  @override
  Widget build(BuildContext context) {
    final unit = stage.unit;
    const rows = [
      (ShopText.legendBuilt, true, Key('cityHudLegendBuilt')),
      (ShopText.legendUnbuilt, false, Key('cityHudLegendUnbuilt')),
    ];
    return DecoratedBox(
      key: const Key('cityHudLegend'),
      decoration: _sticker(stage, _legendRadiusUnits),
      child: Stack(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            Positioned(
              left: _legendTileLeftUnits * unit,
              top: (_legendRowUnits[i] - CityHudTile.faceHeightUnits / 2) * unit,
              width: CityHudTile.widthUnits * unit,
              height: (CityHudTile.faceHeightUnits + CityHudTile.thicknessUnits) * unit,
              child: CityHudTile(built: rows[i].$2, unit: unit),
            ),
            Positioned(
              left: _legendTextLeftUnits * unit,
              right: _legendRightPadUnits * unit,
              top: (_legendRowUnits[i] - _legendRowHeightUnits / 2) * unit,
              height: _legendRowHeightUnits * unit,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(rows[i].$1, key: rows[i].$3, style: _style(fontPx), maxLines: 1, softWrap: false),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
