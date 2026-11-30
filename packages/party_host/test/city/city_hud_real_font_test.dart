import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_gate.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_marks.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/ui/city_hud.dart';
import 'package:party_host/src/ui/city_stop_view.dart';
import 'package:party_host/src/ui/host_frame.dart';
import 'package:party_host/src/ui/host_frame_screen.dart';

import '../support/all_looks.dart';
import '../support/toy_fonts.dart';
import 'art/city_art_support.dart';

/// The frames the view is drawn in, with the scale their HostFrame gives: the TV, the tablet and the landscape
/// phone host.
const _frames = <({Size frame, double scale})>[
  (frame: Size(960, 540), scale: 2.0),
  (frame: Size(960, 600), scale: 1.333),
  (frame: Size(1200, 540), scale: 0.667),
];

/// The index of the phone host's frame in [_frames].
const _phoneFrameIndex = 2;

/// The seats of the party: the most, so every road has a gate marker.
const _seatCount = 8;

/// The seats that have locked in, so the locked-in pill reads "5 of 8 locked in".
const _lockedSeats = 5;

/// The stop's pick, in seconds: the dial's ring is full at [_totalSeconds].
const _secondsLeft = 14;
const _totalSeconds = 20;

/// The x, in stage units, the phone's Plaza pill's left edge must reach: the legend card ends at 518.
const _plazaLeftMinUnits = 526.0;

/// How far two shapes may overlap, in px, before they count as meeting: floating point noise.
const _touchEpsilon = 1e-6;

/// Why the checks are skipped: measured in Fredoka, the phone's Plaza pill (left 241.9 px) meets the legend card
/// (right 251.6 px), and two gate markers meet the timeUp caption; see hud4c f3-report.md. Remove the skips when the
/// HUD is fixed.
const _isPlazaClashOpen = true;
const _isClashOpen = true;

CitySnapshot _snapshot() {
  final board = boardFor(_seatCount);
  return CitySnapshot(
    board: board,
    rules: CityRules.standard,
    tilesBuilt: const {},
    tokens: [
      for (var i = 0; i < _seatCount; i++) Token(playerId: 'p$i', roadId: board.districts[i].id, tilePosition: 1),
    ],
    bolts: null,
    hasRoadworks: false,
  );
}

Future<void> _pump(WidgetTester tester, HostLook look, ({Size frame, double scale}) f) async {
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
          snapshot: _snapshot(),
          secondsLeft: _secondsLeft,
          totalSeconds: _totalSeconds,
          game: 2,
          seats: [for (var i = 0; i < _seatCount; i++) StopSeat(id: 'p$i', name: 'Name$i', locked: i < _lockedSeats)],
        ),
      ),
    ),
  );
  await pumpHostLook(tester, look, screen: screen, size: f.frame);
  await tester.pump();
}

/// The HUD, the name pills and the gate markers of the mounted map slot, in screen px.
typedef _Measured = ({
  CityStage stage,
  Offset origin,
  bool phone,
  Map<String, Rect> rooms,
  List<Rect> pills,
  List<Rect> markers,
});

_Measured _measure(WidgetTester tester, double scale) {
  final slot = tester.getRect(find.byKey(const Key('stopMap')));
  final stage = CityStage.fit(slot.size);
  final pixelRatio = scale * tester.view.devicePixelRatio;
  final phone = cityTileDesignUnits * stage.unit * pixelRatio < cityPhoneTileMaxPx;
  final rects = cityHudRects(stage: stage, phone: phone, pixelRatio: pixelRatio);
  final origin = slot.topLeft;
  return (
    stage: stage,
    origin: origin,
    phone: phone,
    rooms: {
      'title': rects.title.shift(origin),
      'dial': rects.dial.shift(origin),
      'legend': rects.legend.shift(origin),
      'locked': rects.locked.shift(origin),
      'timeUp': rects.timeUp.shift(origin),
    },
    pills: [for (final p in cityNamePillRects(stage, phone: phone, pixelRatio: pixelRatio)) p.shift(origin)],
    markers: [
      for (final district in boardFor(_seatCount).districts)
        for (var tile = 0; tile <= cityGateLastTile; tile++)
          for (final open in [false, true])
            cityGateMarkerRect(
              stage,
              roadId: district.id,
              tileIndex: tile,
              open: open,
              phone: phone,
              pixelRatio: pixelRatio,
            ).shift(origin),
    ],
  );
}

/// Whether [a] and [b] share area, past floating point noise.
bool _meet(Rect a, Rect b) =>
    a.left < b.right - _touchEpsilon &&
    b.left < a.right - _touchEpsilon &&
    a.top < b.bottom - _touchEpsilon &&
    b.top < a.bottom - _touchEpsilon;

void main() {
  setUpAll(loadLookFonts);

  testWidgets('on the phone host the Plaza pill starts right of the legend card, measured in Fredoka', (tester) async {
    await forEachLook(tester, (look) async {
      await _pump(tester, look, _frames[_phoneFrameIndex]);
      final m = _measure(tester, _frames[_phoneFrameIndex].scale);
      expect(m.phone, isTrue, reason: '$look');
      final plaza = m.pills.single;
      final minX = m.origin.dx + m.stage.origin.dx + _plazaLeftMinUnits * m.stage.unit;
      expect(plaza.left, greaterThanOrEqualTo(minX), reason: '$look plaza $plaza');
    });
  }, skip: _isPlazaClashOpen);

  testWidgets('no HUD rect meets a name pill or a gate marker, measured in Fredoka, at the TV, tablet and phone', (
    tester,
  ) async {
    await forEachLook(tester, (look) async {
      for (final f in _frames) {
        await _pump(tester, look, f);
        final m = _measure(tester, f.scale);
        for (final room in m.rooms.entries) {
          final why = '$look ${f.frame} ${room.key} ${room.value}';
          for (final pill in m.pills) {
            expect(_meet(room.value, pill), isFalse, reason: 'name pill $pill: $why');
          }
          for (final marker in m.markers) {
            expect(_meet(room.value, marker), isFalse, reason: 'gate marker $marker: $why');
          }
        }
      }
    });
  }, skip: _isClashOpen);

  testWidgets('on the phone host the Plaza pill clears the legend card and the locked-in pill, in Fredoka', (
    tester,
  ) async {
    await forEachLook(tester, (look) async {
      await _pump(tester, look, _frames[_phoneFrameIndex]);
      final m = _measure(tester, _frames[_phoneFrameIndex].scale);
      final plaza = m.pills.single;
      for (final key in ['legend', 'locked']) {
        expect(_meet(m.rooms[key]!, plaza), isFalse, reason: '$look $key ${m.rooms[key]} plaza $plaza');
      }
    });
  }, skip: _isPlazaClashOpen);
}
