import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:protocol/protocol.dart' show PlayerCharacter;
import 'package:toy_look/toy_look.dart';

import '../city/art/city_grid.dart';
import '../city/art/city_standing.dart';
import 'city_face.dart';
import 'night_widgets.dart';

/// One player's line on the map home: who they are ([name], [number], [character]) and where they stand. [isLocked] is
/// null when no stop is open (nothing to say), else whether the player has locked in their choice.
typedef MapHomeLine = ({CityStanding standing, String name, int number, PlayerCharacter? character, bool? isLocked});

// The lines' rooms in stage units (T1 and T1b, 1920x1080). Four players or fewer stand two by two under the header; five
// or more in the four corners, two to a corner, so the middle of the screen stays the map's.
const _lineWidth = 570.0;
const _lineHeight = 60.0;

/// The share of its seat room a TV row fills: room for the face-and-numbers row and a "+2 Bolts" note, not the whole room.
const _rowShare = 0.66;

/// A TV line's width where the stage is under 1 px per unit (1280x800): room for the longest name, "5 to go" and "Choosing"
/// or a "+2 Bolts" note at the TV text floor without shrinking. The right column keeps its right edge, so this is also how
/// far its left edge may reach toward the road.
const _tvSmallLineWidth = 670.0;

/// How far a widened right column moves toward the screen's edge (stage units), so its left edge stays clear of the road
/// tiles beside the second row.
const _tvSmallRightShift = 34.0;
const _leftX = 96.0;
const _rightX = 1256.0;
const _rowGap = 10.0;
const _pairTop = 210.0;
const _cornerTopY = 188.0;

/// The bottom corners' top edge: under the Pepper Park pill (centered at y 889, its sticker shadow ends near y 920), and
/// the lower row still ends inside the stage (924 + 130 = 1054 of 1080).
const _cornerBottomY = 924.0;

/// The stage-unit rectangle of each line, by seat (pictures T1a and T1ba): the first two seats at the left, the next two
/// below or beside them, as the picture stands. At four players or fewer the left column is seats 1 and 2 and the right
/// one seats 3 and 4; with five or more the top left is seats 1-2, the bottom left 3-4, the top right 5-6 and the bottom
/// right 7-8. A line stays in its seat's room whatever its rank is. [count] is the number of players.
///
/// A phone grows each line to [lineHeight] (stage units) so two rows of words fit at the 14 px floor; the bottom corners keep
/// their lower edge and grow upward.
///
/// A small TV screen widens each line to [lineWidth] (stage units) so its words keep the TV floor instead of shrinking to
/// fit; the right column keeps its right edge and grows inward.
List<Rect> mapHomeLineRects(int count, {double lineHeight = _lineHeight, double lineWidth = _lineWidth}) {
  final rightX = _rightX + _lineWidth - lineWidth + (lineWidth > _lineWidth ? _tvSmallRightShift : 0);
  Rect at(double x, double y) => Rect.fromLTWH(x, y, lineWidth, lineHeight);
  final step = lineHeight + _rowGap;
  const bottomEdge = _cornerBottomY + 2 * _lineHeight + _rowGap;
  final bottomY = bottomEdge - 2 * lineHeight - _rowGap;
  final slots = count <= 4
      ? [at(_leftX, _pairTop), at(_leftX, _pairTop + step), at(rightX, _pairTop), at(rightX, _pairTop + step)]
      : [
          at(_leftX, _cornerTopY),
          at(_leftX, _cornerTopY + step),
          Rect.fromLTWH(_leftX, bottomY, _lineWidth, lineHeight),
          Rect.fromLTWH(_leftX, bottomY + step, _lineWidth, lineHeight),
          // Seats 5 to 8 keep the picture's room: a wider line would stand over the Pepper Park pill.
          Rect.fromLTWH(_rightX, _cornerTopY, _lineWidth, lineHeight),
          Rect.fromLTWH(_rightX, _cornerTopY + step, _lineWidth, lineHeight),
          Rect.fromLTWH(_rightX, bottomY, _lineWidth, lineHeight),
          Rect.fromLTWH(_rightX, bottomY + step, _lineWidth, lineHeight),
        ];
  return slots.take(count).toList();
}

