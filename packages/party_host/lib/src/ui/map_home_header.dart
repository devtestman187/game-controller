import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:toy_look/toy_look.dart';

import '../city/art/city_grid.dart';
import '../text/night_text.dart';
import 'city_face.dart';
import 'host_frame.dart';
import 'night_widgets.dart';

/// The narrowest screen, in logical px, that counts as a TV for the text floor.
const _tvMinWidthLp = 1280.0;

// The header's rooms in stage units (T1, 1920x1080): the title pill at the top left, the dial at the top right, and the
// chip and the results banner between the district name and the dial, ending 20 units before it.
const _titleLeft = 96.0;
const _titleTop = 52.0;
const _titleWidth = 580.0;
const _titleHeight = 112.0;
const _dialCentre = Offset(1760, 116);
const _dialRadius = 62.0;
const _chipRight = 1680.0;
const _chipWidth = 560.0;
const _chipTop = 52.0;
const _bannerTop = 118.0;
// How far left of the banner's end the last-game chip ends: the "Cog Hill" name pill takes stage x 1158 to 1302 at the top, so
// the chip ends at x 1148, 532 units before 1680, and its 413 units start at x 735, after the title pill (ends at x 676).
const _chipLeftShift = 532.0;
// The room for the chip on a TV: from stage x 700 (24 units after the title pill's usual end) to its end at x 1148.
const _chipRoomUnits = 448.0;
const _bannerHeight = 56.0;
// On a small TV the chip is wider so the winners' line keeps the TV text floor.
const _tvChipWidth = 1000.0;

/// The TV's text floor in logical px at [context] (2.5 percent of the screen's height), or null off a TV (under 1280
/// logical px wide, or no frame).
double? mapHomeTvFloorLp(BuildContext context) {
  final info = HostFrameInfo.maybeOf(context);
  if (info == null || info.frame.width * info.scale < _tvMinWidthLp) return null;
  return 0.025 * info.frame.height * info.scale;
}

/// The timer dial's square on [stage]: the room the chip and banner keep clear of.
Rect mapHomeDialRect(CityStage stage) => mapHomePlace(stage, Rect.fromCircle(center: _dialCentre, radius: _dialRadius));

/// Whether the screen is a small TV (the 1280x800 class): [tvFloorLp] is set and the frame is scaled up by under 1.7 to the
/// screen ([pixelRatio]; 1.33 at 1280x800); the 1920x1080 TV (scale 2) and the phones are not.
bool mapHomeIsSmallTv(double? tvFloorLp, double pixelRatio) => tvFloorLp != null && pixelRatio < 1.7;

/// [units] (stage units) on the screen of [stage].
Rect mapHomePlace(CityStage stage, Rect units) => Rect.fromLTWH(
  stage.origin.dx + units.left * stage.unit,
  stage.origin.dy + units.top * stage.unit,
  units.width * stage.unit,
  units.height * stage.unit,
);

/// The map home's text: the look's button type in ink (or [color]) at [px].
TextStyle mapHomeStyle(double px, {Color color = CityPalette.ink}) =>
    ToyType.frame.button.copyWith(color: color, fontSize: px, decoration: TextDecoration.none);

/// The sticker look of the map home's pills: ink outline and a dropped shadow, as the HUD's.
BoxDecoration mapHomeSticker(CityStage stage, Color color, double radiusUnits) => BoxDecoration(
  color: color,
  border: Border.all(color: CityPalette.ink, width: math.max(4 * stage.unit, 1)),
  borderRadius: BorderRadius.circular(radiusUnits * stage.unit),
  boxShadow: [BoxShadow(color: CityPalette.shadow, offset: Offset(0, 4 * stage.unit))],
);

/// What the header's dots show: [locked] of [seats] seats locked in, each dot at least [floorPx] logical px (the icon floor).
class MapHomeLockDotsSpec {
  /// Creates the spec.
  const MapHomeLockDotsSpec({required this.locked, required this.seats, required this.floorPx});

  /// The seats locked in.
  final int locked;

  /// The seats in play.
  final int seats;

  /// The smallest a dot may be on the screen, in logical px.
  final double floorPx;
}

