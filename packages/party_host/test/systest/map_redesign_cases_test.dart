// System cases of the city map redesign (docs/test/system-test-plan.md, "map-redesign cases (added Dec 11)").
// Written first, in map-redesign 1a. Each play test is skipped until the batch named in its skip message
// un-skips it; the bodies are outlines that will be filled in with the real rig in that batch.
// Map redesign 2d-b filled in S-map-roads, S-map-new-road and S-map-small-tiles on the real map view and the real
// pattern tiles (the dense 8-player board of test/city/art/city_look_support.dart).

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:connection/connection.dart' show GamePlayer;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider, gamePlayersProvider, partyNightProvider;
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_lamps.dart' show cityLampSpots;
import 'package:party_host/src/city/art/city_life_painter.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/art/city_road_patterns.dart';
import 'package:party_host/src/city/art/city_road_theme.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/art/city_slot_map.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/stubs.dart' show StubRoundPlacing;
import 'package:party_host/src/look_providers.dart' show lookSettingsProvider;
import 'package:party_host/src/look_settings.dart' show MapTime;
import 'package:party_host/src/night/city_night_provider.dart' show cityNightProvider;
import 'package:party_host/src/night/night_settings.dart' show NightSettings;
import 'package:party_host/src/night/night_state.dart' show NightLength;
import 'package:party_host/src/ui/map_home_stage.dart' show MapHomeStage;
import 'package:party_host/src/ui/map_home_stop.dart' show MapHomeStop;
import 'package:protocol/protocol.dart' show OpeningMessage;
import 'package:toy_look/toy_look.dart' show LookChoice;

import '../city/art/city_look_support.dart';
import '../support/all_looks.dart';
import '../support/host_harness.dart';
import '../support/night_harness.dart';

/// The slot (0 to 5) each of the 8 dense-board seats wears, written out here: three on Blue, then one each of the
/// other five. (Not read back from the code under test.)
const _slotOfSeat = <int>[0, 0, 0, 1, 2, 3, 4, 5];

/// The lamp light of each slot, from the road colour table of the proposal: Blue, Orange, Purple, Teal, Pink, Yellow.
const _lampOfSlot = <int>[0xFF7DB8FF, 0xFFFFB347, 0xFFB58CFF, 0xFF4DF0D0, 0xFFFF8CC6, 0xFFFFE66D];

const _nightPlayers = [
  GamePlayer(id: 'p1', number: 1, nickname: 'P1'),
  GamePlayer(id: 'p2', number: 2, nickname: 'P2'),
];

/// A stop on the City Rush board: its reveal, or the build turn before it. There are no tiles to show, so the map is
/// the board before the stop.
MapHomeStage _stopStage({required bool isReveal}) => MapHomeStage(
  stop: MapHomeStop(
    game: 1,
    secondsLeft: 0,
    totalSeconds: 40,
    lockedIds: const {},
    seatCount: 2,
    isReveal: isReveal,
    before: cityDemoSnapshot(),
    revealSteps: const [],
  ),
);

/// Pumps [screen] on a running City Rush night under Look Sunny and Map time Mix, after [rounds] games (each
/// applyRound), and returns the daylight flag of the one map the screen draws.
Future<bool> _nightDaylight(WidgetTester tester, {required Widget screen, required int rounds}) async {
  await pumpHost(tester, screen: screen, overrides: [gamePlayersProvider.overrideWith(TestRoster.new)]);
  final container = appContainer(tester);
  (container.read(gamePlayersProvider.notifier) as TestRoster).put(_nightPlayers);
  container.read(lookSettingsProvider.notifier).setChoice(LookChoice.sunny);
  container.read(lookSettingsProvider.notifier).setMapTime(MapTime.mix);
  container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
  container.read(cityNightProvider.notifier).start(
    const NightSettings(length: NightLength.five, cityRush: true),
    const ['p1', 'p2'],
  );
  final night = container.read(cityNightProvider)!;
  for (var i = 0; i < rounds; i++) {
    night.applyRound(const StubRoundPlacing());
  }
  container.read(cityNightProvider.notifier).commit();
  await tester.pumpAndSettle();
  return tester.widget<CityMapView>(find.byType(CityMapView)).daylight;
}

