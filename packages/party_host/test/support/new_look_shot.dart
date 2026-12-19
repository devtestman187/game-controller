import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart' show CustomPaint, CustomPainter, Widget;
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show CityMapView;
import 'package:party_host/src/city/art/city_overlay_painter.dart' show CityOverlayPainter;
import 'package:party_host/src/city/art/city_painter.dart' show CityPainter;
import 'package:party_host/src/look_providers.dart' show lookSettingsProvider;
import 'package:party_host/src/look_settings.dart' show MapTime;
import 'package:party_host/src/night/city_board_time_root.dart' show CityBoardTimeRoot;

/// `1` draws the map-home pictures with the New look (test) switch on, as a device with the switch on shows them. Without
/// it they show the old flat map.
const _newLookVariable = 'MAPHOME_SHOTS_NEW_LOOK';

/// `day` or `night`: the Map setting of the pictures. Without it they keep the default.
const _timeVariable = 'MAPHOME_SHOTS_TIME';

/// The most tries, [_loadWait] each, that the bundled sprites get to load.
const _loadTries = 100;
const _loadWait = Duration(milliseconds: 100);

/// Longer than the map's ease between day and night.
const _easeTime = Duration(seconds: 2);

/// [child] under the coming game's time, as the apps mount it, when the pictures ask for a time; else [child] itself, so
/// an ordinary test run never depends on the clock.
Widget shotBoardTime(Widget child) =>
    Platform.environment[_timeVariable] == null ? child : CityBoardTimeRoot(child: child);

/// Puts the map on screen into the look the environment asks for, and waits until its sprites are drawn. Fails when they
/// never are, so a picture can't show the old look by mistake.
Future<void> settleShotLook(WidgetTester tester) async {
  final map = find.byType(CityMapView);
  if (map.evaluate().isEmpty) return;
  final settings = ProviderScope.containerOf(tester.element(map.first)).read(lookSettingsProvider.notifier);
  final time = Platform.environment[_timeVariable];
  if (time != null) {
    settings.setMapTime(MapTime.values.byName(time));
    await tester.pump();
    await tester.pump(_easeTime);
  }
  if (Platform.environment[_newLookVariable] != '1') return;
  // The bundle keeps its answers from the test before, whose clock has stopped: they would never arrive here.
  rootBundle.clear();
  settings.setNewLook(true);
  Finder painted(bool Function(CustomPainter painter) test) => find.byWidgetPredicate(
    (widget) =>
        widget is CustomPaint && [widget.painter, widget.foregroundPainter].nonNulls.any((painter) => test(painter)),
  );
  final board = painted((p) => p is CityPainter && p.houseSprites != null && p.propSprites != null);
  final pawns = painted((p) => p is CityOverlayPainter && p.pawns != null);
  bool loaded() => board.evaluate().isNotEmpty && pawns.evaluate().isNotEmpty;
  for (var i = 0; i < _loadTries && !loaded(); i++) {
    await tester.runAsync(() => Future<void>.delayed(_loadWait));
    await tester.pump();
  }
  expect(board, findsWidgets, reason: 'the New look houses and props are drawn');
  expect(pawns, findsWidgets, reason: 'the New look pawns are drawn');
}