// On a phone (the 14 px floor is more than 34 stage units of text) a line is two rows in logical px: the name row (rank,
// badge, name, lock) and the count row (tiles to go, Bolts, Choosing or the note).
const _phoneFontLp = 14.0;
const _phoneLineLp = 56.0;

/// A phone row while notes show: the 28 dp face line plus the note on up to two lines at the 14 dp floor.
const _phoneNotedLineLp = 68.0;
const _phoneBadgeLp = 24.0;

/// The phone row's face: the city face floor on a phone (28 dp).
const _phoneFaceLp = 28.0;

/// The phone row's star, bolt, check and hourglass: the city icon floor on a phone (18 dp).
const _phoneIconLp = 18.0;

/// The rank lines (four players or fewer) or corner lines (five to eight) of the map home: rank, badge, name, tiles to
/// the Plaza and Bolts, no points. Each line stands in its seat's room (see [mapHomeLineRects]); the crown stands on every
/// first place. Drawn over the map in the rooms of [mapHomeLineRects], on [stage], and takes no touches.
class MapHomeLines extends StatelessWidget {
  /// Creates the lines of [lines] on [stage]; [pixelRatio] is device dp per frame px, for the text floor in logical px.
  const MapHomeLines({
    super.key,
    required this.stage,
    required this.lines,
    required this.pixelRatio,
    this.tvFloorLp,
    this.isFinal = false,
    this.notes = const {},
    this.seats = const {},
  });

  /// Each player's seat (0 to 7) from their token on the map, by player id: the row's face is drawn for it, as the map
  /// and the tap card draw it. A player with no token keeps the line's number less one, clamped to 0 to 7 as faceSeatOf does.
  final Map<String, int> seats;

  /// The TV's text floor in logical px, or null off a TV: the lines' words never draw under it.
  final double? tvFloorLp;

  /// The stage the lines are placed on.
  final CityStage stage;

  /// Whether these are the final scores: a first place's crown is then the night's (key `nightCrown-<id>`), not just the
  /// leader's mark (`mapHomeCrown-<id>`).
  final bool isFinal;

  /// The players, in any order: each line stands in its seat's room, by player number, and only its rank changes.
  final List<MapHomeLine> lines;

  /// A pill at the end of a player's line (the reveal's "+2 Bolts"), by player id; key `mapHomeNote-<id>`.
  final Map<String, String> notes;

  /// Physical px per frame px.
  final double pixelRatio;

  @override
  Widget build(BuildContext context) {
    final phone = _isPhone(stage.unit, pixelRatio);
    final rects = mapHomeLineRects(
      lines.length,
      lineHeight: phone ? (notes.isEmpty ? _phoneLineLp : _phoneNotedLineLp) / pixelRatio / stage.unit : _lineHeight,
      lineWidth: phone || stage.unit >= 1 ? _lineWidth : _tvSmallLineWidth,
    );
    final bySeat = [...lines]..sort((a, b) => a.number.compareTo(b.number));
    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < bySeat.length; i++)
            Positioned(
              key: ValueKey(bySeat[i].standing.playerId),
              left: stage.origin.dx + rects[i].left * stage.unit,
              top: stage.origin.dy + rects[i].top * stage.unit,
              width: rects[i].width * stage.unit,
              height: rects[i].height * stage.unit,
              child: _Line(
                line: bySeat[i],
                note: notes[bySeat[i].standing.playerId],
                unit: stage.unit,
                pixelRatio: pixelRatio,
                // Eight seats get the TV floor too (G4): the corner words keep their size under the Pepper Park pill.
                floorPx: tvFloorLp == null ? 0 : tvFloorLp! / pixelRatio,
                // "Picking" alone keeps the TV floor at eight seats: it is the one corner word that has room to grow.
                pickingFloorPx: tvFloorLp == null ? 0 : tvFloorLp! / pixelRatio,
                isFinal: isFinal,
                roomWidth: rects[i].width * stage.unit,
                seat: seats[bySeat[i].standing.playerId] ?? (bySeat[i].number - 1).clamp(0, 7),
              ),
            ),
        ],
      ),
    );
  }
}

/// Whether the text floor (14 logical px) is bigger than the lines' own 34 stage units: a phone.
bool _isPhone(double unit, double pixelRatio) => 34.0 * unit < _phoneFontLp / pixelRatio;

