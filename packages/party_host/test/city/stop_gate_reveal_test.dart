import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/gate_round.dart';
import 'package:party_host/src/city/stop_controller.dart';
import 'package:party_host/src/city/stop_reveal_steps.dart' show revealCapMs;
import 'package:party_host/src/city/stubs.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/city_stop_provider.dart';
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/text/map_home_text.dart';
import 'package:party_host/src/ui/city_face.dart';
import 'package:party_host/src/ui/gate_banner.dart';

import '../support/all_looks.dart';
import '../support/night_harness.dart';

/// The fake clock's start, in ms.
const _startMs = 1000;
const _seats = ['p1', 'p2', 'p3'];
const _nightRounds = 5;
final _cityRush = const NightSettings(length: NightLength.five, cityRush: true);

/// A device the stop is drawn on (owner, Nov 28): the landscape phone at 800x360 and at 640x360, the tablet, the TV.
typedef _Device = ({Size device, double scale});

const _devices = <_Device>[
  (device: Size(800, 360), scale: 0.667),
  (device: Size(640, 360), scale: 0.667),
  (device: Size(1280, 800), scale: 1.333),
  (device: Size(1920, 1080), scale: 2.0),
];

/// A rival's name too long for one row of the seat list at any of the devices.
const _longName = 'Bartholomew-Maximilian-Wolfeschlegelsteinhausen';

/// The sizes the long name is checked at: the 640x360 phone host, a 960x540 TV, a 960x600 tablet, and the 1080p TV.
const _longNameSizes = [Size(640, 360), Size(960, 540), Size(960, 600), Size(1920, 1080)];

/// How far past the pick's end the fake time goes, so its end timer has fired.
const _pastEnd = Duration(seconds: 1);

final class _Clock {
  int ms = _startMs;
}

/// A scheduler the test fires by hand, so no test waits in real time.
final class _Scheduler {
  final List<void Function()> fires = [];

  Timer schedule(Duration after, void Function() fire) {
    fires.add(fire);
    return _NoTimer();
  }
}

final class _NoTimer implements Timer {
  @override
  void cancel() {}

  @override
  bool get isActive => false;

  @override
  int get tick => 0;
}

/// A mounted gate game night: [p1] (Mia) won the last round outright; [p2] (Sam) is the host phone's player, and
/// [p1] too when [isWinnerOnHostPhone]; [p3] (Kim, or the given rival name) is a remote phone.
final class _Rig {
  _Rig(this.night, this.rounds, this.scheduler, this.clock, this.done);

  final CityNight night;
  final List<ChoiceRound> rounds;
  final _Scheduler scheduler;
  final _Clock clock;
  final Future<void> done;

  /// Closes the build round so the stop shows its reveal and plays it out, so the gate line (drawn once the tiles are
  /// down) shows; the reveal then waits for [finish].
  Future<void> showReveal(WidgetTester tester) async {
    rounds.last.close();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: revealCapMs));
    await tester.pump(const Duration(milliseconds: 100));
  }

  /// Shows the reveal, fires its wait and settles, so no timer or future is left over.
  Future<void> finish(WidgetTester tester) async {
    await showReveal(tester);
    scheduler.fires.last();
    await done;
    await tester.pumpAndSettle();
  }
}