/// A row of [seats] dots, the first [locked] a check, each [dotPx] wide; [label] is what a screen reader says.
class MapHomeLockDots extends StatelessWidget {
  /// Creates the row.
  const MapHomeLockDots({
    super.key,
    required this.locked,
    required this.seats,
    required this.label,
    required this.dotPx,
    required this.gapPx,
  });

  /// The seats locked in.
  final int locked;

  /// The seats in play.
  final int seats;

  /// The semantics label (the words are not drawn).
  final String label;

  /// One dot's side in frame px.
  final double dotPx;

  /// The space between dots in frame px.
  final double gapPx;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      container: true,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < seats; i++) ...[
              if (i > 0) SizedBox(width: gapPx),
              SizedBox.square(
                key: Key('mapHomeLockDot-$i'),
                dimension: dotPx,
                child: i < locked
                    ? CityStatusIcon(kind: CityStatusIconKind.check, size: dotPx)
                    : DecoratedBox(
                        decoration: BoxDecoration(
                          color: CityPalette.paper,
                          shape: BoxShape.circle,
                          border: Border.all(color: CityPalette.ink, width: math.max(dotPx * 0.08, 1)),
                        ),
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The map home's title pill (T1): the first line is [title] ("After game 4 of 5"), the second [line] under it, its text
/// keyed [lineKey] (`mapHomeHeaderLine` between games and at a stop, `mapHomeCrownLine` on the final map).
class MapHomeHeader extends StatelessWidget {
  /// Creates the pill on [stage].
  const MapHomeHeader({
    super.key,
    required this.stage,
    required this.title,
    required this.line,
    required this.lineKey,
    required this.pixelRatio,
    this.lockDots,
    this.lastGame = false,
  });

  /// The stage the pill is placed on.
  final CityStage stage;

  /// The first line.
  final String title;

  /// The second line; with [lockDots] it is not drawn but is the dots' semantics label.
  final String line;

  /// When set, the second line is a row of dots (one per seat, a check for each one locked in) instead of [line]'s words.
  final MapHomeLockDotsSpec? lockDots;

  /// The key of the second line's Text.
  final Key lineKey;

  /// Physical px per frame px, for the text floor.
  final double pixelRatio;

  /// Whether the second line is City Rush's last-game line: a bolt and "x2" follow its words (lesstext M4).
  final bool lastGame;

  @override
  Widget build(BuildContext context) {
    final unit = stage.unit;
    final floor = 14.0 / pixelRatio;
    final lineStyle = mapHomeStyle(math.max(38 * unit, floor));
    // The pill is at least its picture room; at the floor's size the words may need more, so it grows (to the right, to the
    // chip's room at most) instead of shrinking the words below the floor.
    return Positioned(
      left: stage.origin.dx + _titleLeft * unit,
      top: stage.origin.dy + _titleTop * unit,
      child: IgnorePointer(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: _titleWidth * unit,
            maxWidth: (_chipRight - _chipWidth - _titleLeft) * unit,
            minHeight: _titleHeight * unit,
          ),
          child: DecoratedBox(
            key: const Key('mapHomeHeader'),
            decoration: mapHomeSticker(stage, ToyLookScope.of(context).colors.focus, 36),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16 * unit, vertical: 2 * unit),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      key: const Key('mapHomeTitle'),
                      style: mapHomeStyle(math.max(52 * unit, floor)),
                      maxLines: 1,
                      softWrap: false,
                    ),
                    if (lockDots != null)
                      MapHomeLockDots(
                        key: lineKey,
                        locked: lockDots!.locked,
                        seats: lockDots!.seats,
                        label: line,
                        dotPx: math.max(38 * unit, lockDots!.floorPx / pixelRatio),
                        gapPx: 8 * unit,
                      )
                    else
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(line, key: lineKey, style: lineStyle, maxLines: 1, softWrap: false),
                          if (lastGame) ...[
                            SizedBox(width: 8 * unit),
                            CityStatusIcon(kind: CityStatusIconKind.bolt, size: lineStyle.fontSize),
                            SizedBox(width: 8 * unit),
                            Text(NightText.lastRoundChip, style: lineStyle, maxLines: 1, softWrap: false),
                          ],
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The map home's chip (key `nightScoreChip`) and results banner, in the band between the district name and the timer: they
/// end [_chipRight] units from the left, 20 units before the dial, so they never cover it. The chip alone ends
/// [_chipLeftShift] units sooner, left of the "Cog Hill" name pill. The chip holds the last-round
/// banner before the night's last round (key `nightLastRoundBanner`) and is empty otherwise. [results] is the banner of the round just played (null for none), under the chip.
class MapHomeChip extends StatelessWidget {
  /// Creates the chip on [stage].
  const MapHomeChip({
    super.key,
    required this.stage,
    required this.isLastRound,
    required this.results,
    required this.pixelRatio,
    this.tvFloorLp,
  });

  /// The TV's text floor in logical px, or null off a TV. On a TV the chip's words never draw under it: the chip gets more
  /// room (wider) before its words would shrink.
  final double? tvFloorLp;

  /// The stage the chip is placed on.
  final CityStage stage;

  /// Whether the next round is the night's last: the double-points banner shows.
  final bool isLastRound;

  /// The results banner's words, or null.
  final String? results;

  /// Physical px per frame px, for the text floor.
  final double pixelRatio;

  /// The chip on a TV: the banner at its natural look, scaled so its words are exactly [floorLp] on the screen, anchored at
  /// the chip's bottom right and wrapping inside the room between the title pill's usual end and the Cog Hill pill.
  Widget _floorChip(BuildContext context, double unit, double floorLp) {
    final buttonPx = ToyLookScope.of(context).type.button.fontSize ?? 14.0;
    final scale = (floorLp / pixelRatio) / buttonPx;
    return OverflowBox(
      alignment: Alignment.bottomRight,
      minWidth: 0,
      maxWidth: _chipRoomUnits * unit / scale,
      minHeight: 0,
      maxHeight: double.infinity,
      child: Transform.scale(
        scale: scale,
        alignment: Alignment.bottomRight,
        child: const NightLastRoundBanner(key: Key('nightLastRoundBanner'), cityRush: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final unit = stage.unit;
    final words = results;
    final floorLp = tvFloorLp;
    // A small TV (under 1 px per stage unit) gives the chip room for its words at the TV floor.
    final roomy = floorLp != null && unit < 1;
    final chipWidth = roomy ? _tvChipWidth : _chipWidth;
    const chipTop = _chipTop;
    const bannerTop = _bannerTop;
    final wordsPx = math.max(34 * unit, (floorLp ?? 14.0) / pixelRatio);
    // On a TV the banner is as tall as its words at the floor need (line, padding and outline), growing downward, so the
    // words are never scaled down to fit the picture's 56 units.
    final bannerPx = floorLp == null ? _bannerHeight * unit : math.max(_bannerHeight * unit, wordsPx * 1.6 + 12 * unit);
    return Positioned.fromRect(
      rect: mapHomePlace(
        stage,
        Rect.fromLTWH(_chipRight - chipWidth, chipTop, chipWidth, bannerTop - chipTop + bannerPx / unit),
      ),
      child: IgnorePointer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // The chip ends [_chipLeftShift] units before the others: left of the "Cog Hill" name pill, not over it.
            Transform.translate(
              offset: Offset(-_chipLeftShift * unit, 0),
              child: SizedBox(
                key: const Key('nightScoreChip'),
                height: bannerTop * unit - chipTop * unit - 4 * unit,
                // On a TV the chip's words are drawn at the floor exactly: the chip keeps its bottom edge, grows upward and
                // wraps to a second line inside [_chipRoomUnits], never scaled below the floor. Off a TV it stays in the
                // picture's room.
                child: floorLp != null && isLastRound
                    ? _floorChip(context, unit, floorLp)
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isLastRound)
                              const NightLastRoundBanner(key: Key('nightLastRoundBanner'), cityRush: true),
                          ],
                        ),
                      ),
              ),
            ),
            if (words != null)
              SizedBox(
                height: bannerPx,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: DecoratedBox(
                    key: const Key('mapHomeResultsBanner'),
                    decoration: mapHomeSticker(stage, CityPalette.paper, 28),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20 * unit, vertical: 6 * unit),
                      child: Text(words, style: mapHomeStyle(wordsPx), maxLines: 1),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
