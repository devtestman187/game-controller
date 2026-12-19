import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart' show Key, SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/gate_round.dart' show gateRivals;
import 'package:party_host/src/city/stop_reveal_steps.dart' show revealOvertakeExtraMs, revealStartMs, revealStepMs;
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/night_vote.dart';

import '../support/countdown_rig.dart';
import '../support/new_look_shot.dart';
import '../support/toy_fonts.dart';
import '../systest/city_rig.dart';
import '../systest/maphome_tv_support.dart';
import '../systest/systest_support.dart' show systestWidgets;

/// The pictures of the map-home Part B close-out (B10): the TV's map home at 1920x1080, true size (pixel ratio 1), for
/// comparing with the maphome mockups (T1, T1b, T1c, T2, T3). The pictures are written only when the environment variable
/// [_folderVariable] names a folder; a normal run skips this file. The host phone's P3 and P3b come from maphome_shots_test.
const _folderVariable = 'MAPHOME_SHOTS_DIR';

final _folder = Platform.environment[_folderVariable];

/// Writes the screen as it is drawn to `<folder>/<name>.png` at pixel ratio 1.
Future<void> _shot(WidgetTester tester, String name, {Size size = tvDevice}) async {
  await tester.pump();
  await settleShotLook(tester);
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & size);
    final png = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
    final directory = Directory(_folder!)..createSync(recursive: true);
    await File('${directory.path}/$name.png').writeAsBytes(png);
  });
}

/// The bumper round only, so a picked game opens without a puzzle.
NightSettings _city(NightPicker picker) =>
    NightSettings(picker: picker, length: NightLength.five, cityRush: true, pool: const {'bumperRound'});

/// Games 1 to [last] - 1 whole, then game [last] up to its stop, with [locked] seats locked in (the stop is running).
Future<CityRig> _atStop(WidgetTester tester, int players, int last, {int locked = 0}) async {
  final rig = await openTv(tester, players, picker: NightPicker.shuffle, overrides: gameScreenOverrides());
  rig.container.read(nightSettingsProvider.notifier).update(_city(NightPicker.shuffle));
  await playUpToStop(tester, rig, last);
  final round = rig.container.read(cityStopProvider)!.controller.round!;
  for (final id in rig.seats.take(locked)) {
    await rig.pickCard(id, last, stopSaveId);
  }
  if (locked > 0) await rig.t.until(() => round.lockedIds.length == locked);
  await tester.pump(const Duration(milliseconds: 300));
  return rig;
}

/// Games 1 to [game] whole: the stop of [game] ended and the how-to card of the next game shows.
Future<CityRig> _betweenGames(
  WidgetTester tester,
  int players,
  int game, {
  NightPicker picker = NightPicker.shuffle,
}) async {
  final rig = await openTv(tester, players, picker: picker, overrides: gameScreenOverrides());
  rig.container.read(nightSettingsProvider.notifier).update(_city(picker));
  for (var g = 1; g <= game; g++) {
    await playGame(rig, g);
    await rig.finishStop(g, picks: everyoneSaves(rig));
  }
  await tester.pump(const Duration(milliseconds: 400));
  return rig;
}

/// Game 2's stop with seat 1 building and the rest saving, at the first tile of the reveal.
Future<CityRig> _atReveal(WidgetTester tester, int players) async {
  final rig = await openTv(tester, players, picker: NightPicker.shuffle, overrides: gameScreenOverrides());
  final seats = rig.seats;
  await playGame(rig, 1);
  await rig.finishStop(1, picks: {...everyoneSaves(rig), seats[0]: stopBuildId, seats[1]: stopBuildId});
  await playGame(rig, 2);
  final round = rig.container.read(cityStopProvider)!.controller.round!;
  final picks = {...everyoneSaves(rig), seats[0]: stopBuildId};
  for (final id in seats) {
    await rig.pickCard(id, 2, picks[id]!);
  }
  await rig.t.until(() => round.lockedIds.length == seats.length);
  round.close();
  await rig.t.until(() => rig.container.read(cityStopProvider)?.reveal != null);
  await tester.pump(const Duration(milliseconds: revealStartMs + 100));
  return rig;
}

