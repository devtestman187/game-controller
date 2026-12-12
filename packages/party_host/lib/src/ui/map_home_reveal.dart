import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:toy_look/toy_look.dart';

import '../city/art/city_grid.dart';
import '../city/art/city_layout.dart';
import '../city/art/city_scene.dart';
import '../city/art/city_slot_map.dart' show CitySlotOf;
import '../city/stop_reveal_steps.dart';
import '../text/map_home_text.dart';
import 'city_sentence.dart';
import 'frame_rate_gate.dart';
import 'map_home_header.dart';
import 'map_home_lines.dart';
import 'map_home_reveal_art.dart';
import 'stop_reveal_map.dart';

/// How far a reveal has got, as the stage reads it for the header's words, the "+2 Bolts" pills and the gate line:
/// [reveal] is the reveal's step list (its identity, so an old reveal's progress is never mistaken for a new one's),
/// [shown] how many tiles are on the map and [ended] whether the last one has held its time.
typedef MapHomeRevealProgress = ({Object? reveal, int shown, bool ended});

/// Whether the reveal of [steps] has ended according to [progress]: a reveal with no tile has nothing to wait for.
bool mapHomeRevealEnded(MapHomeRevealProgress? progress, List<RevealStep>? steps) =>
    steps == null || steps.isEmpty || (identical(progress?.reveal, steps) && progress!.ended);

// The pills' rooms in stage units (T2): a "+1 tile" pill stands up and to the left of its tile, the gate result at the
// lower right (picture T2-3), and an overtake callout to the left of the passer's tile.
const _tilePill = Size(190, 56);
const _gatePill = Rect.fromLTWH(1160, 655, 460, 56);
// The road crew's lines stand under the gate result's room, one under the other.
const _crewPill = Rect.fromLTWH(1160, 725, 460, 56);
// A phone's gate and crew pills stand in the middle column (between the corner lines, 666 to 1256), two lines high.
const _phoneGap = 10.0;
// A phone's crew pill is wide enough for the sentence in 2 lines at the 14 px words and 28 px face (about 636 units at
// 640x360); the gate's, in the middle column between the corner lines (676 to 1246), needs less.
const _phoneCrewWidth = 880.0;
const _phoneGateLeft = 676.0;
const _phoneGateWidth = 570.0;
const _phoneStageWidth = 1920.0;
const _phoneStageHeight = 1080.0;
const _phoneRowClear = 24.0;
const _calloutGap = 75.0;
const _calloutLift = 35.0;
const _calloutMinRight = 440.0;

/// The rooms of a phone host's gate line and road crew lines in stage units: [wordsHeight] is one pill's height (two rows
/// of words), [rows] the players' line rects ([mapHomeLineRects] for the phone), [crewCount] how many crew lines want a
/// room and [hasGate] whether a gate line is shown. Only the crew lines that fit get a room, so `crew.length` can be less
/// than [crewCount].
///
/// Four players or fewer: under the rows, the gate line centered, then up to two crew lines under it, each 880 wide.
/// Five or more: the free band between the top and bottom corner rows holds up to two crew lines side by side, and the
/// gate line stands under them in the middle column.
({Rect gate, List<Rect> crew}) mapHomePhoneRooms({
  required double wordsHeight,
  required List<Rect> rows,
  required int crewCount,
  bool hasGate = true,
}) {
  final centered = (_phoneStageWidth - _phoneCrewWidth) / 2;
  Rect crewAt(double left, double top) => Rect.fromLTWH(left, top, _phoneCrewWidth, wordsHeight);
  const half = _phoneStageHeight / 2;
  final top = rows.where((r) => r.top < half);
  final bottom = rows.where((r) => r.top >= half);
  if (rows.length <= 4) {
    var y = top.fold(0.0, (m, r) => math.max(m, r.bottom)) + _phoneRowClear;
    final gate = Rect.fromLTWH(centered, y, _phoneCrewWidth, wordsHeight);
    if (hasGate) y += wordsHeight + _phoneGap;
    final crew = <Rect>[];
    for (var i = 0; i < crewCount; i++) {
      if (y + wordsHeight > _phoneStageHeight - _phoneGap) break;
      crew.add(crewAt(centered, y));
      y += wordsHeight + _phoneGap;
    }
    return (gate: gate, crew: crew);
  }
  final bandTop = top.fold(0.0, (m, r) => math.max(m, r.bottom));
  final bandBottom = bottom.fold(_phoneStageHeight, (m, r) => math.min(m, r.top));
  final y = bandTop + (bandBottom - bandTop - wordsHeight) / 2;
  final placed = math.min(crewCount, 2);
  final side = (_phoneStageWidth - 2 * _phoneCrewWidth) / 3;
  final crew = [
    for (var i = 0; i < placed; i++) crewAt(placed == 1 ? centered : side + i * (_phoneCrewWidth + side), y),
  ];
  // The gate line can hold two faces, one on each of its 2 lines, so its pill is half again as high as a words row.
  final gate = Rect.fromLTWH(_phoneGateLeft, bandBottom + _phoneGap, _phoneGateWidth, wordsHeight * 1.5);
  return (gate: gate, crew: crew);
}

