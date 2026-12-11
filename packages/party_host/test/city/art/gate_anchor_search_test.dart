import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_character.dart';
import 'package:party_host/src/city/art/city_gate.dart';
import 'package:party_host/src/city/art/city_gate_anchors.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_marks.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';

/// One acceptance frame: its logical size, device pixel ratio and whether it is the phone host.
typedef _Frame = ({ui.Size size, double ratio, bool phone});

const _tv = (size: ui.Size(960, 540), ratio: 2.0, phone: false);
const _tablet = (size: ui.Size(960, 600), ratio: 1.333, phone: false);
const _phoneHost = (size: ui.Size(1200, 540), ratio: 0.667, phone: true);

/// The frames a single anchor must clear, and the ones the standard column serves.
const _allFrames = <_Frame>[_tv, _tablet, _phoneHost];
const _standardFrames = <_Frame>[_tv, _tablet];
const _phoneFrames = <_Frame>[_phoneHost];

/// The candidate grid's step and the farthest a candidate may sit from the tile center, in stage units; the wide
/// radius is the fallback when no candidate within the first is legal.
const _gridUnits = 10.0;
const _radiusUnits = 600.0;
const _wideRadiusUnits = 900.0;

/// The space kept around the pill beyond its rect, and the sticker shadow's drop below it, in stage units.
const _marginUnits = 6.0;
const _stickerDropUnits = 4.0;

/// The stage area a pill may use: 10 units in from each edge, and above the Bolts strip's top (930) with room.
const _stageLeft = 10.0;
const _stageTop = 10.0;
const _stageRight = 1910.0;
const _stageBottom = 1070.0;
const _stripLimit = 925.0;

/// How far a roof rises above its district block's tiles, in stage units.
const _roofRiseUnits = 70.0;

/// The gate's pole, sign and pennant, as the box they fill on the right side: offsets from the tile center, in
/// stage units; mirrors city_gate_art.dart (pole base (44, 6), 56 high, sign 28 wide and 24 high, pennant 22
/// wide, so the box runs 30 to 66 across).
const _gateArtBox = ui.Rect.fromLTRB(30, -74, 66, 6);

/// The gate's pole and sign box on [side] (1 right, -1 left) of the tile center.
ui.Rect _gateArtBoxOn(int side) => side == 1
    ? _gateArtBox
    : ui.Rect.fromLTRB(-_gateArtBox.right, _gateArtBox.top, -_gateArtBox.left, _gateArtBox.bottom);

/// The HUD rooms of the spec (a), widest frame variant: title pill, timer dial, legend card, locked-in pill, and the
/// two columns of player lines on the map home (map_home_lines.dart: rows 188 to 340, the left one from x 96 to 666, the
/// right one, widened on a small TV, from x 1190 to 1860), so a "Bridge closed" tag never hides under a line.
const _hudRooms = <ui.Rect>[
  ui.Rect.fromLTWH(48, 36, 720, 82),
  ui.Rect.fromLTRB(1782 - 110, 126 - 110, 1782 + 110, 126 + 110),
  ui.Rect.fromLTWH(48, 780, 470, 150),
  ui.Rect.fromLTWH(1440, 830, 460, 64),
  ui.Rect.fromLTRB(96, 188, 666, 340),
  ui.Rect.fromLTRB(1190, 188, 1860, 340),
];

/// The farthest a single anchor may sit from its tile before the phone is given its own, in stage units.
const _splitUnits = 260.0;

/// An entry farther than this from its tile is a design flag, in stage units.
const _flagUnits = 300.0;

/// Where the generator writes the table and its listing, relative to the package root the test runs in.
const _tablePath = 'lib/src/city/art/city_gate_anchors.dart';
const _listingPath = '../../docs/briefs/m17/map3fix3/anchors2-listing.md';

const _defineWrite = String.fromEnvironment('GATE_ANCHORS_WRITE');

/// The tiles of a road a gate can stand on.
const _tiles = 5;

/// The tiles of a road a token can stand on: the five outside tiles and the Plaza.
const _tokenTiles = 6;

/// The head's ring radius, in stage units: the head radius times the ring share.
const _ringUnits = cityTokenHeadUnits * cityRingRadiusShare;

/// The stage at unit 1, so every length is in stage units.
final _stage = CityStage.fit(const ui.Size(cityStageWidth, cityStageHeight));