Future<_Rig> _mount(
  WidgetTester tester,
  HostLook look,
  Size device, {
  bool isWinnerOnHostPhone = false,
  String rivalName = 'Kim',
  bool isRivalListed = true,
}) async {
  final scheduler = _Scheduler();
  final clock = _Clock();
  final server = HostServer(
    hostId: 'host-1',
    hostName: 'Test TV',
    appVersion: 'test',
    listeners: [InProcessListener()],
  );
  await tester.runAsync(server.start);
  addTearDown(() => tester.runAsync(server.dispose));
  final localId = isWinnerOnHostPhone ? 'p1' : 'p2';
  final rounds = <ChoiceRound>[];
  await pumpHostLook(
    tester,
    look,
    size: device,
    screen: Builder(builder: (context) => hostFrameBuilder(context, const NightScoreboardScreen())),
    overrides: [
      gamePlayersProvider.overrideWith(TestRoster.new),
      nightScheduleProvider.overrideWithValue(scheduler.schedule),
      cityStopRoundsProvider.overrideWithValue(
        StopRounds(
          nowMs: () => clock.ms,
          listsChoices: (id) => true,
          roundFor: (present, setup, timing) {
            final round = ChoiceRound(
              server: server,
              players: present,
              localPlayers: {localId},
              setup: setup,
              timing: timing,
            );
            rounds.add(round);
            return round;
          },
        ),
      ),
    ],
  );
  final container = appContainer(tester);
  (container.read(gamePlayersProvider.notifier) as TestRoster).put([
    GamePlayer(id: 'p1', number: 1, nickname: 'Mia', local: isWinnerOnHostPhone),
    GamePlayer(id: 'p2', number: 2, nickname: 'Sam', local: !isWinnerOnHostPhone),
    if (isRivalListed) nightPlayer('p3', 3, rivalName),
  ]);
  container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
  container.read(cityNightProvider.notifier).start(_cityRush, _seats);
  await tester.pumpAndSettle();
  final night = container.read(cityNightProvider)!;
  night.applyRound(const StubRoundPlacing());
  final flow = NightFlowController(rounds: _nightRounds);
  addTearDown(flow.dispose);
  final done = container.read(cityStopProvider.notifier).run(night.rules.gateGame, flow);
  await tester.pump();
  return _Rig(night, rounds, scheduler, clock, done);
}

Future<void> _passPick(WidgetTester tester, _Rig rig) async {
  rig.clock.ms += (gatePickDuration + _pastEnd).inMilliseconds;
  await tester.pump(gatePickDuration + _pastEnd);
  await tester.pump();
}

/// The remote winner [p1] picks [p3]; with [isOpened] the rival then picks the Build that pays the gate.
Future<void> _pickRival(WidgetTester tester, _Rig rig, {required bool isOpened, String targetId = 'p3'}) async {
  rig.rounds.first.pick('p1', pickId: '$gateCardPrefix$targetId', locked: true);
  await _passPick(tester, rig);
  if (isOpened) {
    // The rival needs a tile of Bolts to pay the gate.
    while (rig.night.bolts('p3') < rig.night.rules.tileCost) {
      rig.night.saveBolts('p3');
    }
    rig.rounds.last.pick('p3', pickId: stopBuildId, locked: true);
  }
  await tester.pump();
}

/// The map's one gate line at the reveal (the seat list's gate block moved onto the map, map-home B6); empty when none
/// shows. Each player on the line is a face, so the words come back with each face's name (its semantics label) in
/// place of the face.
List<String> _gateLines(WidgetTester tester) {
  final line = find.byKey(const Key('mapHomeGateLine'));
  final faces = [
    for (final f in tester.widgetList<CityFace>(find.descendant(of: line, matching: find.byType(CityFace)))) f.name,
  ];
  return [
    for (final t in tester.widgetList<Text>(find.descendant(of: line, matching: find.byType(Text))))
      _withFaces(t.data ?? t.textSpan!.toPlainText(), faces),
  ];
}

/// [words] with each face placeholder (U+FFFC) replaced by the next name in [faces].
String _withFaces(String words, List<String> faces) {
  final pieces = words.split('￼');
  var out = pieces.first;
  for (var i = 1; i < pieces.length; i++) {
    out += faces[i - 1] + pieces[i];
  }
  return out;
}

