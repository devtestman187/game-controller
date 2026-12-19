import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show CityMapView;
import 'package:party_host/src/city/art/city_grid.dart'
    show CityCamera, cityCellCentreUnits, cityRoadCells, cityTileUnits;
import 'package:party_host/src/city/board.dart' show Gate, GateKind;
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_settings.dart' show NightPicker;

import '../support/all_looks.dart';
import '../support/countdown_rig.dart';
import '../support/new_look_shot.dart';
import '../support/toy_fonts.dart';
import '../systest/city_rig.dart';
import '../systest/maphome_tv_support.dart' show everyoneSaves, gameScreenOverrides, mountInDevice, playGame;
import '../systest/systest_support.dart' show systestWidgets;

/// The pictures of the map-home Part A close-out (A7): the host phone's stop on the shared rail at 844x390 and 640x360,
/// true size (pixel ratio 1), for comparing with the maphome mockups. The pictures are written only when the environment
/// variable [_folderVariable] names a folder; a normal run skips this file.
const _folderVariable = 'MAPHOME_SHOTS_DIR';

/// The two phone sizes and the suffix their file names carry.
const _sizes = <({Size device, String suffix})>[
  (device: Size(844, 390), suffix: ''),
  (device: Size(640, 360), suffix: '-640'),
];

/// The seats' names in the pictures: short child-like names, and one 10-letter name (the longest a nickname keeps).
const _crewNames = ['Mia', 'Maximilian', 'Ava', 'Leo', 'Zed', 'Kim', 'Ivy', 'Tess'];

/// The Bolts the host seat holds in the pictures (the mockups' 12).
const _bolts = 12;

/// The tiles the host seat has built before the gate and token pictures, so its token stands out on the road.
const _built = 2;

final _folder = Platform.environment[_folderVariable];

/// Writes the screen as it is drawn to `<folder>/<name>.png` at pixel ratio 1.
Future<void> _shot(WidgetTester tester, Size device, String name) async {
  await tester.pump();
  await settleShotLook(tester);
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & device);
    final png = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    final directory = Directory(_folder!)..createSync(recursive: true);
    await File('${directory.path}/$name.png').writeAsBytes(png);
  });
}

/// The host seat funded to [_bolts], with [built] tiles built.
void _fund(CityNight night, {int built = 0}) {
  while (night.bolts('p1') < _bolts) {
    night.saveBolts('p1');
  }
  if (built > 0) night.build('p1', built);
}

/// Where tile [index] of road [roadId] is on the screen under [camera], plus [lift] up for a token's head.
Offset _at(WidgetTester tester, String roadId, int index, {double lift = 0}) {
  final camera = tester.widget<CityMapView>(find.byType(CityMapView)).camera!;
  return _onScreen(tester, camera, roadId, index, lift);
}

Offset _onScreen(WidgetTester tester, CityCamera camera, String roadId, int index, double lift) {
  final unit = camera.tileWidth / cityTileUnits;
  final foot = camera.at + (cityCellCentreUnits(cityRoadCells[roadId]![index]) - camera.focus) * unit;
  final up = lift == 0 ? 0.0 : math.max(30 * unit, 12.0) * lift;
  return tester.renderObject<RenderBox>(find.byType(CityMapView)).localToGlobal(foot - Offset(0, up));
}