/// Physical pixels per stage unit on [frame].
double _pixelsPerUnit(_Frame frame) => CityStage.fit(frame.size).unit * frame.ratio;

bool _rectsOverlap(ui.Rect a, ui.Rect b) =>
    a.left < b.right && b.left < a.right && a.top < b.bottom && b.top < a.bottom;

bool _circleHitsRect(ui.Rect rect, ui.Offset center, double radius) {
  final nearest = ui.Offset(
    math.min(math.max(center.dx, rect.left), rect.right),
    math.min(math.max(center.dy, rect.top), rect.bottom),
  );
  return (nearest - center).distance < radius;
}

/// Whether [rect] and the convex polygon [poly] overlap (separating axis test).
bool _rectHitsPolygon(ui.Rect rect, List<ui.Offset> poly) {
  final corners = [rect.topLeft, rect.topRight, rect.bottomRight, rect.bottomLeft];
  bool separatedOn(ui.Offset axis) {
    double low(List<ui.Offset> points) => points.map((p) => p.dx * axis.dx + p.dy * axis.dy).reduce(math.min);
    double high(List<ui.Offset> points) => points.map((p) => p.dx * axis.dx + p.dy * axis.dy).reduce(math.max);
    return high(corners) <= low(poly) || high(poly) <= low(corners);
  }

  if (separatedOn(const ui.Offset(1, 0)) || separatedOn(const ui.Offset(0, 1))) return false;
  for (var i = 0; i < poly.length; i++) {
    final edge = poly[(i + 1) % poly.length] - poly[i];
    if (separatedOn(ui.Offset(-edge.dy, edge.dx))) return false;
  }
  return true;
}

/// The convex hull of [points] (monotone chain).
List<ui.Offset> _hull(List<ui.Offset> points) {
  final sorted = [...points]..sort((a, b) => a.dx != b.dx ? a.dx.compareTo(b.dx) : a.dy.compareTo(b.dy));
  double cross(ui.Offset o, ui.Offset a, ui.Offset b) => (a.dx - o.dx) * (b.dy - o.dy) - (a.dy - o.dy) * (b.dx - o.dx);
  List<ui.Offset> half(Iterable<ui.Offset> input) {
    final chain = <ui.Offset>[];
    for (final p in input) {
      while (chain.length >= 2 && cross(chain[chain.length - 2], chain.last, p) <= 0) {
        chain.removeLast();
      }
      chain.add(p);
    }
    return chain..removeLast();
  }

  return [...half(sorted), ...half(sorted.reversed)];
}

/// The roof zone of the district block whose top-left tile is [block] on [stage]: its 2x2 diamond and the same
/// lifted [_roofRiseUnits], as one convex hull.
List<ui.Offset> _roofZone(CityStage stage, CityCell block) {
  final corners = [
    stage.project(block.gx.toDouble(), block.gy.toDouble()),
    stage.project(block.gx + 2.0, block.gy.toDouble()),
    stage.project(block.gx + 2.0, block.gy + 2.0),
    stage.project(block.gx.toDouble(), block.gy + 2.0),
  ];
  return _hull([...corners, for (final c in corners) c - ui.Offset(0, _roofRiseUnits * stage.unit)]);
}

/// The badge disc's bounds relative to its head's center, in stage units, on [frame]: the badge grows on a
/// small screen to stay readable, so its size depends on the frame.
ui.Rect _badgeRelative(_Frame frame) {
  final unit = CityStage.fit(frame.size).unit;
  final rect = cityBadgeRect(
    headCentre: ui.Offset.zero,
    headRadius: cityTokenHeadUnits * unit,
    pixelRatio: frame.ratio,
  );
  return ui.Rect.fromLTRB(rect.left / unit, rect.top / unit, rect.right / unit, rect.bottom / unit);
}

/// The pill's size in stage units on [frame].
ui.Size _pillSize(_Frame frame, {required bool open}) =>
    cityGatePillSize(open: open, phone: frame.phone, unit: 1, pixelRatio: _pixelsPerUnit(frame));

