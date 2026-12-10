import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:controller/src/providers.dart';
import 'package:controller/src/ui/controller_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol/protocol.dart';

import 'pump_app.dart';

/// The two phone sizes the joined screens are drawn and checked at (opening1b joined-mockups: 852 x 393 and the compact
/// 640 x 360).
const ob1bSizes = {'852x393': Size(852, 393), '640x360': Size(640, 360)};

const _roads = {'b': 'candy-harbour', 'c': 'pepper-park', 'd': 'lantern-ridge'};

/// A city of [players] with this phone ([me]) on the first road (cog-hill), [built] tiles built on every road. The tokens
/// stand on tile [tokenAt] (the last built tile, as real play leaves them, when a test gives it) or else on [built].
CityStateMessage ob1bCity(
  String me, {
  int players = 2,
  int built = 2,
  CityGateState? gate,
  int bolts = 7,
  int? tokenAt,
}) {
  final ids = [
    me,
    ...['b', 'c', 'd'].take(players - 1),
  ];
  final roads = {me: 'cog-hill', ..._roads};
  return CityStateMessage(
    startPlayers: players,
    kids: false,
    roadLength: 6,
    gate: gate,
    tilesBuilt: {for (final id in ids) roads[id]!: built},
    tokens: [
      for (final id in ids)
        CityTokenState(playerId: id, roadId: roads[id]!, tilePosition: tokenAt ?? built, absent: false),
    ],
    bolts: {for (final id in ids) id: bolts},
    roadworks: false,
  );
}

const ob1bBuild = ChoiceCard(id: 'build', title: 'Build', cost: 3, maxCount: 3);
const ob1bGate = ChoiceCard(id: 'build', title: 'Open bridge', detail: 'One Build opens it. No tile.', cost: 3);
const ob1bPoorBuild = ChoiceCard(id: 'build', title: 'Build', cost: 3, enabled: false);
const ob1bSave = ChoiceCard(id: 'save', title: 'Save +2');
const ob1bRoadworks = ChoiceCard(id: 'roadworks', title: 'Roadworks', detail: 'Road crew builds your next tile, free');

/// A build round of the stop after game 1 with the seat's shop block.
ChoicesMessage ob1bRound({
  List<ChoiceCard> cards = const [ob1bBuild, ob1bSave],
  ChoiceShop? shop = const ChoiceShop(bolts: 7, tilesBuilt: 2, roadLength: 6, tokenIndex: 2),
  String? picked,
  int count = 1,
  bool locked = false,
  String title = 'Spend your Bolts',
}) => ChoicesMessage(
  round: 1,
  title: title,
  cards: cards,
  endsInMs: 24000,
  defaultId: 'save',
  currency: 'Bolts',
  picked: picked,
  pickedCount: count,
  locked: locked,
  shop: shop,
);

/// The app paired and connected, at [size], on the controller screen.
Future<TestApp> pumpOb1b(WidgetTester tester, Size size) async {
  final app = await pumpApp(tester, paired: true, screen: size);
  app.client.emit(connected);
  await settle(tester);
  return app;
}

/// The app's provider container, to read what the screens read.
ProviderContainer ob1bContainer(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(ControllerScreen)));

/// This phone's player id as the app names it, which the host's city tokens use.
String ob1bMe(WidgetTester tester) => ob1bContainer(tester).read(identityProvider).controllerId;

/// This phone's player's name, as the pill shows it.
String ob1bName(WidgetTester tester) => ob1bContainer(tester).read(identityProvider).name;

/// Sends the host's opening (when [games] is not null), then the city and the round, as the host does at a stop.
Future<void> ob1bStop(
  WidgetTester tester,
  TestApp app, {
  ChoicesMessage? round,
  CityStateMessage? city,
  int games = 5,
}) async {
  app.client.opening(OpeningMessage(active: true, seat: 0, players: 2, price: 3, games: games));
  await tester.pump();
  app.client.city(city ?? ob1bCity(ob1bMe(tester)));
  await tester.pump();
  app.client.choicesRound(round ?? ob1bRound());
  await tester.pump();
  await tester.pump();
}

/// The screen as a PNG at its true size (one pixel to a logical pixel), written to [name] under the render folder.
Future<String> ob1bPng(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.ancestor(of: find.byType(ControllerScreen), matching: find.byType(RepaintBoundary)).last,
  );
  final bytes = await tester.runAsync<Uint8List>(() async {
    final image = await boundary.toImage();
    return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  });
  final dir = Directory(Platform.environment['OB1B_RENDER_DIR'] ?? 'build/opening1b-renders')
    ..createSync(recursive: true);
  final file = File('${dir.path}/$name.png');
  await tester.runAsync(() => file.writeAsBytes(bytes!));
  return file.path;
}

/// The screen as raw RGBA bytes at its true size, with its width, to compare two renders pixel by pixel.
Future<({Uint8List bytes, int width})> ob1bPixels(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.ancestor(of: find.byType(ControllerScreen), matching: find.byType(RepaintBoundary)).last,
  );
  return (await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = (await image.toByteData())!.buffer.asUint8List();
    return (bytes: data, width: image.width);
  }))!;
}
