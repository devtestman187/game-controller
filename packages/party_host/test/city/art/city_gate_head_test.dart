import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_character.dart';
import 'package:party_host/src/city/art/city_gate.dart';
import 'package:party_host/src/city/art/city_gate_anchors.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_marks.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/art/city_scene.dart';

import 'city_render_fixture.dart';

/// One acceptance frame: its name, logical size and device pixel ratio, as in city_render_test.dart.
typedef _Frame = ({String name, ui.Size size, double ratio, bool phone});

const _frames = <_Frame>[
  (name: 'tv', size: ui.Size(960, 540), ratio: 2.0, phone: false),
  (name: 'tablet', size: ui.Size(960, 600), ratio: 1.333, phone: false),
  (name: 'phone', size: ui.Size(1200, 540), ratio: 0.667, phone: true),
];

/// The marker's sticker shadow drop in stage units; mirrors city_gate.dart.
const _stickerDropUnits = 4.0;

/// How far a roof rises above its district block's tiles, and the lowest stage y a pill may reach (the Bolts strip's
/// top, 930, with room), both in stage units.
const _roofRiseUnits = 70.0;
const _stripLimitUnits = 925.0;

/// The last tile index of a road, the Plaza: a token can stand on any of the six.
const _lastTile = 5;

/// The first gate tile.
const _firstGateTile = 0;

/// The most failing lines a failure message lists.
const _listedFailures = 40;

/// The slack allowed on a physical font size, for the rounding of a division and a product.
const _fontSlackPx = 1e-9;

/// A token's head as the overlay paints it: where it stands and the circle of its head.
typedef _Head = ({String roadId, int tile, ui.Offset center, double radius});