/// Everything a pill may not touch for the gate at [tile] of [roadId] on [frames], in stage units.
final class _Obstacles {
  _Obstacles(String roadId, int tile, List<_Frame> frames) {
    for (final entry in cityRoadCells.entries) {
      final own = entry.key == roadId;
      for (var i = 0; i < _tokenTiles; i++) {
        // city_gate_test.dart also wants the gate tile's own head clear, so that tile counts as well.
        if (own && i != math.max(0, tile - 1) && i != tile) continue;
        final foot = _stage.centreOf(entry.value[i]);
        final head = foot.translate(0, -cityTokenHeadUnits * cityHeadRaiseShare);
        heads.add(head);
        // The phone frame's badge is the largest, but every frame's badge is kept clear.
        rects.addAll([for (final frame in frames) _badgeRelative(frame).shift(head)]);
      }
    }
    final cell = cityRoadCells[roadId]![tile];
    polygons
      ..add(_stage.diamond(cell))
      ..addAll(cityDistrictBlocks.values.map((block) => _roofZone(_stage, block)));
    final center = _stage.centreOf(cell);
    rects
      ..add(_gateArtBoxOn(cityGateSignSide(roadId, tile)).shift(center))
      ..addAll(_hudRooms);
    for (final frame in frames) {
      final ratio = _pixelsPerUnit(frame);
      rects.add(cityPlazaPillRect(_stage, phone: frame.phone, pixelRatio: ratio));
      if (!frame.phone) rects.addAll(cityNamePillRects(_stage, phone: false, pixelRatio: ratio).skip(1));
    }
  }

  final heads = <ui.Offset>[];
  final polygons = <List<ui.Offset>>[];
  final rects = <ui.Rect>[];

  bool hits(ui.Rect rect) =>
      heads.any((head) => _circleHitsRect(rect, head, _ringUnits)) ||
      polygons.any((poly) => _rectHitsPolygon(rect, poly)) ||
      rects.any((other) => _rectsOverlap(rect, other));
}

/// The legal candidate nearest the center of [tile] of [roadId] for [frames], or null when none within [radius].
ui.Offset? _search(String roadId, int tile, List<_Frame> frames, double radius) {
  final center = _stage.centreOf(cityRoadCells[roadId]![tile]);
  final obstacles = _Obstacles(roadId, tile, frames);
  final sizes = [
    for (final frame in frames)
      for (final open in [false, true]) _pillSize(frame, open: open),
  ];
  final steps = (radius / _gridUnits).floor();
  final candidates =
      <ui.Offset>[
        for (var ix = -steps; ix <= steps; ix++)
          for (var iy = -steps; iy <= steps; iy++)
            if (ui.Offset(ix * _gridUnits, iy * _gridUnits).distance <= radius)
              ui.Offset(ix * _gridUnits, iy * _gridUnits),
      ]..sort((a, b) {
        final byDistance = a.distance.compareTo(b.distance);
        if (byDistance != 0) return byDistance;
        return a.dy != b.dy ? a.dy.compareTo(b.dy) : a.dx.compareTo(b.dx);
      });
  for (final offset in candidates) {
    final at = center + offset;
    final legal = sizes.every((size) {
      final rect = ui.Rect.fromCenter(center: at, width: size.width, height: size.height);
      final padded = ui.Rect.fromLTRB(
        rect.left - _marginUnits,
        rect.top - _marginUnits,
        rect.right + _marginUnits,
        rect.bottom + _marginUnits + _stickerDropUnits,
      );
      final inside =
          padded.left >= _stageLeft &&
          padded.top >= _stageTop &&
          padded.right <= _stageRight &&
          padded.bottom <= _stageBottom &&
          padded.bottom <= _stripLimit;
      return inside && !obstacles.hits(padded);
    });
    if (legal) return offset;
  }
  return null;
}

/// The legal candidate nearest the tile center, widening the radius when none is legal; null when there is none.
ui.Offset? _searchWidening(String roadId, int tile, List<_Frame> frames) =>
    _search(roadId, tile, frames, _radiusUnits) ?? _search(roadId, tile, frames, _wideRadiusUnits);