class _Raster {
  int started = 0;
  int finished = 0;

  Future<ui.Image> call(ui.Picture picture, int width, int height) async {
    started++;
    final image = await picture.toImage(width, height);
    finished++;
    return image;
  }
}

Future<void> _show(WidgetTester tester, CitySnapshot snapshot, _Raster raster, Size size, {bool reset = true}) async {
  if (!reset) {
    // The same widget gets a new snapshot, so its state (and its baked layer) lives on.
    _feed.value = snapshot;
    await tester.pump();
    return;
  }
  await tester.pumpWidget(const SizedBox.shrink());
  _feed = ValueNotifier(snapshot);
  addTearDown(_feed.dispose);
  await pumpHostLook(
    tester,
    HostLook.tv,
    overrides: [cityLifeProvider.overrideWithValue(false)],
    screen: Center(
      child: SizedBox.fromSize(
        size: size,
        child: ValueListenableBuilder<CitySnapshot>(
          valueListenable: _feed,
          builder: (_, current, _) =>
              CityMapView(snapshot: current, slotOf: denseLookSlotOf, builtLayerRaster: raster.call),
        ),
      ),
    ),
  );
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  tester.element(find.byType(CityMapView)).markNeedsBuild();
  await tester.pump();
}

late ValueNotifier<CitySnapshot> _feed;

/// Lets glow decodes and bakes land in real time, then lets the 0.3 s crossfade finish.
Future<void> _settle(WidgetTester tester, _Raster raster, {int minBakes = 1}) async {
  for (var i = 0; i < 60; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await tester.pump();
    if (raster.started >= minBakes && raster.finished == raster.started && i >= 3) break;
  }
  await tester.pump(const Duration(milliseconds: 500));
}

T _painter<T extends CustomPainter>(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
    .map((paint) => paint.painter)
    .whereType<T>()
    .single;

int _glowRebuilds(WidgetTester tester) => (tester.state(find.byType(CityMapView)) as dynamic).glowRebuildCount as int;

/// The RGBA bytes of the baked built layer on show (pattern fills, edges and glow pools), copied out.
Future<LookImage> _bakedPixels(WidgetTester tester) async {
  final image = _painter<CityOverlayPainter>(tester).builtImage!;
  final bytes = await tester.runAsync(() async {
    final data = (await image.toByteData())!;
    return Uint8List.fromList(data.buffer.asUint8List());
  });
  return LookImage(bytes!, image.width, image.height);
}

/// Ink rule of the road pattern tests: a pixel is ink when its luminance is below the mean luminance of its own image.
List<bool> _inkMask(Uint8List rgba) {
  final n = rgba.length ~/ 4;
  final lum = List<double>.generate(n, (i) => 0.299 * rgba[i * 4] + 0.587 * rgba[i * 4 + 1] + 0.114 * rgba[i * 4 + 2]);
  final mean = lum.reduce((a, b) => a + b) / n;
  return [for (final l in lum) l < mean];
}

/// The ink masks of the pattern tiles of [themes] (one per seat) at [px] px.
Future<List<List<bool>>> _masks(WidgetTester tester, List<CityRoadTheme> themes, int px) async {
  final masks = await tester.runAsync(() async {
    final patterns = CityRoadPatterns();
    final result = <List<bool>>[];
    for (final theme in themes) {
      final data = (await patterns.tile(theme.pattern, theme, px.toDouble()).toByteData())!;
      result.add(_inkMask(data.buffer.asUint8List()));
    }
    patterns.clear();
    return result;
  });
  return masks!;
}

/// The themes the map gives the 8 dense-board seats.
List<CityRoadTheme> _denseThemes() {
  final themes = cityRoadThemes(citySeatSlots(denseLookSnapshot(), slotOf: denseLookSlotOf));
  return [for (var seat = 0; seat < 8; seat++) themes[seat]!];
}

/// The themes of the dense board's 8 shapes in one plain colour set (Blue), as city_road_patterns_test compares them:
/// the shape alone, without the luminance of a slot's colours.
List<CityRoadTheme> _shapeThemes() => [for (final theme in _denseThemes()) CityRoadTheme(0, theme.pattern)];

/// The ref of the live map's screen, so a test can change Effects after the map has mounted.
late WidgetRef _liveRef;

/// Mounts the live map on the TV, with the map clock allowed (cityLifeProvider on) and the system's reduced-motion ask
/// [calm]. Effects starts as the device saved it (on).
Future<void> _mountLive(WidgetTester tester, _Raster raster, CitySnapshot snapshot, {required bool calm}) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHostLook(
    tester,
    HostLook.tv,
    stillSky: false, // a live ticker never settles, so the harness must not pumpAndSettle
    overrides: [cityLifeProvider.overrideWithValue(true)],
    screen: Consumer(
      builder: (context, ref, _) {
        _liveRef = ref;
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: calm),
          child: Center(
            child: SizedBox.fromSize(
              size: lookSize,
              child: CityMapView(snapshot: snapshot, slotOf: denseLookSlotOf, builtLayerRaster: raster.call),
            ),
          ),
        );
      },
    ),
  );
  tester.view.physicalSize = lookSize;
  tester.view.devicePixelRatio = 1.0;
  await tester.pump();
}