/// The shortest distance from [p] to the segment [a]-[b].
double _distanceToSegment(ui.Offset p, ui.Offset a, ui.Offset b) {
  final ab = b - a;
  final lengthSquared = ab.dx * ab.dx + ab.dy * ab.dy;
  final t = lengthSquared == 0
      ? 0.0
      : (((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / lengthSquared).clamp(0.0, 1.0);
  return (p - (a + ab * t)).distance;
}

/// Whether the triangle [a], [b], [c] holds [p].
bool _inTriangle(ui.Offset p, ui.Offset a, ui.Offset b, ui.Offset c) {
  double side(ui.Offset p1, ui.Offset p2, ui.Offset p3) =>
      (p1.dx - p3.dx) * (p2.dy - p3.dy) - (p2.dx - p3.dx) * (p1.dy - p3.dy);
  final d1 = side(p, a, b);
  final d2 = side(p, b, c);
  final d3 = side(p, c, a);
  final hasNegative = d1 < 0 || d2 < 0 || d3 < 0;
  final hasPositive = d1 > 0 || d2 > 0 || d3 > 0;
  return !(hasNegative && hasPositive);
}

/// Whether the circle of [radius] at [center] reaches into [rect].
bool _circleHitsRect(ui.Rect rect, ui.Offset center, double radius) {
  final nearest = ui.Offset(
    math.min(math.max(center.dx, rect.left), rect.right),
    math.min(math.max(center.dy, rect.top), rect.bottom),
  );
  return (nearest - center).distance < radius;
}

/// Whether the circle of [radius] at [center] reaches into the triangle [a], [b], [c].
bool _circleHitsTriangle(ui.Offset center, double radius, ui.Offset a, ui.Offset b, ui.Offset c) =>
    _inTriangle(center, a, b, c) ||
    _distanceToSegment(center, a, b) < radius ||
    _distanceToSegment(center, b, c) < radius ||
    _distanceToSegment(center, c, a) < radius;

/// [rect] with its sticker shadow, which falls [_stickerDropUnits] below it.
ui.Rect _withShadow(ui.Rect rect, CityStage stage) =>
    rect.expandToInclude(rect.shift(ui.Offset(0, _stickerDropUnits * stage.unit)));

/// The heads of the tokens of [snapshot] on [stage], as the overlay paints them.
List<_Head> _heads(CitySnapshot snapshot, CityStage stage) {
  final radius = cityTokenHeadUnits * stage.unit;
  return [
    for (final token in snapshot.tokens)
      (
        roadId: token.roadId,
        tile: token.tilePosition,
        center: stage
            .centreOf(cityRoadCells[token.roadId]![token.tilePosition])
            .translate(0, -radius * cityHeadRaiseShare),
        radius: radius,
      ),
  ];
}

/// Whether [head] with its seat ring (the widest circle a token draws) reaches into [rect].
bool _ringHits(ui.Rect rect, _Head head) => _circleHitsRect(rect, head.center, head.radius * cityRingRadiusShare);

/// The badge disc of [head] on [frame]: its bounds as the character paints them.
ui.Rect _badgeOf(_Head head, _Frame frame) =>
    cityBadgeRect(headCentre: head.center, headRadius: head.radius, pixelRatio: frame.ratio);

/// The gate pill of [roadId] tile [tile] on [frame], as the marker paints it.
ui.Rect _pill(CityStage stage, _Frame frame, String roadId, int tile, {required bool open}) =>
    cityGateMarkerRect(stage, roadId: roadId, tileIndex: tile, open: open, phone: frame.phone, pixelRatio: frame.ratio);

/// Whether the closed gate's sign (pole, triangle and its "!") reaches into [head].
bool _signHits(CityStage stage, String roadId, int tile, _Head head) {
  final points = cityGateSignPoints(stage, roadId: roadId, tileIndex: tile);
  final pole = ui.Rect.fromPoints(points[0], points[2]);
  return _circleHitsRect(pole, head.center, head.radius) ||
      _circleHitsTriangle(head.center, head.radius, points[4], points[5], points[6]);
}

/// The roof zone of the 2x2 house block at [corner]: its diamond and the same diamond lifted [_roofRiseUnits], as
/// the convex hexagon around both, in drawing order.
List<ui.Offset> _roofOf(CityStage stage, CityCell corner) {
  final rise = ui.Offset(0, _roofRiseUnits * stage.unit);
  final top = stage.project(corner.gx.toDouble(), corner.gy.toDouble());
  final right = stage.project(corner.gx + 2.0, corner.gy.toDouble());
  final bottom = stage.project(corner.gx + 2.0, corner.gy + 2.0);
  final left = stage.project(corner.gx.toDouble(), corner.gy + 2.0);
  return [top - rise, right - rise, right, bottom, left, left - rise];
}

/// Whether [rect] and the convex polygon [poly] overlap (separating axis test).
bool _rectHitsPolygon(ui.Rect rect, List<ui.Offset> poly) {
  final corners = [rect.topLeft, rect.topRight, rect.bottomRight, rect.bottomLeft];
  double project(ui.Offset p, ui.Offset axis) => p.dx * axis.dx + p.dy * axis.dy;
  bool separatedOn(ui.Offset axis) {
    final box = corners.map((p) => project(p, axis));
    final shape = poly.map((p) => project(p, axis));
    return box.reduce(math.max) <= shape.reduce(math.min) || shape.reduce(math.max) <= box.reduce(math.min);
  }

  if (separatedOn(const ui.Offset(1, 0)) || separatedOn(const ui.Offset(0, 1))) return false;
  for (var i = 0; i < poly.length; i++) {
    final edge = poly[(i + 1) % poly.length] - poly[i];
    if (separatedOn(ui.Offset(-edge.dy, edge.dx))) return false;
  }
  return true;
}

/// The failing lines [failures] as an `expect` reason: a count and the first few lines.
String _reason(String rule, List<String> failures) =>
    '$rule: ${failures.length} failing\n${failures.take(_listedFailures).join('\n')}';

void main() {
  test('every gate state is one real play can reach: one token a road, the gate road one before the gate', () {
    for (final roadId in cityRoadIds) {
      for (var tile = _firstGateTile; tile <= cityGateLastTile; tile++) {
        final snapshot = gateStateFor(roadId, tile);
        final roads = snapshot.tokens.map((token) => token.roadId).toList();
        expect(roads.toSet().length, roads.length, reason: '$roadId $tile: one token per road');
        expect(roads.length, gatePlayers, reason: '$roadId $tile: every road holds a token');
        final own = snapshot.tokens.singleWhere((token) => token.roadId == roadId);
        expect(own.tilePosition, math.max(0, tile - 1), reason: '$roadId $tile: the gate road token');
        expect(snapshot.tilesBuilt[roadId], tile, reason: '$roadId $tile: the gate tile is not built');
      }
    }
  });

  test(
    'the pill and its sticker shadow miss every token head and seat ring, open and closed, gate tile 0-4, 3 frames',
    () {
      final failures = <String>[];
      var states = 0;
      for (final frame in _frames) {
        final stage = CityStage.fit(frame.size);
        for (final roadId in cityRoadIds) {
          for (var tile = _firstGateTile; tile <= cityGateLastTile; tile++) {
            for (final open in [false, true]) {
              final pill = _withShadow(_pill(stage, frame, roadId, tile, open: open), stage);
              // Every other road's token is tried on every tile it can stand on, the Plaza included.
              for (var others = 0; others <= _lastTile; others++) {
                states++;
                for (final head in _heads(gateStateFor(roadId, tile, othersTile: others), stage)) {
                  if (_ringHits(pill, head)) {
                    failures.add(
                      '${frame.name} | gate $roadId tile $tile ${open ? 'open' : 'closed'} | '
                      'others on $others | covers ${head.roadId} tile ${head.tile}',
                    );
                  }
                }
              }
            }
          }
        }
      }
      expect(failures, isEmpty, reason: _reason('pill over a head or ring in $states states', failures));
    },
  );

  test('the closed gate sign misses the head of its own road token, which stands on tile max(0, tile - 1)', () {
    final failures = <String>[];
    for (final frame in _frames) {
      final stage = CityStage.fit(frame.size);
      for (final roadId in cityRoadIds) {
        for (var tile = _firstGateTile; tile <= cityGateLastTile; tile++) {
          for (var others = 0; others <= _lastTile; others++) {
            for (final head in _heads(gateStateFor(roadId, tile, othersTile: others), stage)) {
              // Other roads' tokens are painted over the gate art, so they may overlap the sign; only the gate
              // road's own token has to clear it.
              if (head.roadId == roadId && _signHits(stage, roadId, tile, head)) {
                failures.add('${frame.name} | gate $roadId tile $tile | covers own token on tile ${head.tile}');
              }
            }
          }
        }
      }
    }
    expect(failures, isEmpty, reason: _reason('sign over its own road token', failures));
  });

  test('the pill sits at its table anchor: one rect per (road, tile, frame), inside the stage and above y 925', () {
    final failures = <String>[];
    for (final frame in _frames) {
      final stage = CityStage.fit(frame.size);
      for (final roadId in cityRoadIds) {
        for (var tile = _firstGateTile; tile <= cityGateLastTile; tile++) {
          final anchor = cityGateAnchor(roadId, tile, phone: frame.phone);
          final expected = stage.centreOf(cityRoadCells[roadId]![tile]) + anchor * stage.unit;
          for (final open in [false, true]) {
            final pill = _pill(stage, frame, roadId, tile, open: open);
            final label = '${frame.name} | $roadId tile $tile ${open ? 'open' : 'closed'}';
            if (pill != _pill(stage, frame, roadId, tile, open: open)) failures.add('$label | rect changes per call');
            if ((pill.center - expected).distance > _fontSlackPx) failures.add('$label | not at the table anchor');
            if (stage.rect.intersect(pill) != pill) failures.add('$label | leaves the stage: $pill');
            final limit = stage.origin.dy + _stripLimitUnits * stage.unit;
            if (_withShadow(pill, stage).bottom > limit) failures.add('$label | reaches below y 925');
          }
        }
      }
    }
    expect(failures, isEmpty, reason: _reason('pill placement', failures));
  });

  test('the pill and its shadow miss the Plaza pill, the district name pills, the roofs and the HUD rooms', () {
    final failures = <String>[];
    for (final frame in _frames) {
      final stage = CityStage.fit(frame.size);
      final names = [
        for (final rect in cityNamePillRects(stage, phone: frame.phone, pixelRatio: frame.ratio))
          _withShadow(rect, stage),
      ];
      expect(
        names.length,
        frame.phone ? 1 : 5,
        reason: '${frame.name}: the Plaza pill, plus 4 districts off the phone',
      );
      final roofs = [for (final corner in cityDistrictBlocks.values) _roofOf(stage, corner)];
      final rooms = [for (final room in cityHudRooms) cityScreenRect(stage, room)];
      for (final roadId in cityRoadIds) {
        for (var tile = _firstGateTile; tile <= cityGateLastTile; tile++) {
          for (final open in [false, true]) {
            final pill = _withShadow(_pill(stage, frame, roadId, tile, open: open), stage);
            final label = '${frame.name} | $roadId tile $tile ${open ? 'open' : 'closed'}';
            for (final name in names) {
              if (pill.overlaps(name)) failures.add('$label | covers a name pill $name');
            }
            for (final roof in roofs) {
              if (_rectHitsPolygon(pill, roof)) failures.add('$label | sits on a roof zone $roof');
            }
            for (final room in rooms) {
              if (pill.overlaps(room)) failures.add('$label | reaches into the HUD room $room');
            }
          }
        }
      }
    }
    expect(failures, isEmpty, reason: _reason('pill over a name, roof or HUD room', failures));
  });

  test('phone frame: every badge digit is 12 physical px or more and its disc misses the gate pill and Plaza pill', () {
    final frame = _frames.last;
    final stage = CityStage.fit(frame.size);
    final plaza = _withShadow(cityPlazaPillRect(stage, phone: true, pixelRatio: frame.ratio), stage);
    final failures = <String>[];
    for (final roadId in cityRoadIds) {
      for (var tile = _firstGateTile; tile <= cityGateLastTile; tile++) {
        for (final open in [false, true]) {
          final pill = _withShadow(_pill(stage, frame, roadId, tile, open: open), stage);
          for (var others = 0; others <= _lastTile; others++) {
            for (final head in _heads(gateStateFor(roadId, tile, othersTile: others), stage)) {
              final badge = _badgeOf(head, frame);
              final font = cityBadgeFontPx(headRadius: head.radius, pixelRatio: frame.ratio);
              final label =
                  'gate $roadId tile $tile ${open ? 'open' : 'closed'} | others on $others | '
                  '${head.roadId} tile ${head.tile}';
              if (font * frame.ratio < cityBadgeMinFontPhysicalPx - _fontSlackPx) failures.add('$label | digit $font');
              if (badge.overlaps(pill)) failures.add('$label | badge covers the gate pill');
              if (badge.overlaps(plaza)) failures.add('$label | badge covers the Plaza pill');
            }
          }
        }
      }
    }
    expect(failures, isEmpty, reason: _reason('badge digit or disc', failures));
  });

  test('phone frame: no token head, seat ring or badge on any road tile 0-5 covers the Plaza pill', () {
    final frame = _frames.last;
    final stage = CityStage.fit(frame.size);
    final plaza = _withShadow(cityPlazaPillRect(stage, phone: true, pixelRatio: frame.ratio), stage);
    final failures = <String>[];
    for (final roadId in cityRoadIds) {
      for (var tile = 0; tile <= _lastTile; tile++) {
        final radius = cityTokenHeadUnits * stage.unit;
        final center = stage.centreOf(cityRoadCells[roadId]![tile]).translate(0, -radius * cityHeadRaiseShare);
        final head = (roadId: roadId, tile: tile, center: center, radius: radius);
        if (_ringHits(plaza, head)) failures.add('$roadId tile $tile | head or ring covers the Plaza pill');
        if (_badgeOf(head, frame).overlaps(plaza)) failures.add('$roadId tile $tile | badge covers the Plaza pill');
      }
    }
    expect(failures, isEmpty, reason: _reason('token over the phone Plaza pill', failures));
  });
}
