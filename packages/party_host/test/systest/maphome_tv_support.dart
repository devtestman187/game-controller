import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/gate_round.dart' show gateRivals;
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/testing.dart' show FakeHostService, sampleState;

import '../support/all_looks.dart';
import 'city_rig.dart';

// The shared pieces of the map-home Part B play tests (maphome_tv_test.dart, maphome_flow_test.dart).

/// The providers a game's own screen needs on top of the rig's, so a picked game can open: the host service the screens
/// read, as pumpHost gives it.
List<Override> gameScreenOverrides() => [hostServiceProvider.overrideWithValue(FakeHostService(sampleState()))];

/// The finder of the widget with the key [name].
Finder key(String name) => find.byKey(Key(name));

/// Every rank or corner line, whoever it names.
Finder get anyMapHomeLine => find.byWidgetPredicate((w) {
  final k = w.key;
  return k is ValueKey<String> && k.value.startsWith('mapHomeLine-');
});

/// The TV's screen: a 960x540 frame drawn at scale 2.
const tvDevice = Size(1920, 1080);

/// A City Rush night on a TV host with [players] remote phones and no local player, the scoreboard screen drawn in the
/// real host frame of a [device] px screen (the TV by default).
Future<CityRig> openTv(
  WidgetTester tester,
  int players, {
  NightPicker picker = NightPicker.host,
  Size device = tvDevice,
  List<Override> overrides = const [],
}) async {
  final rig = await CityRig.open(
    tester,
    remotePhones: players,
    localPlayer: false,
    look: HostLook.tv,
    picker: picker,
    overrides: overrides,
  );
  await mountInDevice(tester, rig.container, device);
  return rig;
}

/// Plays game [game]: the seats place in seat order and the stop opens; at the gate game the first seat (the sole
/// winner) gates the first rival it is offered.
Future<void> playGame(CityRig rig, int game) async {
  await rig.play(rig.solo({for (final (i, id) in rig.seats.indexed) id: rig.seats.length - i}));
  final controller = rig.container.read(cityStopProvider)!.controller;
  if (controller.isGatePick) {
    await rig.gatePick(rig.seats.first, gateRivals(rig.night, rig.seats.first).first);
  }
}

/// Every seat saves, so no tile is built and the next game's stop is as rich as the last.
Map<String, String> everyoneSaves(CityRig rig) => {for (final id in rig.seats) id: stopSaveId};

/// Plays games 1 to [last] - 1 whole and game [last] up to its stop (the stop is running when this returns).
Future<void> playUpToStop(WidgetTester tester, CityRig rig, int last) async {
  for (var game = 1; game < last; game++) {
    await playGame(rig, game);
    await rig.finishStop(game, picks: everyoneSaves(rig));
  }
  await playGame(rig, last);
  await tester.pump();
}

/// The room every road tile takes on screen, as the map draws it now: the middle half of each tile's box, so an
/// element that only touches the corner of a diamond is not "on" the tile.
List<Rect> roadTileRects(WidgetTester tester) {
  final finder = find.byType(CityMapView);
  final view = tester.widget<CityMapView>(finder);
  final box = tester.renderObject<RenderBox>(finder);
  final layout = CityLayout.compute(
    size: box.size,
    board: view.snapshot.board,
    rules: view.snapshot.rules,
    camera: view.camera,
  );
  return [
    for (final district in view.snapshot.board.districts)
      for (var i = 0; i < district.road.length; i++)
        () {
          final local = layout.tileRect(district.id, i);
          final onScreen = Rect.fromPoints(box.localToGlobal(local.topLeft), box.localToGlobal(local.bottomRight));
          return Rect.fromCenter(center: onScreen.center, width: onScreen.width / 2, height: onScreen.height / 2);
        }(),
  ];
}

/// Fails when any of [finders] draws over a road tile of the map.
void expectNoTileUnder(WidgetTester tester, Map<String, Finder> finders) {
  final tiles = roadTileRects(tester);
  for (final MapEntry(key: name, value: finder) in finders.entries) {
    for (final element in finder.evaluate()) {
      final rect = tester.getRect(find.byElementPredicate((e) => e == element));
      for (final tile in tiles) {
        expect(rect.overlaps(tile), isFalse, reason: '$name $rect covers a road tile $tile');
      }
    }
  }
}

/// The player ids of the lines on screen, top to bottom (left to right on a level).
List<String> lineOrder(WidgetTester tester) {
  final ids = <(String, Rect)>[];
  for (final element in anyMapHomeLine.evaluate()) {
    final id = (element.widget.key! as ValueKey<String>).value.substring('mapHomeLine-'.length);
    ids.add((id, tester.getRect(find.byElementPredicate((e) => e == element))));
  }
  ids.sort((a, b) {
    final byTop = a.$2.top.compareTo(b.$2.top);
    return byTop != 0 ? byTop : a.$2.left.compareTo(b.$2.left);
  });
  return [for (final (id, _) in ids) id];
}

/// Mounts the scoreboard screen of [container] in the real host frame of a device [device] px big (the frame, its
/// scale and Thumby's spot follow from it, as in the app).
Future<void> mountInDevice(WidgetTester tester, ProviderContainer container, Size device) async {
  tester.view.physicalSize = device;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const ToyStillSky(child: _DeviceApp()),
    ),
  );
  await tester.pump();
}

class _DeviceApp extends ConsumerWidget {
  const _DeviceApp();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ref.watch(toyLookProvider);
    return ToyLookScope(
      look: look,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: toyTheme(look),
        builder: hostFrameBuilder,
        home: const NightScoreboardScreen(),
      ),
    );
  }
}
