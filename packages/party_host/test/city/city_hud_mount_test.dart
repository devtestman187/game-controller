import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_gate.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_marks.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/ui/city_hud.dart';
import 'package:party_host/src/ui/city_stop_view.dart';
import 'package:party_host/src/ui/gate_banner.dart';
import 'package:party_host/src/ui/host_frame.dart';
import 'package:party_host/src/ui/host_frame_screen.dart';

import '../support/all_looks.dart';
import 'art/city_art_support.dart';

/// The frames the view is drawn in, with the scale their HostFrame gives: the TV, the tablet and the landscape
/// phone host.
const _frames = <({Size frame, double scale})>[
  (frame: Size(960, 540), scale: 2.0),
  (frame: Size(960, 600), scale: 1.333),
  (frame: Size(1200, 540), scale: 0.667),
];

/// The party sizes tried: the least and the most seats.
const _seatCounts = [4, 8];

/// The Bolts strip's top edge in stage units: the board's bottom vertex is 918, the strip starts here.
const _stripTopUnits = 930.0;

/// Half the width of the phone's Plaza name pill with Fredoka, in stage units. The test font (Ahem) draws a box per
/// letter, far wider than Fredoka, so the phone's pill is taken at this width around its center, as
/// city_marks_test.dart does.
const _fredokaPlazaHalfWidthUnits = 144.0;

/// The share of a gate marker's width Fredoka gives it against the test font: the text is about half as wide, the
/// icon and the padding stay, so the pill is about 0.6 of the Ahem pill. An estimate, as the Plaza pill's half width.
const _fredokaMarkerWidthShare = 0.6;

/// How far two shapes may overlap, in px, before they count as meeting: floating point noise.
const _touchEpsilon = 1e-6;

/// The seats that have locked in with 8 seats, so the pill reads "5 of 8 locked in".
const _lockedOfEight = 5;

/// The seats that have locked in with 4 seats.
const _lockedOfFour = 2;

/// The stop's pick, in seconds: the dial's ring is full at [_totalSeconds].
const _secondsLeft = 14;
const _totalSeconds = 20;

CitySnapshot _snapshot(int seats) {
  final board = boardFor(seats);
  return CitySnapshot(
    board: board,
    rules: CityRules.standard,
    tilesBuilt: const {},
    tokens: [for (var i = 0; i < seats; i++) Token(playerId: 'p$i', roadId: board.districts[i].id, tilePosition: 1)],
    bolts: null,
    hasRoadworks: false,
  );
}

int _lockedOf(int seats) => seats == _seatCounts.last ? _lockedOfEight : _lockedOfFour;

List<StopSeat> _seats(int count) => [
  for (var i = 0; i < count; i++) StopSeat(id: 'p$i', name: 'Name$i', locked: i < _lockedOf(count)),
];

/// A reveal for every seat: each one saved.
List<StopReveal> _reveals(int count) => [
  for (var i = 0; i < count; i++) StopReveal(playerId: 'p$i', builds: 0, saved: true, byDefault: false),
];

Widget _banner() => const GateBanner(
  key: Key('gateBanner'),
  headline: 'Mia picks a rival to gate',
  why: 'Every gate round, the winner of the last round picks one rival to hold up on the road.',
  dotColor: Color(0xFF2FCB74),
  maxWhyLines: 1,
);

Future<void> _pump(
  WidgetTester tester,
  HostLook look,
  ({Size frame, double scale}) f,
  int seats, {
  bool isRevealed = false,
  bool hasBanner = false,
}) async {
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetDevicePixelRatio);
  final screen = HostFrameInfo(
    scale: f.scale,
    frame: f.frame,
    child: SizedBox.fromSize(
      size: f.frame,
      child: HostFrameScreen(
        title: 'Stop',
        body: CityStopView(
          snapshot: _snapshot(seats),
          secondsLeft: _secondsLeft,
          totalSeconds: _totalSeconds,
          game: 2,
          seats: _seats(seats),
          reveal: isRevealed ? _reveals(seats) : null,
          banner: hasBanner ? _banner() : null,
        ),
      ),
    ),
  );
  await pumpHostLook(tester, look, screen: screen, size: f.frame);
  await tester.pump();
}