/// The TV's reveal on the map home (T2): the map plays the stop's [steps] tile by tile, as [StopRevealMap] does, and over
/// it each new tile gets a gold outline, with a "+1 tile" pill at four players or fewer ([showPills]); a tile that takes
/// the lead gets the overtake callout; when the last tile has held, the gate's result ([gateParts]) stands at the lower
/// right with a line to the gate. [progress] hears how far the reveal has got.
class MapHomeReveal extends StatefulWidget {
  /// Creates the reveal on [stage].
  const MapHomeReveal({
    super.key,
    required this.stage,
    required this.before,
    required this.steps,
    required this.nameOf,
    required this.colorOf,
    required this.progress,
    required this.showPills,
    required this.pixelRatio,
    this.gateParts,
    this.crewLines = const [],
    this.seatCount,
    this.seatOf,
    this.slotOf,
    this.onStep,
    this.daylight = false,
  });

  /// Whether the map is a day board: the time of the game just played.
  final bool daylight;

  /// The character colour slot (1 to 6) of a player id, for the map's roads; null keeps each road's seat colour.
  final CitySlotOf? slotOf;

  /// The road crew's lines ("Road crew! Sam built a tile", the name as a face), one pill each under the gate's place, all
  /// through the reveal.
  final List<List<SentencePart>> crewLines;

  /// How many players stand in the corner lines (decides where a phone's gate and crew pills go); null reads
  /// [showPills] as 4 or 8.
  final int? seatCount;

  /// The seat a player's face is drawn for in the overtake callout; null keeps the names as words.
  final int? Function(String id)? seatOf;

  /// The stage the overlays are placed on.
  final CityStage stage;

  /// The board before the stop.
  final CitySnapshot before;

  /// The tiles to reveal, in order.
  final List<RevealStep> steps;

  /// A player's name and color.
  final String Function(String id) nameOf;
  final Color Function(String id) colorOf;

  /// Told after every tile and at the end.
  final ValueNotifier<MapHomeRevealProgress?> progress;

  /// Whether each new tile gets a "+1 tile" pill (four players or fewer).
  final bool showPills;

  /// Physical px per frame px, for the text floor.
  final double pixelRatio;

  /// The gate's result once the tiles are down, as sentence parts with each player a face, or null for none.
  final List<SentencePart>? gateParts;

  /// Called as each tile reaches the map, for its sound.
  final void Function(RevealStep step)? onStep;

  @override
  State<MapHomeReveal> createState() => _MapHomeRevealState();
}

class _MapHomeRevealState extends State<MapHomeReveal> {
  int _shown = 0;
  bool _ended = false;

  void _tell() => widget.progress.value = (reveal: widget.steps, shown: _shown, ended: _ended);