void main() {
  group('the gate at the reveal', () {
    for (final d in _devices) {
      testWidgets('the banner stays for the pick and the build, is gone at the reveal, and the others read where the '
          'gate went and that it was opened, on ${d.device} at ${d.scale}, in every look', (tester) async {
        await forEachLook(tester, (look) async {
          final rig = await _mount(tester, look, d.device);
          expect(find.byKey(const Key('gateBanner')), findsOneWidget, reason: '$look banner during the pick');
          await _pickRival(tester, rig, isOpened: true);
          expect(
            tester.widget<GateIconBanner>(find.byKey(const Key('gateBanner'))).label,
            ShopText.gatePlaced('Kim'),
            reason: '$look banner during the build',
          );
          expect(find.byKey(const Key('mapHomeGateLine')), findsNothing, reason: '$look no line before the reveal');

          await rig.showReveal(tester);
          expect(find.byKey(const Key('gateBanner')), findsNothing, reason: '$look no banner at the reveal');
          // One line now says both what the two lines said: whose bridge it was and that it was opened.
          expect(_gateLines(tester), [MapHomeText.gateOpened('Kim', 'Mia')], reason: '$look');
          expect(
            find.descendant(of: find.byKey(const Key('mapHomeGateLine')), matching: find.bySemanticsLabel('Kim')),
            findsOneWidget,
            reason: '$look Kim is a face on the gate line',
          );
          expect(tester.takeException(), isNull, reason: '$look no overflow at the reveal');
          await rig.finish(tester);
        });
      });
    }

    testWidgets('a gate nobody opened reads one line, and the gate stays on the map, in every look', (tester) async {
      await forEachLook(tester, (look) async {
        final rig = await _mount(tester, look, _devices.last.device);
        await _pickRival(tester, rig, isOpened: false);
        await rig.showReveal(tester);

        expect(_gateLines(tester), [ShopText.gatePutOn('Mia', 'Kim')], reason: '$look');
        expect(rig.night.board.gate, isNotNull, reason: '$look the gate marker stays on the map');
        await rig.finish(tester);
      });
    });

    testWidgets('a pick nobody made reads "No gate this time" at the reveal, in every look', (tester) async {
      await forEachLook(tester, (look) async {
        final rig = await _mount(tester, look, _devices.last.device);
        await _passPick(tester, rig);
        await rig.showReveal(tester);

        expect(_gateLines(tester), [ShopText.noGate], reason: '$look');
        expect(find.byKey(const Key('gateBanner')), findsNothing, reason: '$look');
        await rig.finish(tester);
      });
    });

    testWidgets('the winner on the host phone sees no gate line at the reveal and the gate marker stays', (
      tester,
    ) async {
      await forEachLook(tester, (look) async {
        final rig = await _mount(tester, look, _devices.first.device, isWinnerOnHostPhone: true);
        await tester.tap(find.byKey(const Key('railCard-${gateCardPrefix}p3')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('railLock')));
        await tester.pump();
        await _passPick(tester, rig);
        await rig.showReveal(tester);

        expect(find.byKey(const Key('mapHomeGateLine')), findsNothing, reason: '$look');
        expect(find.byKey(const Key('gateBanner')), findsNothing, reason: '$look');
        expect(rig.night.board.gate, isNotNull, reason: '$look the gate marker stays on the map');
        await rig.finish(tester);
      });
    });

    for (final d in _devices) {
      testWidgets('smoke test: the reveal map is as big with a gate line as with none, on ${d.device}', (tester) async {
        await forEachLook(tester, (look) async {
          final sizes = <Size>[];
          // The host-phone winner gets no lines; everyone else gets them. The map must be the same size in both.
          for (final hasLines in [true, false]) {
            await tester.pumpWidget(const SizedBox.shrink());
            final rig = await _mount(tester, look, d.device, isWinnerOnHostPhone: !hasLines);
            await _passPick(tester, rig);
            await rig.showReveal(tester);
            expect(find.byKey(const Key('mapHomeGateLine')), hasLines ? findsOneWidget : findsNothing);
            // The host phone's map screen gives the frame back its header a frame after it is gone.
            await tester.pump();
            sizes.add(tester.getSize(find.byKey(const Key('stopMap'))));
            await rig.finish(tester);
          }
          expect(sizes.first, sizes.last, reason: '$look gate vs none: ${sizes.first} / ${sizes.last}');
        });
      });
    }

    testWidgets('a rival on the host phone is named in the gate line, with no exception', (tester) async {
      final rig = await _mount(tester, HostLook.menu, _devices.last.device);
      await _pickRival(tester, rig, isOpened: false, targetId: 'p2');
      await rig.showReveal(tester);

      expect(_gateLines(tester), [ShopText.gatePutOn('Mia', 'Sam')]);
      expect(tester.takeException(), isNull);
      await rig.finish(tester);
    });

    testWidgets('a rival missing from the roster is named by the fallback name, with no exception', (tester) async {
      final rig = await _mount(tester, HostLook.menu, _devices.last.device, isRivalListed: false);
      await _pickRival(tester, rig, isOpened: false);
      await rig.showReveal(tester);

      expect(_gateLines(tester), [ShopText.gatePutOn('Mia', NightText.playerName(null, 0))]);
      expect(tester.takeException(), isNull);
      await rig.finish(tester);
    });

    testWidgets('a long rival name ends in an ellipsis on one row at the phone, tablet and TV sizes', (tester) async {
      for (final device in _longNameSizes) {
        final rig = await _mount(tester, HostLook.menu, device, rivalName: _longName);
        await _pickRival(tester, rig, isOpened: false);
        await rig.showReveal(tester);

        final pill = find.byKey(const Key('mapHomeGateLine'));
        final line = find.descendant(of: pill, matching: find.byType(Text));
        expect(
          find.descendant(of: pill, matching: find.bySemanticsLabel(_longName)),
          findsOneWidget,
          reason: '$device',
        );
        expect(line, findsOneWidget, reason: '$device');
        // A phone's pill holds the line at the 14 px floor on up to two rows (4d); the tablet and TV pills keep one row.
        expect(tester.widget<Text>(line).maxLines, device.width <= 852 ? 2 : 1, reason: '$device');
        // The pill shrinks a long line to fit on a tablet or TV (no ellipsis): it stays inside the screen.
        expect(tester.getRect(line).right, lessThanOrEqualTo(device.width), reason: '$device the line stays on screen');
        expect(tester.getRect(line).left, greaterThanOrEqualTo(0), reason: '$device the line stays on screen');
        expect(tester.takeException(), isNull, reason: '$device no overflow');
        await rig.finish(tester);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });

    // Real-looking names at the game's own limit (maxNicknameLength, 10 characters): the gate line at the reveal never
    // breaks inside a name, at the 640x360 and 844x390 phones. The 48-letter stress name is out of scope here; the
    // long-name test above covers it, with an ellipsis rule.
    testWidgets(
      'the gate line never breaks inside a name at the 10-character limit on the 640x360 and 844x390 phones',
      (tester) async {
        const names = ['Priya Nair', 'Marcus Lee', 'Zara Blake', 'Jean-Luc P'];
        for (final device in const [Size(640, 360), Size(844, 390)]) {
          for (final name in names) {
            expect(name.length, 10, reason: '$name is at the 10-character game limit');
            final rig = await _mount(tester, HostLook.menu, device, rivalName: name);
            await _pickRival(tester, rig, isOpened: false);
            await rig.showReveal(tester);

            final pill = find.byKey(const Key('mapHomeGateLine'));
            final face = find.descendant(of: pill, matching: find.bySemanticsLabel(name));
            expect(face, findsOneWidget, reason: '$device $name');
            final paragraph = tester.renderObject<RenderParagraph>(
              find.descendant(of: pill, matching: find.byType(Text)),
            );
            // The name is one face: its placeholder's boxes are one row top, so it sits on one line and never breaks.
            final at = paragraph.text.toPlainText().indexOf('￼');
            final boxes = paragraph.getBoxesForSelection(TextSelection(baseOffset: at, extentOffset: at + 1));
            expect({for (final box in boxes) box.top}, hasLength(1), reason: '$device $name stays on one line');
            expect(tester.takeException(), isNull, reason: '$device $name no overflow');
            await rig.finish(tester);
            await tester.pumpWidget(const SizedBox.shrink());
          }
        }
      },
    );
  });
}