void main() {
  setUpAll(loadLookFonts);
  setUpAll(loadMaterialIcons);

  systestWidgets('T1a: the TV stop at 4 players, 2 of 4 locked in', (tester) async {
    final rig = await _atStop(tester, 4, 4, locked: 2);
    await _shot(tester, 't1a');
    await _shot(tester, 't3a');
    expect(rig.container.read(cityStopProvider), isNotNull);
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: _folder == null);

  systestWidgets('T1b: between games at 4 players, the next game, the wait bar and Start game N', (tester) async {
    await _betweenGames(tester, 4, 2);
    await _shot(tester, 't1b');
    await _shot(tester, 't3b');
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: _folder == null);

  systestWidgets('T1ba: the TV stop at 8 players, 3 of 8 locked in', (tester) async {
    await _atStop(tester, 8, 4, locked: 3);
    await _shot(tester, 't1ba');
    await _shot(tester, 't3c');
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: _folder == null);

  systestWidgets('T1bb: between games at 8 players', (tester) async {
    await _betweenGames(tester, 8, 2);
    await _shot(tester, 't1bb');
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: _folder == null);

  systestWidgets('T1c: between games with the vote open', (tester) async {
    final rig = await openTv(tester, 4, picker: NightPicker.vote, overrides: gameScreenOverrides());
    rig.container.read(nightSettingsProvider.notifier).update(_city(NightPicker.vote));
    final votes = rig.container.read(nightVoteProvider.notifier)..cancel();
    await playGame(rig, 1);
    await rig.finishStop(1, picks: everyoneSaves(rig));
    final run = votes.run(2);
    await rig.t.until(() => rig.t.phones.every((p) => p.offers.isNotEmpty && p.offers.last.round == 2));
    await tester.pump(const Duration(milliseconds: 400));
    await _shot(tester, 't1c');
    await rig.t.elapse(const Duration(seconds: 12));
    await run;
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: _folder == null);

  systestWidgets('T2: the reveal at 4 players: the new tile, the overtake, the saver\'s Bolts', (tester) async {
    await _atReveal(tester, 4);
    await _shot(tester, 't2_1');
    await tester.pump(const Duration(milliseconds: 300));
    await _shot(tester, 't2_1b');
    await tester.pump(const Duration(milliseconds: 400));
    await _shot(tester, 't2_1c');
    await tester.pump(const Duration(milliseconds: revealStepMs + revealOvertakeExtraMs - 600));
    await _shot(tester, 't2_2');
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: _folder == null);

  systestWidgets('T2: the reveal of the gate game: the gate result line', (tester) async {
    final rig = await openTv(tester, 4, picker: NightPicker.shuffle, overrides: gameScreenOverrides());
    final seats = rig.seats;
    for (var game = 1; game <= 2; game++) {
      await playGame(rig, game);
      await rig.finishStop(game, picks: everyoneSaves(rig));
    }
    final rival = gateRivals(rig.night, seats.first).first;
    await playGame(rig, 3);
    final round = rig.container.read(cityStopProvider)!.controller.round!;
    for (final id in seats) {
      await rig.pickCard(id, 3, id == rival ? stopBuildId : stopSaveId);
    }
    await rig.t.until(() => round.lockedIds.length == seats.length);
    round.close();
    await rig.t.until(() => rig.container.read(cityStopProvider)?.reveal != null);
    await tester.pump(const Duration(milliseconds: revealStartMs + 100));
    await _shot(tester, 't2_3');
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: _folder == null);

  systestWidgets('T2: the reveal where the road crew built a tile: its line under the gate result\'s place', (
    tester,
  ) async {
    final rig = await openTv(tester, 4, picker: NightPicker.shuffle, overrides: gameScreenOverrides());
    final seats = rig.seats;
    // The last two seats tie for last place, so both are offered Roadworks; the last one takes it.
    await rig.play(rig.solo({for (final (i, id) in seats.indexed) id: i < 2 ? 9 - i : 1}));
    final round = rig.container.read(cityStopProvider)!.controller.round!;
    for (final id in seats) {
      await rig.pickCard(id, 1, id == seats.last ? stopRoadworksId : stopSaveId);
    }
    await rig.t.until(() => round.lockedIds.length == seats.length);
    round.close();
    await rig.t.until(() => rig.container.read(cityStopProvider)?.reveal != null);
    await tester.pump(const Duration(milliseconds: revealStartMs + 100));
    await _shot(tester, 't2_roadcrew');
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: _folder == null);

  systestWidgets('T2-8p: the reveal at 8 players', (tester) async {
    await _atReveal(tester, 8);
    await _shot(tester, 't2_8');
    await tester.pumpWidget(const SizedBox.shrink());
  }, skip: _folder == null);

  // A seat at the TV's keyboard: the shared rail beside the map, the planned tiles of its Build and the "Building in" count.
  testWidgets('TV seat: the rail, the planned tiles and the countdown over the map', (tester) async {
    final rig = await mountCountdown(tester, device: tvDevice, host: HostSeat.tv, isFunded: true);
    await tester.tap(find.byKey(const Key('railBuild')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('railBuild')));
    await _shot(tester, 'tv-seat-plan');
    await rig.lockEveryone(tester);
    await _shot(tester, 'tv-seat-countdown');
    await rig.unmount(tester);
  }, skip: _folder == null);

  // The "Building in" countdown at the two TV sizes with 4 and 8 seats (the same stop as maphome_countdown_clear_test).
  // Each case first asserts the block is on screen, so a picture is never blank.
  for (final (device, name) in const [(Size(1280, 800), 'countdown-1280'), (Size(1920, 1080), 'countdown-1920')]) {
    for (final players in [4, 8]) {
      testWidgets('the "Building in" countdown on the TV at ${device.width.toInt()}x${device.height.toInt()}, '
          '$players players', (tester) async {
        final rig = await mountCountdown(tester, device: device, players: players, host: HostSeat.tv);
        await rig.lockEveryone(tester);
        expect(find.byKey(const Key('stopCountdownBlock')), findsOneWidget, reason: 'the "Building in" block is up');
        await _shot(tester, '$name-${players}p', size: device);
        await rig.unmount(tester);
      }, skip: _folder == null);
    }
  }
}