  @override
  Widget build(BuildContext context) {
    final stage = widget.stage;
    final unit = stage.unit;
    final steps = widget.steps;
    final layout = CityLayout.compute(size: stage.size, board: widget.before.board, rules: widget.before.rules);
    final focus = ToyLookScope.of(context).colors.focus;
    final shown = _ended ? const <RevealStep>[] : steps.take(_shown).toList();
    final pillPx = math.max(34 * unit, 12 / widget.pixelRatio);
    // The gate result and the crew's lines are player text: on a phone they get the 14 px floor, stand in the middle
    // column between the corner lines and take two lines instead of shrinking.
    final lp = 1 / widget.pixelRatio;
    final phone = 34 * unit < 14 * lp;
    final wordsPx = math.max(34 * unit, 14 * lp);
    // A face in a sentence is the lines' face size (46 design px), at least the phone's 28 px floor.
    final faceSide = math.max(46 * unit, 28 * lp);
    final wordsHeight = phone ? 50 * lp / unit : _gatePill.height;
    final seats = widget.seatCount ?? (widget.showPills ? 4 : 8);
    final phoneRooms = phone
        ? mapHomePhoneRooms(
            wordsHeight: wordsHeight,
            rows: mapHomePhoneLineRects(seats, unit: unit, pixelRatio: widget.pixelRatio),
            crewCount: widget.crewLines.length,
            hasGate: widget.gateParts != null,
          )
        : null;
    final gateRoom = phoneRooms?.gate ?? _gatePill;
    final leaders = <(Offset, Offset)>[];
    final pieces = <Widget>[];

    Rect tileOf(RevealStep step) {
      final token = step.frame.tokens.firstWhere((t) => t.playerId == step.playerId);
      final built = step.frame.tilesBuilt[token.roadId] ?? 1;
      return layout.tileRect(token.roadId, (built - 1).clamp(0, step.frame.rules.roadLength - 1));
    }

    for (final (i, step) in shown.indexed) {
      final tile = tileOf(step);
      pieces.add(
        Positioned.fromRect(
          key: ValueKey('outline$i'),
          rect: tile.inflate(5 * unit),
          child: IgnorePointer(
            child: CustomPaint(
              key: const Key('mapHomeTileOutline'),
              painter: MapHomeDiamondPainter(color: focus, width: math.max(6 * unit, 2)),
            ),
          ),
        ),
      );
      if (widget.showPills) {
        final size = _tilePill * unit;
        final left = math.max(tile.center.dx - size.width - 20 * unit, stage.origin.dx + 16 * unit);
        final top = tile.top - size.height - 24 * unit;
        pieces.add(
          Positioned(
            key: ValueKey('plus$i'),
            left: left,
            top: top,
            width: size.width,
            height: size.height,
            child: IgnorePointer(
              child: MapHomeRevealPill(
                pillKey: const Key('mapHomeTilePlus'),
                stage: stage,
                color: focus,
                fontPx: pillPx,
                text: MapHomeText.plusTile,
              ),
            ),
          ),
        );
        leaders.add((Offset(left + size.width * 0.8, top + size.height), tile.center));
      }
    }

    // The overtake callout belongs to the tile on the map now, while it holds.
    final current = shown.isEmpty ? null : shown.last;
    final passedId = current?.passedId;
    if (current != null && passedId != null) {
      final tile = tileOf(current);
      final right = math.max(tile.center.dx - _calloutGap * unit, stage.origin.dx + _calloutMinRight * unit);
      final centreY = tile.center.dy - _calloutLift * unit;
      pieces.add(
        Positioned(
          key: const ValueKey('callout'),
          // Between the stage's left edge and the tile: long names wrap inside it and never leave the screen.
          left: stage.origin.dx + 16 * unit,
          right: stage.size.width - right,
          top: centreY,
          child: IgnorePointer(
            child: Align(
              alignment: Alignment.centerRight,
              child: FractionalTranslation(
                translation: const Offset(0, -0.5),
                child: OvertakeCallout(
                  parts: overtakeParts(widget.nameOf, widget.seatOf, current.playerId, passedId),
                  dotColor: widget.colorOf(current.playerId),
                  fontPx: pillPx,
                  faceSize: faceSide,
                ),
              ),
            ),
          ),
        ),
      );
      leaders.add((Offset(right, centreY), tile.center));
    }

    final gateParts = widget.gateParts;
    final board = (steps.isEmpty ? widget.before : steps.last.frame).board;
    final gate = board.gate;
    if (_ended && gateParts != null) {
      final room = mapHomePlace(stage, gateRoom);
      pieces.add(
        Positioned.fromRect(
          key: const ValueKey('gate'),
          rect: room,
          child: IgnorePointer(
            child: MapHomeRevealPill(
              pillKey: const Key('mapHomeGateLine'),
              stage: stage,
              color: const Color(0xFFDFF5E0),
              fontPx: wordsPx,
              wraps: phone,
              parts: gateParts,
              faceSize: faceSide,
              dot: const Color(0xFF2E9E4F),
            ),
          ),
        ),
      );
      if (gate != null) leaders.add((room.topCenter, layout.tileCenter(gate.roadId, gate.tileIndex)));
    }

    final crewLines = phoneRooms == null ? widget.crewLines : widget.crewLines.take(phoneRooms.crew.length);
    for (final (i, line) in crewLines.indexed) {
      pieces.add(
        Positioned.fromRect(
          key: ValueKey('crew$i'),
          rect: mapHomePlace(stage, phoneRooms?.crew[i] ?? _crewPill.shift(Offset(0, i * (_crewPill.height + 10)))),
          child: IgnorePointer(
            child: MapHomeRevealPill(
              pillKey: const Key('mapHomeRoadCrew'),
              stage: stage,
              color: const Color(0xFFFFE8A3),
              fontPx: wordsPx,
              wraps: phone,
              parts: line,
              faceSize: faceSide,
              dot: const Color(0xFFE08A00),
            ),
          ),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: FrameRateGate(
            child: StopRevealMap(
              steps: steps,
              before: widget.before,
              nameOf: widget.nameOf,
              colorOf: widget.colorOf,
              showCallout: false,
              slotOf: widget.slotOf,
              daylight: widget.daylight,
              onStep: (step) {
                widget.onStep?.call(step);
                setState(() => _shown++);
                _tell();
              },
              onDone: () {
                setState(() => _ended = true);
                _tell();
              },
            ),
          ),
        ),
        if (leaders.isNotEmpty)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: MapHomeLeaderPainter(leaders, width: math.max(3 * unit, 1.5))),
            ),
          ),
        ...pieces,
      ],
    );
  }
}
