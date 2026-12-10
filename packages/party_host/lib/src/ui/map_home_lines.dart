import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:protocol/protocol.dart' show PlayerCharacter;
import 'package:toy_look/toy_look.dart';

import '../city/art/city_grid.dart';
import '../city/art/city_standing.dart';
import '../text/map_home_text.dart';
import 'night_widgets.dart';

/// One player's line on the map home: who they are ([name], [number], [character]) and where they stand. [isLocked] is
/// null when no stop is open (nothing to say), else whether the player has locked in their choice.
typedef MapHomeLine = ({CityStanding standing, String name, int number, PlayerCharacter? character, bool? isLocked});

// The lines' rooms in stage units (T1 and T1b, 1920x1080). Four players or fewer stand two by two under the header; five
// or more in the four corners, two to a corner, so the middle of the screen stays the map's.
const _lineWidth = 570.0;
const _lineHeight = 60.0;
const _leftX = 96.0;
const _rightX = 1256.0;
const _rowGap = 10.0;
const _pairTop = 210.0;
const _cornerTopY = 188.0;
const _cornerBottomY = 892.0;

/// The stage-unit rectangle of each line, by seat (pictures T1a and T1ba): the first two seats at the left, the next two
/// below or beside them, as the picture stands. At four players or fewer the left column is seats 1 and 2 and the right
/// one seats 3 and 4; with five or more the top left is seats 1-2, the bottom left 3-4, the top right 5-6 and the bottom
/// right 7-8. A line stays in its seat's room whatever its rank is. [count] is the number of players.
List<Rect> mapHomeLineRects(int count) {
  Rect at(double x, double y) => Rect.fromLTWH(x, y, _lineWidth, _lineHeight);
  const step = _lineHeight + _rowGap;
  final slots = count <= 4
      ? [at(_leftX, _pairTop), at(_leftX, _pairTop + step), at(_rightX, _pairTop), at(_rightX, _pairTop + step)]
      : [
          at(_leftX, _cornerTopY),
          at(_leftX, _cornerTopY + step),
          at(_leftX, _cornerBottomY),
          at(_leftX, _cornerBottomY + step),
          at(_rightX, _cornerTopY),
          at(_rightX, _cornerTopY + step),
          at(_rightX, _cornerBottomY),
          at(_rightX, _cornerBottomY + step),
        ];
  return slots.take(count).toList();
}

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
    this.isFinal = false,
    this.notes = const {},
  });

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
    final rects = mapHomeLineRects(lines.length);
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
                isFinal: isFinal,
              ),
            ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    required this.line,
    required this.note,
    required this.unit,
    required this.pixelRatio,
    required this.isFinal,
  });

  final bool isFinal;

  final String? note;
  final MapHomeLine line;
  final double unit;
  final double pixelRatio;

  @override
  Widget build(BuildContext context) {
    final id = line.standing.playerId;
    // 34 stage units of text, but never under 12 physical px.
    final fontPx = math.max(34.0 * unit, 12.0 / pixelRatio);
    final style = ToyType.frame.button.copyWith(
      color: CityPalette.ink,
      fontSize: fontPx,
      decoration: TextDecoration.none,
    );
    final muted = style.copyWith(color: CityPalette.ink.withValues(alpha: 0.7));
    final locked = line.isLocked;
    return DecoratedBox(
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
              ToyBadge(
                number: line.number,
                diameter: 46 * unit,
                character: ToyCharacter.of(line.character, line.number),
              ),
              SizedBox(width: 12 * unit),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 200 * unit),
                child: Text(
                  line.name,
                  key: Key('mapHomeName-$id'),
                  style: style,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              SizedBox(width: 14 * unit),
              Text(MapHomeText.toGo(line.standing.tilesToGo), key: Key('mapHomeToGo-$id'), style: muted, maxLines: 1),
              SizedBox(width: 12 * unit),
              Icon(Icons.bolt, size: fontPx, color: CityPalette.ink),
              Text('${line.standing.bolts}', key: Key('mapHomeBolts-$id'), style: style, maxLines: 1),
              SizedBox(width: 14 * unit),
              if (locked == true)
                Icon(
                  Icons.check_circle,
                  key: Key('mapHomeLocked-$id'),
                  size: fontPx * 1.1,
                  color: const Color(0xFF2E9E4F),
                )
              else if (locked == false)
                Text(MapHomeText.choosing, key: Key('mapHomeChoosing-$id'), style: muted, maxLines: 1)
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
  });

  final bool isFinal;
  final int rank;
  final String id;
  final double unit;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final diameter = 44 * unit;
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
              top: -16 * unit,
              left: 0,
              right: 0,
              child: Center(
                child: NightCrown(key: Key(isFinal ? 'nightCrown-$id' : 'mapHomeCrown-$id'), size: 26 * unit),
              ),
            ),
        ],
      ),
    );
  }
}