void main() {
  testWidgets(
    'S-map-roads: an 8-player night with 3 players on one color shows 8 distinct road shapes; the lamps light in road colors',
    (tester) async {
      final raster = _Raster();
      await _show(tester, denseLookSnapshot(), raster, lookSize);
      await _settle(tester, raster);

      // The themes the live map view hands to its lamps: one per seat, the slot of the player, the lamp of that slot.
      final life = _painter<CityLifePainter>(tester);
      expect(life.themes, isNotNull);
      for (var seat = 0; seat < 8; seat++) {
        final theme = life.themes![seat]!;
        expect(theme.slot, _slotOfSeat[seat], reason: 'seat $seat wears the slot of its player');
        expect(theme.lampHex.toARGB32(), _lampOfSlot[_slotOfSeat[seat]], reason: 'seat $seat lamp light');
      }

      // 8 distinct road shapes, three of them on Blue.
      final patterns = [for (var seat = 0; seat < 8; seat++) life.themes![seat]!.pattern];
      expect(patterns.toSet(), hasLength(8), reason: 'every road has its own pattern: $patterns');
      expect(patterns.toSet(), RoadPattern.values.toSet());

      // The shapes really differ as drawn: the ink masks (the existing city_road_patterns_test rule, not the
      // mask-from-main-colour of city_look_measure_test, whose harlequin/dots pair is skipped there) of the 8 pattern
      // tiles differ pairwise in at least 25% of pixels, at the pattern image size the map bakes (64 px).
      final masks = await _masks(tester, _shapeThemes(), 64);
      var pairs = 0;
      for (var a = 0; a < 8; a++) {
        for (var b = a + 1; b < 8; b++) {
          var diff = 0;
          for (var i = 0; i < masks[a].length; i++) {
            if (masks[a][i] != masks[b][i]) diff++;
          }
          expect(
            diff / masks[a].length,
            greaterThanOrEqualTo(0.25),
            reason: 'seats $a/$b (${patterns[a].name}/${patterns[b].name})',
          );
          pairs++;
        }
      }
      expect(pairs, 28);

      // The lamps are lit, and each pool on the ground is in its road's color: the baked layer around the first lamp of
      // each seat's road leans to the lamp light (the channel the lamp has most of beats the channel it has least of).
      expect(_glowRebuilds(tester), 1, reason: 'the field of the lit lamps was built once');
      final baked = await _bakedPixels(tester);
      final stage = lookStage();
      for (var seat = 0; seat < 8; seat++) {
        final spot = cityLampSpots().firstWhere(
          (s) => s.roadId == cityRoadIds[seat] && s.tileIndex < (lookBuilt[seat] ?? 0),
        );
        final p = stage.project(spot.gx, spot.gy);
        final c = baked.blurredAt(p, radius: 3);
        final lamp = Color(_lampOfSlot[_slotOfSeat[seat]]);
        final lr = lamp.r * 255, lg = lamp.g * 255, lb = lamp.b * 255;
        final channels = [(lr, c.$1), (lg, c.$2), (lb, c.$3)]..sort((x, y) => x.$1.compareTo(y.$1));
        // The pool is on screen: the pixel has color. Its strongest lamp channel is brighter than its weakest.
        expect(c.$1 + c.$2 + c.$3, greaterThan(0), reason: 'seat $seat has a lit pool: $c');
        expect(channels.last.$2, greaterThan(channels.first.$2), reason: 'seat $seat pool leans to its lamp light: $c');
      }
    },
  );

  testWidgets(
    'S-map-new-road: a road built mid-game gets a glowing lamp; the glow field is rebuilt once; existing pools are unchanged',
    (tester) async {
      final raster = _Raster();
      // Four seated roads with four tiles built: lamps at tiles 0 and 2 are lit, the one at tile 4 is not.
      CitySnapshot snap(int built0) =>
          cityDemoSnapshot(builtPerRoad: {0: built0, 1: 4, 2: 4, 3: 4}, lobbyPlayerIds: ['p0', 'p1', 'p2', 'p3']);
      await _show(tester, snap(4), raster, lookSize);
      await _settle(tester, raster);
      final before = _glowRebuilds(tester);
      final pixelsBefore = await _bakedPixels(tester);

      // The fifth tile of road 0 is built: the lamp at tile 4 turns lit.
      await _show(tester, snap(5), raster, lookSize, reset: false);
      await _settle(tester, raster, minBakes: 2);
      final pixelsAfter = await _bakedPixels(tester);
      expect(_glowRebuilds(tester), before + 1, reason: 'the field is rebuilt once for the one new lamp');

      final stage = lookStage();
      final newSpot = cityLampSpots().firstWhere((s) => s.roadId == cityRoadIds[0] && s.tileIndex == 4);
      final newAt = stage.project(newSpot.gx, newSpot.gy);
      final newBefore = pixelsBefore.blurredAt(newAt, radius: 3);
      final newAfter = pixelsAfter.blurredAt(newAt, radius: 3);
      final grew =
          (newAfter.$1 - newBefore.$1).abs() + (newAfter.$2 - newBefore.$2).abs() + (newAfter.$3 - newBefore.$3).abs();
      // ignore: avoid_print
      print('new lamp pixel change: $grew');
      expect(grew, greaterThan(30), reason: 'the new lamp glows: $newBefore -> $newAfter');

      // The pools of the lamps that were lit before are the same pixels: tiles 0 and 2 of the four roads.
      var checked = 0;
      var worst = 0.0;
      for (var seat = 0; seat < 4; seat++) {
        // A tile with no open side has no lamp, so these are the lamps that exist on tiles 0 to 3.
        for (final spot in cityLampSpots().where((s) => s.roadId == cityRoadIds[seat] && s.tileIndex < 4)) {
          final p = stage.project(spot.gx, spot.gy);
          final a = pixelsBefore.blurredAt(p, radius: 6);
          final b = pixelsAfter.blurredAt(p, radius: 6);
          final diff = (a.$1 - b.$1).abs() + (a.$2 - b.$2).abs() + (a.$3 - b.$3).abs();
          if (diff > worst) worst = diff;
          checked++;
        }
      }
      // ignore: avoid_print
      print('worst change at the $checked old lamps: $worst');
      expect(checked, greaterThanOrEqualTo(4), reason: 'every seated road has an old lamp');
      expect(worst, lessThanOrEqualTo(1.0), reason: 'existing pools are unchanged');
    },
  );

  test('S-map-time-alternate: over 2 games on Alternate, the first follows Look and the second is the other time; TV and phone overlays agree', () {
    // "Alternate" is the Mix setting. Expected times are written out: Look Sunny starts on a day board, Look Night on
    // a night board, and the second game is the other one.
    final noon = DateTime(2026, 12, 12, 12);
    final cases = [
      (LookChoice.sunny, <bool>[true, false]),
      (LookChoice.night, <bool>[false, true]),
    ];
    for (final (look, expected) in cases) {
      final night = CityNight.start(playerIds: const ['p1', 'p2'], firstGameDay: firstGameIsDay(look, noon));
      final tv = [for (var game = 0; game < 2; game++) night.boardTimeFor(game, mapTime: MapTime.mix)];
      expect(tv, expected, reason: 'the TV board times of two games under Look $look');

      // The phone's overlay is drawn from the opening it was sent, over the wire.
      final phone = [
        for (var game = 0; game < 2; game++)
          OpeningMessage.fromPayload(
            OpeningMessage(
              active: true,
              seat: 0,
              players: 2,
              price: 1,
              games: 2,
              daylight: night.boardTimeFor(game, mapTime: MapTime.mix),
            ).toPayload(),
          )!.daylight,
      ];
      expect(phone, expected, reason: 'the phone overlays agree with the TV under Look $look');
    }
  });

  test('S-map-time-set: map time on Day, then on Night, makes every game follow the setting', () {
    // Both settings are held for every game of a night, whichever Look the night started under.
    for (final firstGameDay in [true, false]) {
      final night = CityNight.start(playerIds: const ['p1', 'p2'], firstGameDay: firstGameDay);
      expect(
        [for (var game = 0; game < 4; game++) night.boardTimeFor(game, mapTime: MapTime.day)],
        [true, true, true, true],
        reason: 'Day holds for 4 games (first game day: $firstGameDay)',
      );
      expect(
        [for (var game = 0; game < 4; game++) night.boardTimeFor(game, mapTime: MapTime.night)],
        [false, false, false, false],
        reason: 'Night holds for 4 games (first game day: $firstGameDay)',
      );
    }
  });

  testWidgets(
    'S-map-time-reveal: over a 5-game Mix night from a Sunny start, the build turn, the reveal and the map home after it all draw the coming game',
    (tester) async {
      // Expected times are written out: Sunny starts on a day board and Mix alternates each game, so the coming game
      // (index gamesPlayed) is night, day, night, day, night after rounds 1 to 5. Each game counts when it ends, and the
      // build turn, the reveal of that stop and the map home after it all draw the same time.
      const expected = [false, true, false, true, false];
      for (var rounds = 1; rounds <= 5; rounds++) {
        final build = await _nightDaylight(tester, screen: _stopStage(isReveal: false), rounds: rounds);
        final reveal = await _nightDaylight(tester, screen: _stopStage(isReveal: true), rounds: rounds);
        final home = await _nightDaylight(tester, screen: const MapHomeStage(), rounds: rounds);
        expect(
          [build, reveal, home],
          [expected[rounds - 1], expected[rounds - 1], expected[rounds - 1]],
          reason: 'build turn, reveal and map home after round $rounds',
        );
      }
    },
  );

  testWidgets(
    'S-map-time-reveal (mounted): a map screen mounted once follows each recorded round, with no commit, over a 5-game Mix night from a Sunny start',
    (tester) async {
      // The same expected times as the case above, written out. The map stays mounted across all five rounds, and each
      // round is recorded through the party night with no commit(): the open map follows the recorded round at once.
      const expected = [false, true, false, true, false];
      await pumpHost(
        tester,
        screen: const MapHomeStage(),
        overrides: [gamePlayersProvider.overrideWith(TestRoster.new)],
      );
      final container = appContainer(tester);
      (container.read(gamePlayersProvider.notifier) as TestRoster).put(_nightPlayers);
      container.read(lookSettingsProvider.notifier).setChoice(LookChoice.sunny);
      container.read(lookSettingsProvider.notifier).setMapTime(MapTime.mix);
      container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
      container.read(cityNightProvider.notifier).start(
        const NightSettings(length: NightLength.five, cityRush: true),
        const ['p1', 'p2'],
      );
      await tester.pumpAndSettle();
      for (var round = 1; round <= 5; round++) {
        container
            .read(partyNightProvider.notifier)
            .recordRound(roundResult(points: {'p1': 5, 'p2': 2}, winners: {'p1'}));
        await tester.pumpAndSettle();
        expect(
          tester.widget<CityMapView>(find.byType(CityMapView)).daylight,
          expected[round - 1],
          reason: 'the mounted map after round $round',
        );
      }
    },
  );

  testWidgets('S-map-reduced-motion: with reduced motion and Effects off, sparkles, flicker and flare are frozen', (
    tester,
  ) async {
    final snapshot = denseLookSnapshot();
    final raster = _Raster();

    // Control: animations on and Effects on, so the map has a clock and its time moves.
    await _mountLive(tester, raster, snapshot, calm: false);
    await _settle(tester, raster);
    final clock = _painter<CityLifePainter>(tester).clock;
    expect(clock, isNotNull, reason: 'control: animations and Effects on run the map clock');
    final before = clock!.value;
    await tester.pump(const Duration(seconds: 1));
    expect(clock.value, greaterThan(before), reason: 'control: the clock moves, so a frozen map shows');

    // Route (a): the system asks for reduced motion (MediaQuery disableAnimations). The map has no clock, so
    // the sparkles, flicker and flare are drawn from the still frame at every time.
    await _mountLive(tester, raster, snapshot, calm: true);
    await _settle(tester, raster);
    expect(_painter<CityLifePainter>(tester).clock, isNull, reason: 'reduced motion: no map clock');
    await tester.pump(const Duration(seconds: 1));
    expect(_painter<CityLifePainter>(tester).clock, isNull, reason: 'reduced motion: still at a later time');

    // Route (b): animations on, Effects turned off after the map mounted. The clock stops, and stays stopped.
    await _mountLive(tester, raster, snapshot, calm: false);
    await _settle(tester, raster);
    expect(_painter<CityLifePainter>(tester).clock, isNotNull, reason: 'Effects on: the clock runs before the toggle');
    _liveRef.read(lookSettingsProvider.notifier).setEffects(false);
    await tester.pump();
    expect(_painter<CityLifePainter>(tester).clock, isNull, reason: 'Effects off after mount: the clock stops');
    await tester.pump(const Duration(seconds: 1));
    expect(_painter<CityLifePainter>(tester).clock, isNull, reason: 'Effects off: still stopped at a later time');
  });

  testWidgets(
    'S-map-small-tiles: a phone host with 40 px tiles still shows patterns that differ; motifs are at least 10 px',
    (tester) async {
      // A phone host: the map is fitted to the screen. Find the size where the dense board's tiles are 40 px wide.
      const phone = Size(593, 340);
      final snapshot = denseLookSnapshot();
      final layout = CityLayout.compute(size: phone, board: snapshot.board, rules: snapshot.rules);
      // ignore: avoid_print
      print('phone layout tile width: ${layout.tileSize}');
      expect(layout.tileSize, closeTo(40, 2), reason: 'this phone size gives 40 px tiles');
      const px = 40;

      // The map mounts at that size with the 8 roads in 8 shapes.
      final raster = _Raster();
      await _show(tester, snapshot, raster, phone);
      await _settle(tester, raster);
      final life = _painter<CityLifePainter>(tester);
      expect({for (var seat = 0; seat < 8; seat++) life.themes![seat]!.pattern}, hasLength(8));

      // The patterns still differ at 40 px: ink masks of all 28 pairs differ in at least 25% of pixels.
      final themes = _denseThemes();
      final masks = await _masks(tester, _shapeThemes(), px);
      for (var a = 0; a < 8; a++) {
        for (var b = a + 1; b < 8; b++) {
          var diff = 0;
          for (var i = 0; i < masks[a].length; i++) {
            if (masks[a][i] != masks[b][i]) diff++;
          }
          expect(
            diff / masks[a].length,
            greaterThanOrEqualTo(0.25),
            reason: '${themes[a].pattern.name}/${themes[b].pattern.name} at $px px',
          );
        }
      }

      // Every motif is at least 10 px: the biggest connected area of non-ground pixels of each pattern tile spans 10 px or
      // more both ways (the pattern image maps one tile width to one copy, so 40 px of image is 40 px on the phone).
      final tiles = await tester.runAsync(() async {
        final patterns = CityRoadPatterns();
        final result = <Uint8List>[];
        for (final theme in themes) {
          final data = (await patterns.tile(theme.pattern, theme, px.toDouble()).toByteData())!;
          result.add(Uint8List.fromList(data.buffer.asUint8List()));
        }
        patterns.clear();
        return result;
      });
      for (var seat = 0; seat < 8; seat++) {
        final size = _biggestMotif(tiles![seat], px, themes[seat].main);
        // ignore: avoid_print
        print('${themes[seat].pattern.name} motif ${size.width} x ${size.height}');
        expect(size.width, greaterThanOrEqualTo(10), reason: '${themes[seat].pattern.name} motif width');
        expect(size.height, greaterThanOrEqualTo(10), reason: '${themes[seat].pattern.name} motif height');
      }
    },
  );

  test('S-map-old-phone: an older phone without the new field shows night in the overlay and nothing breaks', () {
    // The opening an older host sends has no time field at all; a bad value counts as missing too.
    const old = <String, Object?>{'active': true, 'seat': 1, 'players': 3, 'price': 2, 'games': 3};
    final opening = OpeningMessage.fromPayload(old);
    expect(opening, isNotNull, reason: 'the old message is still understood');
    expect(opening!.active, isTrue);
    expect(opening.seat, 1);
    expect(opening.daylight, isFalse, reason: 'no field: the overlay is night');
    expect(OpeningMessage.fromPayload({...old, 'daylight': 'yes'})!.daylight, isFalse, reason: 'not a bool: night');

    // The night keeps running: the next messages decode as usual, and an ended opening is still ended.
    expect(OpeningMessage.fromPayload({...old, 'daylight': true})!.daylight, isTrue);
    expect(OpeningMessage.fromPayload(const {'active': false})!.active, isFalse);
  });
}