/// The anchor of [tile] of [roadId] for the standard column, or the phone's when [phone]: one anchor for every
/// frame, unless it lies over [_splitUnits] from the tile and a phone-only anchor is nearer.
ui.Offset searchAnchor(String roadId, int tile, bool phone) {
  final single = _searchWidening(roadId, tile, _allFrames);
  if (single == null) throw StateError('$roadId $tile: no legal anchor within $_wideRadiusUnits units');
  if (single.distance <= _splitUnits) return single;
  final phoneOnly = _searchWidening(roadId, tile, _phoneFrames);
  if (phoneOnly == null || phoneOnly.distance >= single.distance) return single;
  if (phone) return phoneOnly;
  return _searchWidening(roadId, tile, _standardFrames) ?? single;
}

String _offset(ui.Offset o) => 'Offset(${o.dx.toStringAsFixed(1)}, ${o.dy.toStringAsFixed(1)})';

/// The source of city_gate_anchors.dart for the searched table.
String _tableSource() {
  final rows = StringBuffer();
  for (final roadId in cityRoadIds) {
    rows.writeln("  '$roadId': [");
    for (var tile = 0; tile < _tiles; tile++) {
      final standard = _offset(searchAnchor(roadId, tile, false));
      final phone = _offset(searchAnchor(roadId, tile, true));
      rows.writeln('    (standard: $standard, phone: $phone),');
    }
    rows.writeln('  ],');
  }
  return '''
/// Where the gate marker's pill sits on each road tile (M17 map3fix3).
///
/// Generated by test/city/art/gate_anchor_search_test.dart (run it with GATE_ANCHORS_WRITE=1); never edit by hand.
library;

import 'dart:ui' show Offset;

/// One tile's pill anchor: its center's offset from the tile's center, in stage units, on the TV and tablet
/// (standard) and on the phone host, whose pill is taller.
typedef _Anchor = ({Offset standard, Offset phone});

/// The pill anchors of the 8 roads, tiles 0 to 4 of each: fixed per road and tile, never per frame.
const _anchors = <String, List<_Anchor>>{
$rows};

/// The offset of the pill's center from the center of tile [tileIndex] of [roadId], in stage units; [phone] picks
/// the phone host's anchor. Throws [ArgumentError] for a road that does not exist and [RangeError] for a tile
/// outside 0 to 4.
Offset cityGateAnchor(String roadId, int tileIndex, {required bool phone}) {
  final tiles = _anchors[roadId] ?? (throw ArgumentError.value(roadId, 'roadId', 'is not a city road'));
  if (tileIndex < 0 || tileIndex >= tiles.length) {
    throw RangeError.range(tileIndex, 0, tiles.length - 1, 'tileIndex');
  }
  final anchor = tiles[tileIndex];
  return phone ? anchor.phone : anchor.standard;
}
''';
}

/// The listing of every entry: its anchors and their distances from the tile, the farthest first.
String _listing() {
  final lines = <(double, String)>[];
  for (final roadId in cityRoadIds) {
    for (var tile = 0; tile < _tiles; tile++) {
      final standard = searchAnchor(roadId, tile, false);
      final phone = searchAnchor(roadId, tile, true);
      final far = math.max(standard.distance, phone.distance);
      final flag = far > _flagUnits ? ' FLAG' : '';
      lines.add((
        far,
        '- $roadId $tile: standard ${_offset(standard)} (${standard.distance.toStringAsFixed(0)}), '
            'phone ${_offset(phone)} (${phone.distance.toStringAsFixed(0)})$flag',
      ));
    }
  }
  final sorted = [...lines]..sort((a, b) => b.$1.compareTo(a.$1));
  return '${lines.map((l) => l.$2).join('\n')}\n\nFarthest five:\n${sorted.take(5).map((l) => l.$2).join('\n')}\n';
}

/// Writes the table and its listing from the search.
void _writeTableAndListing() {
  File(_tablePath).writeAsStringSync(_tableSource());
  File(_listingPath).writeAsStringSync('# anchors2 listing (generated)\n\n${_listing()}');
}

/// A rect given in stage units, on [stage]'s screen.
ui.Rect _onStage(CityStage stage, ui.Rect units) => ui.Rect.fromLTRB(
  stage.origin.dx + units.left * stage.unit,
  stage.origin.dy + units.top * stage.unit,
  stage.origin.dx + units.right * stage.unit,
  stage.origin.dy + units.bottom * stage.unit,
);

