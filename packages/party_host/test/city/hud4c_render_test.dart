import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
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
import '../support/toy_fonts.dart';
import 'art/city_art_support.dart';

/// The environment variable that names the folder the PNGs and the overlap lines go to, and the folder used without it.
const _renderDirVariable = 'HUD4C_RENDER_DIR';
const _defaultRenderDir = 'E:/AI/m17-scoping/hud4c-renders';

/// The overlap file's name in the render folder.
const _overlapFile = 'hud4c-overlap.txt';

/// One frame: its name for the file, its size and the scale its HostFrame gives (the TV, the tablet and the landscape
/// phone host).
typedef _Frame = ({String name, Size frame, double scale});

const _frames = <_Frame>[
  (name: 'tv', frame: Size(960, 540), scale: 2.0),
  (name: 'tablet', frame: Size(960, 600), scale: 1.333),
  (name: 'phone', frame: Size(1200, 540), scale: 0.667),
];

const _fewSeats = 4;
const _fullSeats = 8;

/// The seats that have locked in with 4 and with 8 seats, so some are locked and some are not.
const _lockedOfFew = 2;
const _lockedOfFull = 5;

/// The dial's seconds left; the stop's length is the view's default (the stop code's 30 s).
const _secondsLeft = 14;

/// The Bolts strip's top edge in stage units: the board's bottom vertex is 918, the strip starts here.
const _stripTopUnits = 930.0;

/// The stop's game number shown in the title.
const _game = 2;

final _boundaryKey = GlobalKey();

/// The overlap lines, one per PNG.
final _lines = <String>[];

/// The folder the files are written to, made when missing, or null when it cannot be made.
Directory? _renderDir() {
  final directory = Directory(Platform.environment[_renderDirVariable] ?? _defaultRenderDir);
  try {
    directory.createSync(recursive: true);
    return directory;
  } on FileSystemException {
    // The folder is a convenience for the owner; without it the test still renders and checks.
    return null;
  }
}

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

List<StopSeat> _seats(int count) {
  final locked = count == _fullSeats ? _lockedOfFull : _lockedOfFew;
  return [for (var i = 0; i < count; i++) StopSeat(id: 'p$i', name: 'Name$i', locked: i < locked)];
}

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

/// Mounts the stop view in the host frame body, inside the boundary the PNG is taken from.
Future<void> _pump(
  WidgetTester tester,
  _Frame f,
  int seats, {
  required bool isRevealed,
  required bool hasBanner,
}) async {
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetDevicePixelRatio);
  final screen = HostFrameInfo(
    scale: f.scale,
    frame: f.frame,
    child: RepaintBoundary(
      key: _boundaryKey,
      child: SizedBox.fromSize(
        size: f.frame,
        child: HostFrameScreen(
          title: 'Stop',
          body: CityStopView(
            snapshot: _snapshot(seats),
            secondsLeft: _secondsLeft,
            game: _game,
            seats: _seats(seats),
            reveal: isRevealed ? _reveals(seats) : null,
            banner: hasBanner ? _banner() : null,
          ),
        ),
      ),
    ),
  );
  await pumpHostLook(tester, HostLook.tv, screen: screen, size: f.frame);
  await tester.pump();
}

/// Takes the PNG of the boundary and writes it to [directory] when there is one.
Future<void> _save(WidgetTester tester, Directory? directory, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_boundaryKey));
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    if (directory != null) await File('${directory.path}/$name.png').writeAsBytes(bytes);
  });
}

String _rect(Rect r) =>
    '(${r.left.toStringAsFixed(1)},${r.top.toStringAsFixed(1)},'
    '${r.width.toStringAsFixed(1)}x${r.height.toStringAsFixed(1)})';

/// Checks the HUD rooms against the slot and the strip, and returns the overlap line for [file].
String _checkRooms(WidgetTester tester, _Frame f, String file) {
  final slot = tester.getRect(find.byKey(const Key('stopMap')));
  final stage = CityStage.fit(slot.size);
  final pixelRatio = f.scale * tester.view.devicePixelRatio;
  final phone = cityTileDesignUnits * stage.unit * pixelRatio < cityPhoneTileMaxPx;
  final rects = cityHudRects(stage: stage, phone: phone);
  final rooms = {
    'title': rects.title.shift(slot.topLeft),
    'dial': rects.dial.shift(slot.topLeft),
    'legend': rects.legend.shift(slot.topLeft),
    'locked': rects.locked.shift(slot.topLeft),
  };
  final strip = Rect.fromLTWH(
    slot.left + stage.origin.dx,
    slot.top + stage.origin.dy + _stripTopUnits * stage.unit,
    cityStageWidth * stage.unit,
    (cityStageHeight - _stripTopUnits) * stage.unit,
  );
  for (final room in rooms.entries) {
    final inSlot = slot.contains(room.value.topLeft) && slot.contains(room.value.bottomRight);
    expect(inSlot, isTrue, reason: '$file ${room.key} leaves the slot $slot: ${room.value}');
    expect(room.value.overlaps(strip), isFalse, reason: '$file ${room.key} meets the Bolts strip $strip');
  }
  final pills = cityNamePillRects(stage, phone: phone, pixelRatio: pixelRatio).map((p) => _rect(p.shift(slot.topLeft)));
  return '$file title=${_rect(rooms['title']!)} dial=${_rect(rooms['dial']!)} legend=${_rect(rooms['legend']!)} '
      'locked=${_rect(rooms['locked']!)} pills=${pills.join(' ')}';
}

/// Draws one picture: pumps, checks, saves, and adds its overlap line.
Future<void> _frame(
  WidgetTester tester,
  Directory? directory,
  _Frame f,
  int seats,
  String kind, {
  required List<Object> raised,
}) async {
  final file = 'hud-$seats-${f.name}-$kind';
  await _pump(tester, f, seats, isRevealed: kind == 'reveal', hasBanner: kind == 'banner');
  expect(find.byKey(const Key('stopTimer')), findsOneWidget, reason: '$file dial digits');
  _lines.add(_checkRooms(tester, f, file));
  await _save(tester, directory, file);
  expect(raised, isEmpty, reason: '$file FlutterError: $raised');
}

void main() {
  setUpAll(loadLookFonts);

  testWidgets(
    'renders the HUD frames at 4 and 8 seats and fails on an overflow, a FlutterError or a HUD rect on the strip',
    (tester) async {
      final directory = _renderDir();
      _lines.clear();
      final raised = <Object>[];
      final previous = FlutterError.onError;
      FlutterError.onError = (details) => raised.add(details.exception);
      addTearDown(() => FlutterError.onError = previous);
      for (final f in _frames) {
        for (final seats in [_fewSeats, _fullSeats]) {
          await _frame(tester, directory, f, seats, 'open', raised: raised);
          await _frame(tester, directory, f, seats, 'reveal', raised: raised);
          if (seats == _fullSeats) await _frame(tester, directory, f, seats, 'banner', raised: raised);
        }
      }
      expect(tester.takeException(), isNull, reason: 'exception at the end');
      if (directory != null) {
        await tester.runAsync(() => File('${directory.path}/$_overlapFile').writeAsString('${_lines.join('\n')}\n'));
      }
      expect(_lines, hasLength(_frames.length * 5));
    },
  );
}