class _Line extends StatelessWidget {
  const _Line({
    required this.line,
    required this.note,
    required this.unit,
    required this.pixelRatio,
    required this.isFinal,
    required this.roomWidth,
    required this.seat,
    this.floorPx = 0,
    this.pickingFloorPx = 0,
  });

  /// The seat the row's face is drawn for (the player's token seat).
  final int seat;

  /// The seat room's width in frame px; the TV row takes [_rowShare] of it.
  final double roomWidth;

  final bool isFinal;

  /// The TV's text floor in frame px for the "Picking" word (0 off a TV).
  final double pickingFloorPx;

  /// The TV's text floor in frame px (0 off a TV).
  final double floorPx;

  final String? note;
  final MapHomeLine line;
  final double unit;
  final double pixelRatio;

  @override
  Widget build(BuildContext context) {
    final id = line.standing.playerId;
    if (_isPhone(unit, pixelRatio)) return _phone(context, id);
    // 34 stage units of text, but never under 12 physical px.
    final fontPx = math.max(34.0 * unit, math.max(12.0 / pixelRatio, floorPx));
    final style = ToyType.frame.button.copyWith(
      color: CityPalette.ink,
      fontSize: fontPx,
      decoration: TextDecoration.none,
    );
    // Every word of the TV line is full ink: grey on the cream is too faint for a child across the room.
    final muted = style;
    final locked = line.isLocked;
    // The row has one fixed width per seat room (a share of it, so it stays off the map), its content at the left, and keeps
    // the room's height: a status icon, a note or a wider number never moves the row's edges when a stop finishes.
    return Align(
      alignment: Alignment.centerLeft,
      child: SizedBox(
        width: roomWidth * _rowShare,
        height: _lineHeight * unit,
        child: DecoratedBox(
          key: Key('mapHomeLine-$id'),
          decoration: BoxDecoration(
            color: CityPalette.paper,
            border: Border.all(color: CityPalette.ink, width: math.max(4 * unit, 1)),
            borderRadius: BorderRadius.circular(_lineHeight / 2 * unit),
            boxShadow: [BoxShadow(color: CityPalette.shadow, offset: Offset(0, 4 * unit))],
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 10 * unit),
            // The pieces keep their size and the whole row shrinks to the line, so a long name or "Choosing" never overflows.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _RankMark(rank: line.standing.rank, id: id, unit: unit, style: style, isFinal: isFinal),
                  SizedBox(width: 8 * unit),
                  // The name is the face: 46 stage units is over the TV face floor (4% of the screen height = 43.2 units).
                  // Screen readers still hear the name from the face's label.
                  CityFace(seat: seat, name: line.name, size: 46 * unit),
                  SizedBox(width: 14 * unit),
                  CityStatusIcon(kind: CityStatusIconKind.star, size: fontPx),
                  SizedBox(width: 4 * unit),
                  Text('${line.standing.tilesToGo}', key: Key('mapHomeToGo-$id'), style: muted, maxLines: 1),
                  SizedBox(width: 12 * unit),
                  CityStatusIcon(kind: CityStatusIconKind.bolt, size: fontPx),
                  Text('${line.standing.bolts}', key: Key('mapHomeBolts-$id'), style: style, maxLines: 1),
                  SizedBox(width: 14 * unit),
                  if (locked == true)
                    CityStatusIcon(key: Key('mapHomeLocked-$id'), kind: CityStatusIconKind.check, size: fontPx * 1.1)
                  else if (locked == false)
                    CityStatusIcon(
                      key: Key('mapHomeChoosing-$id'),
                      kind: CityStatusIconKind.hourglass,
                      size: fontPx * 1.1,
                    )
                  else if (note != null)
                    DecoratedBox(
                      key: Key('mapHomeNote-$id'),
                      decoration: BoxDecoration(
                        color: ToyLookScope.of(context).colors.focus,
                        border: Border.all(color: CityPalette.ink, width: math.max(3 * unit, 1)),
                        borderRadius: BorderRadius.circular(_lineHeight / 2 * unit),
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 14 * unit, vertical: 2 * unit),
                        child: Text(note!, style: style, maxLines: 1),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

extension on _Line {
  /// The phone's line, the TV row at the phone floors: rank, face, star and the tiles to go, bolt and the Bolts, then a
  /// check (locked) or an hourglass (picking). With no stop open, the note stands on a second line under them. No words
  /// but the note.
  Widget _phone(BuildContext context, String id) {
    final lp = 1 / pixelRatio;
    final fontPx = _phoneFontLp * lp;
    final badge = _phoneBadgeLp * lp;
    final icon = _phoneIconLp * lp;
    final style = ToyType.frame.button.copyWith(
      color: CityPalette.ink,
      fontSize: fontPx,
      decoration: TextDecoration.none,
    );
    final locked = line.isLocked;
    return DecoratedBox(
      key: Key('mapHomeLine-$id'),
      decoration: BoxDecoration(
        color: CityPalette.paper,
        border: Border.all(color: CityPalette.ink, width: math.max(4 * unit, 1)),
        borderRadius: BorderRadius.circular(_phoneLineLp / 2 * lp),
        boxShadow: [BoxShadow(color: CityPalette.shadow, offset: Offset(0, 4 * unit))],
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 3 * lp),
        // The icons row, like the TV's; it may shrink to the row's width. A note is never inside that shrinking box: it stands
        // on a second line under the icons at the full 14 px floor (map_home_phone_note_test measures it).
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: _phoneIcons(context, id, lp, style, badge, icon),
              ),
            ),
            if (locked == null && note != null)
              DecoratedBox(
                key: Key('mapHomeNote-$id'),
                decoration: BoxDecoration(
                  color: ToyLookScope.of(context).colors.focus,
                  border: Border.all(color: CityPalette.ink, width: math.max(3 * unit, 1)),
                  borderRadius: BorderRadius.circular(_phoneLineLp / 2 * lp),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 3 * lp),
                  child: Text(note!, style: style, maxLines: 2),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _phoneIcons(BuildContext context, String id, double lp, TextStyle style, double badge, double icon) {
    final locked = line.isLocked;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RankMark(rank: line.standing.rank, id: id, unit: unit, style: style, isFinal: isFinal, diameter: badge),
        SizedBox(width: 3 * lp),
        // The name is the face, as on the TV row; the face's label still says the name to screen readers.
        CityFace(seat: seat, name: line.name, size: _phoneFaceLp * lp),
        SizedBox(width: 3 * lp),
        CityStatusIcon(kind: CityStatusIconKind.star, size: icon),
        SizedBox(width: 1 * lp),
        Text('${line.standing.tilesToGo}', key: Key('mapHomeToGo-$id'), style: style, maxLines: 1),
        SizedBox(width: 2 * lp),
        CityStatusIcon(kind: CityStatusIconKind.bolt, size: icon),
        SizedBox(width: 1 * lp),
        Text('${line.standing.bolts}', key: Key('mapHomeBolts-$id'), style: style, maxLines: 1),
        SizedBox(width: 3 * lp),
        if (locked == true)
          CityStatusIcon(key: Key('mapHomeLocked-$id'), kind: CityStatusIconKind.check, size: icon)
        else if (locked == false)
          CityStatusIcon(key: Key('mapHomeChoosing-$id'), kind: CityStatusIconKind.hourglass, size: icon),
      ],
    );
  }
}

/// The rank in a ring, with the crown on the ring's top edge for first place.
class _RankMark extends StatelessWidget {
  const _RankMark({
    required this.rank,
    required this.id,
    required this.unit,
    required this.style,
    required this.isFinal,
    this.diameter,
  });

  final bool isFinal;
  final int rank;
  final String id;
  final double unit;
  final TextStyle style;

  /// The ring's width; null for the TV's 44 stage units.
  final double? diameter;

  @override
  Widget build(BuildContext context) {
    final diameter = this.diameter ?? 44 * unit;
    // The crown keeps its share of the ring when a phone grows the ring.
    final crown = diameter / 44;
    return SizedBox.square(
      dimension: diameter,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: CityPalette.paper,
              border: Border.all(color: CityPalette.ink, width: math.max(3 * unit, 1)),
            ),
            child: Center(
              child: Text('$rank', key: Key('mapHomeRank-$id'), style: style, maxLines: 1),
            ),
          ),
          if (rank == 1)
            Positioned(
              top: -16 * crown,
              left: 0,
              right: 0,
              child: Center(
                child: NightCrown(key: Key(isFinal ? 'nightCrown-$id' : 'mapHomeCrown-$id'), size: 26 * crown),
              ),
            ),
        ],
      ),
    );
  }
}