/// Whether [rect] and the convex [polygon] share area (separating axis test).
bool _meets(Rect rect, List<Offset> polygon) {
  final corners = [rect.topLeft, rect.topRight, rect.bottomRight, rect.bottomLeft];
  final axes = <Offset>[const Offset(1, 0), const Offset(0, 1)];
  for (var i = 0; i < polygon.length; i++) {
    final edge = polygon[(i + 1) % polygon.length] - polygon[i];
    axes.add(Offset(-edge.dy, edge.dx));
  }
  for (final axis in axes) {
    double lo(List<Offset> points) =>
        points.map((p) => p.dx * axis.dx + p.dy * axis.dy).reduce((a, b) => a < b ? a : b);
    double hi(List<Offset> points) =>
        points.map((p) => p.dx * axis.dx + p.dy * axis.dy).reduce((a, b) => a > b ? a : b);
    final length = axis.distance;
    if (hi(corners) <= lo(polygon) + _touchEpsilon * length || hi(polygon) <= lo(corners) + _touchEpsilon * length) {
      return false;
    }
  }
  return true;
}

/// The HUD's rooms as the mounted map slot places them, in screen px: the slot's own stage, shifted by its origin.
({Rect slot, CityStage stage, bool phone, double pixelRatio, Map<String, Rect> rooms}) _mounted(
  WidgetTester tester,
  double scale,
) {
  final slot = tester.getRect(find.byKey(const Key('stopMap')));
  final stage = CityStage.fit(slot.size);
  final pixelRatio = scale * tester.view.devicePixelRatio;
  final phone = cityTileDesignUnits * stage.unit * pixelRatio < cityPhoneTileMaxPx;
  final rects = cityHudRects(stage: stage, phone: phone, pixelRatio: pixelRatio);
  final rooms = {
    'title': rects.title.shift(slot.topLeft),
    'dial': rects.dial.shift(slot.topLeft),
    'legend': rects.legend.shift(slot.topLeft),
    'locked': rects.locked.shift(slot.topLeft),
    'timeUp': rects.timeUp.shift(slot.topLeft),
  };
  return (slot: slot, stage: stage, phone: phone, pixelRatio: pixelRatio, rooms: rooms);
}

/// The name pills on the screen: the phone's Plaza pill at its Fredoka width, every pill as drawn otherwise.
List<Rect> _pills(CityStage stage, Offset origin, {required bool phone, required double pixelRatio}) {
  final pills = cityNamePillRects(stage, phone: phone, pixelRatio: pixelRatio);
  return [
    for (final pill in pills)
      (phone
              ? Rect.fromCenter(
                  center: pill.center,
                  width: 2 * _fredokaPlazaHalfWidthUnits * stage.unit,
                  height: pill.height,
                )
              : pill)
          .shift(origin),
  ];
}

/// The gate marker pills a gate could show on any road tile of the [seats]-seat board, open or closed.
List<Rect> _gateMarkers(CityStage stage, Offset origin, int seats, {required bool phone, required double pixelRatio}) =>
    [
      for (final district in boardFor(seats).districts)
        for (var tile = 0; tile <= cityGateLastTile; tile++)
          for (final open in [false, true])
            _fredokaWide(
              cityGateMarkerRect(
                stage,
                roadId: district.id,
                tileIndex: tile,
                open: open,
                phone: phone,
                pixelRatio: pixelRatio,
              ),
            ).shift(origin),
    ];

/// [marker] narrowed around its center to the width Fredoka gives it, from the test font's width.
Rect _fredokaWide(Rect marker) =>
    Rect.fromCenter(center: marker.center, width: marker.width * _fredokaMarkerWidthShare, height: marker.height);