void main() {
  setUpAll(loadLookFonts);
  setUpAll(loadMaterialIcons);

  for (final size in _sizes) {
    final device = size.device;
    final suffix = size.suffix;

    testWidgets('P1: the host phone stop on the rail, 4 players, Build 2 picked, at ${device.width.toInt()}', (
      tester,
    ) async {
      final rig = await mountCountdown(
        tester,
        device: device,
        look: HostLook.menu,
        host: HostSeat.phone,
        prepare: _fund,
        names: _crewNames,
      );
      await tester.tap(find.byKey(const Key('railBuild')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('railBuild')));
      await _shot(tester, device, 'P1-host-stop$suffix');
      await rig.unmount(tester);
    }, skip: _folder == null);

    testWidgets('P1b: 8 players, zoomed and whole city, at ${device.width.toInt()}', (tester) async {
      final rig = await mountCountdown(
        tester,
        device: device,
        look: HostLook.menu,
        players: 8,
        host: HostSeat.phone,
        prepare: _fund,
        names: _crewNames,
      );
      await tester.tap(find.byKey(const Key('railBuild')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('railBuild')));
      await _shot(tester, device, 'P1b-host-8p-zoom$suffix');
      await tester.tap(find.byKey(const Key('mapZoomToggle')));
      await tester.pump();
      await _shot(tester, device, 'P1b-host-8p-whole$suffix');
      await rig.unmount(tester);
    }, skip: _folder == null);

    testWidgets('P2: tap card on the own token, at ${device.width.toInt()}', (tester) async {
      final rig = await mountCountdown(
        tester,
        device: device,
        look: HostLook.menu,
        host: HostSeat.phone,
        prepare: (night) => _fund(night, built: _built),
        names: _crewNames,
      );
      final token = rig.container.read(cityNightProvider)!.tokenOf('p1')!;
      await tester.tapAt(_at(tester, token.roadId, token.tilePosition, lift: 1.2));
      await _shot(tester, device, 'P2-tap-token$suffix');
      await rig.unmount(tester);
    }, skip: _folder == null);

    testWidgets('P2: tap card on the gate, at ${device.width.toInt()}', (tester) async {
      final rig = await mountCountdown(
        tester,
        device: device,
        look: HostLook.menu,
        host: HostSeat.phone,
        prepare: (night) {
          _fund(night, built: _built);
          final token = night.tokenOf('p1')!;
          night.board.placeGate(
            Gate(roadId: token.roadId, tileIndex: night.tilesBuilt('p1'), kind: GateKind.brokenBridge),
          );
        },
        names: _crewNames,
      );
      final gate = rig.container.read(cityNightProvider)!.board.gate!;
      await tester.tapAt(_at(tester, gate.roadId, gate.tileIndex));
      await _shot(tester, device, 'P2-tap-gate$suffix');
      await rig.unmount(tester);
    }, skip: _folder == null);

    // The host phone between games (B8): P3 where the night picks the game, P3b where the host picks, the same at eight
    // players, and the final map with its one Back to games button.
    for (final (name, picker, phones, games) in [
      ('P3-host-home', NightPicker.shuffle, 3, 1),
      ('P3b-host-home-picker', NightPicker.host, 3, 1),
      ('P3-host-home-8p', NightPicker.shuffle, 7, 1),
      ('P3-host-final', NightPicker.shuffle, 3, 5),
    ]) {
      systestWidgets('$name: the host phone between games, at ${device.width.toInt()}', (tester) async {
        final rig = await CityRig.open(tester, remotePhones: phones, picker: picker, overrides: gameScreenOverrides());
        await mountInDevice(tester, rig.container, device);
        for (var game = 1; game <= games; game++) {
          await playGame(rig, game);
          await rig.finishStop(game, picks: everyoneSaves(rig));
        }
        await tester.pump(const Duration(milliseconds: 300));
        await _shot(tester, device, '$name$suffix');
        await tester.pumpWidget(const SizedBox.shrink());
      }, skip: _folder == null);
    }

    testWidgets('the stop countdown digit on the host phone, at ${device.width.toInt()}', (tester) async {
      final rig = await mountCountdown(
        tester,
        device: device,
        look: HostLook.menu,
        host: HostSeat.phone,
        names: _crewNames,
      );
      await rig.lockEveryone(tester);
      await _shot(tester, device, 'P1-host-countdown-digit$suffix');
      await rig.unmount(tester);
    }, skip: _folder == null);
  }
}