/// What the committed table's pills clash with on [frame], as `<road> tile <n> open <bool> <what>` lines: the head
/// test's rules replayed on the real frame stage through the production pill rect, not through the search.
List<String> _clashesOn(_Frame frame) {
  final stage = CityStage.fit(frame.size);
  final unit = stage.unit;
  final roofs = [for (final block in cityDistrictBlocks.values) _roofZone(stage, block)];
  final fixed = <ui.Rect>[
    for (final room in _hudRooms) _onStage(stage, room),
    cityPlazaPillRect(stage, phone: frame.phone, pixelRatio: frame.ratio),
    if (!frame.phone) ...cityNamePillRects(stage, phone: false, pixelRatio: frame.ratio).skip(1),
  ];
  final clashes = <String>[];
  for (final roadId in cityRoadIds) {
    for (var tile = 0; tile < _tiles; tile++) {
      final side = cityGateSignSide(roadId, tile);
      final gateCentre = stage.centreOf(cityRoadCells[roadId]![tile]);
      final signZone = _hull(cityGateSignPoints(stage, roadId: roadId, tileIndex: tile));
      for (final open in [false, true]) {
        final pill = cityGateMarkerRect(
          stage,
          roadId: roadId,
          tileIndex: tile,
          open: open,
          phone: frame.phone,
          pixelRatio: frame.ratio,
        );
        final shown = ui.Rect.fromLTRB(pill.left, pill.top, pill.right, pill.bottom + _stickerDropUnits * unit);
        final where = '${frame.size} $roadId tile $tile open $open';
        void clash(bool hit, String what) {
          if (hit) clashes.add('$where $what');
        }

        for (final entry in cityRoadCells.entries) {
          for (var i = 0; i < _tokenTiles; i++) {
            if (entry.key == roadId && i != math.max(0, tile - 1) && i != tile) continue;
            final head = stage.centreOf(entry.value[i]).translate(0, -cityTokenHeadUnits * cityHeadRaiseShare * unit);
            clash(_circleHitsRect(shown, head, _ringUnits * unit), 'head ${entry.key} $i');
            final badge = cityBadgeRect(
              headCentre: head,
              headRadius: cityTokenHeadUnits * unit,
              pixelRatio: frame.ratio,
            );
            clash(_rectsOverlap(shown, badge), 'badge ${entry.key} $i');
          }
        }
        for (final roof in roofs) {
          clash(_rectHitsPolygon(shown, roof), 'roof');
        }
        clash(_rectHitsPolygon(shown, stage.diamond(cityRoadCells[roadId]![tile])), 'gate diamond');
        clash(_rectHitsPolygon(shown, signZone), 'sign');
        final box = _gateArtBoxOn(side);
        final boxOnScreen = ui.Rect.fromLTRB(box.left * unit, box.top * unit, box.right * unit, box.bottom * unit);
        clash(_rectsOverlap(shown, boxOnScreen.shift(gateCentre)), 'pole box');
        for (final other in fixed) {
          clash(_rectsOverlap(shown, other), 'name pill or HUD room');
        }
        final bounds = _onStage(stage, const ui.Rect.fromLTRB(_stageLeft, _stageTop, _stageRight, _stripLimit));
        clash(
          shown.left < bounds.left ||
              shown.top < bounds.top ||
              shown.right > bounds.right ||
              shown.bottom > bounds.bottom,
          'outside the stage',
        );
      }
    }
  }
  return clashes;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // The env var, or --dart-define=GATE_ANCHORS_WRITE=1 where the shell cannot set one.
  if (Platform.environment['GATE_ANCHORS_WRITE'] == '1' || _defineWrite == '1') {
    _writeTableAndListing();
    return;
  }

  test('the committed table clashes with no head, badge, roof, sign, pill or HUD room on all 3 frames', () {
    final clashes = [for (final frame in _allFrames) ..._clashesOn(frame)];
    expect(clashes, isEmpty);
  });

  test('every committed anchor is the search result for all 8 roads x tiles 0-4 x both columns', () {
    final failures = <String>[];
    for (final roadId in cityRoadIds) {
      for (var tile = 0; tile < _tiles; tile++) {
        for (final phone in [false, true]) {
          final want = searchAnchor(roadId, tile, phone);
          final have = cityGateAnchor(roadId, tile, phone: phone);
          if ((want - have).distance > 0.01) failures.add('$roadId $tile phone=$phone: table $have, search $want');
        }
      }
    }
    expect(failures, isEmpty);
  });
}