void main() {
  testWidgets(
    'the HUD rooms in the map slot keep clear of every tile, the strip, the name pills and the gate markers',
    (tester) async {
      await forEachLook(tester, (look) async {
        for (final f in _frames) {
          for (final seats in _seatCounts) {
            for (final isRevealed in [false, true]) {
              await _pump(tester, look, f, seats, isRevealed: isRevealed);
              final m = _mounted(tester, f.scale);
              final strip = Rect.fromLTWH(
                m.slot.left + m.stage.origin.dx,
                m.slot.top + m.stage.origin.dy + _stripTopUnits * m.stage.unit,
                cityStageWidth * m.stage.unit,
                (cityStageHeight - _stripTopUnits) * m.stage.unit,
              );
              final pills = _pills(m.stage, m.slot.topLeft, phone: m.phone, pixelRatio: m.pixelRatio);
              final markers = _gateMarkers(m.stage, m.slot.topLeft, seats, phone: m.phone, pixelRatio: m.pixelRatio);
              final stageRect = m.stage.rect.shift(m.slot.topLeft);
              for (final room in m.rooms.entries) {
                final rect = room.value;
                final why = '$look ${f.frame} $seats seats revealed=$isRevealed ${room.key} $rect';
                expect(
                  m.slot.contains(rect.topLeft) && m.slot.contains(rect.bottomRight),
                  isTrue,
                  reason: 'slot: $why',
                );
                expect(stageRect.contains(rect.topLeft) && stageRect.contains(rect.bottomRight), isTrue, reason: why);
                expect(rect.overlaps(strip), isFalse, reason: 'strip: $why');
                for (final pill in pills) {
                  expect(rect.overlaps(pill), isFalse, reason: 'name pill $pill: $why');
                }
                // The caption is not one of the four pieces; the test font draws a gate marker's text far wider than
                // Fredoka, so a marker's width says nothing against the caption beside the board's top.
                for (final marker in room.key == 'timeUp' ? const <Rect>[] : markers) {
                  expect(rect.overlaps(marker), isFalse, reason: 'gate marker $marker: $why');
                }
                for (var gx = 0; gx < cityGridSide; gx++) {
                  for (var gy = 0; gy < cityGridSide; gy++) {
                    final diamond = [for (final p in m.stage.diamond((gx: gx, gy: gy))) p + m.slot.topLeft];
                    expect(_meets(rect, diamond), isFalse, reason: 'tile $gx,$gy: $why');
                  }
                }
              }
              expect(tester.takeException(), isNull, reason: '$look ${f.frame} $seats seats');
            }
          }
        }
      });
    },
  );

  testWidgets('the dial digits stopTimer are found once, in the map slot, open or revealed', (tester) async {
    await forEachLook(tester, (look) async {
      for (final f in _frames) {
        for (final isRevealed in [false, true]) {
          await _pump(tester, look, f, _seatCounts.last, isRevealed: isRevealed);
          final why = '$look ${f.frame} revealed=$isRevealed';
          expect(find.byKey(const Key('stopTimer')), findsOneWidget, reason: why);
          final slot = tester.getRect(find.byKey(const Key('stopMap')));
          expect(slot.contains(tester.getRect(find.byKey(const Key('stopTimer'))).center), isTrue, reason: why);
        }
      }
    });
  });

  testWidgets('with 5 of 8 seats locked in the pill reads 5 of 8 locked in, and 2 of 4 with 4 seats', (tester) async {
    await forEachLook(tester, (look) async {
      for (final f in _frames) {
        await _pump(tester, look, f, 8);
        expect(find.text('5 of 8 locked in'), findsOneWidget, reason: '$look ${f.frame}');
        await _pump(tester, look, f, 4);
        expect(find.text('2 of 4 locked in'), findsOneWidget, reason: '$look ${f.frame}');
      }
    });
  });

  testWidgets('with a banner above the map every HUD room lies below the banner', (tester) async {
    await forEachLook(tester, (look) async {
      for (final f in _frames) {
        for (final seats in _seatCounts) {
          await _pump(tester, look, f, seats, hasBanner: true);
          final banner = tester.getRect(find.byKey(const Key('gateBanner')));
          final m = _mounted(tester, f.scale);
          expect(m.slot.top, greaterThanOrEqualTo(banner.bottom), reason: '$look ${f.frame} $seats seats slot');
          for (final room in m.rooms.entries) {
            expect(room.value.top, greaterThanOrEqualTo(banner.bottom), reason: '$look ${f.frame} ${room.key}');
          }
          expect(find.byType(CityMapView), findsOneWidget, reason: '$look ${f.frame}');
          expect(tester.takeException(), isNull, reason: '$look ${f.frame}');
        }
      }
    });
  });
}