/// The bounding box (px) of the biggest 4-connected area of pixels that are not the plain ground [main] colour.
Size _biggestMotif(Uint8List rgba, int side, Color main) {
  final mr = (main.r * 255).round(), mg = (main.g * 255).round(), mb = (main.b * 255).round();
  bool isMotif(int x, int y) {
    final i = (y * side + x) * 4;
    return (rgba[i] - mr).abs() + (rgba[i + 1] - mg).abs() + (rgba[i + 2] - mb).abs() > 30;
  }

  final seen = List<bool>.filled(side * side, false);
  var best = Size.zero;
  var bestArea = 0;
  for (var y0 = 0; y0 < side; y0++) {
    for (var x0 = 0; x0 < side; x0++) {
      if (seen[y0 * side + x0] || !isMotif(x0, y0)) continue;
      var minX = x0, maxX = x0, minY = y0, maxY = y0, area = 0;
      final stack = [(x0, y0)];
      seen[y0 * side + x0] = true;
      while (stack.isNotEmpty) {
        final (x, y) = stack.removeLast();
        area++;
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
        for (final (nx, ny) in [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]) {
          if (nx < 0 || ny < 0 || nx >= side || ny >= side) continue;
          if (seen[ny * side + nx] || !isMotif(nx, ny)) continue;
          seen[ny * side + nx] = true;
          stack.add((nx, ny));
        }
      }
      if (area > bestArea) {
        bestArea = area;
        best = Size((maxX - minX + 1).toDouble(), (maxY - minY + 1).toDouble());
      }
    }
  }
  return best;
}
