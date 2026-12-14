import 'package:controller/src/controls_settings.dart';
import 'package:controller/src/host/hosting.dart';
import 'package:controller/src/layout.dart';
import 'package:controller/src/layout_corner.dart';
import 'package:controller/src/providers.dart';
import 'package:controller/src/split_halves.dart';
import 'package:controller/src/storage.dart';
import 'package:controller/src/ui/connect_screen.dart';
import 'package:controller/src/ui/controls_layer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:party_host/testing.dart' as party_test;
import 'package:protocol/protocol.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:test_game/test_game.dart';

import 'support/fakes.dart';
import 'support/joined.dart';
import 'support/pump_app.dart';

/// The opacity the floating corner draws an item with (m12-phone-layout §0.7b): the
/// control's opacity while a game shows behind it.
double barOpacity(WidgetTester tester, Key key) =>
    tester.widget<Opacity>(find.ancestor(of: find.byKey(key), matching: find.byType(Opacity)).first).opacity;

void main() {
  group('the phone\'s capabilities (m12 §0.1)', () {
    test('the hello lists view, and the host\'s own player\'s does not', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final identity = loadIdentity(prefs);
      expect(identity.toHello().capabilities, contains(Capability.view), reason: 'a phone can show a game');

      final own = ownPlayerIdentity(identity);
      expect(own.toHello().capabilities, isNot(contains(Capability.view)), reason: 'the host draws its own game');
      expect(own.controllerId, identity.controllerId, reason: 'the same player, without one capability');
      expect(own.capabilities, [Capability.metrics, Capability.rating, Capability.layout, Capability.status]);
    });
  });

  group('the joined view (m12 §5)', () {
    testWidgets('a started view draws the Arena behind the controls, dims them and hides the status panel', (
      tester,
    ) async {
      final app = await pumpApp(tester, paired: true, saved: {'controlsOpacity': 0.6});
      app.client.emit(connected);
      app.client.setStatus(StatusMessage(text: 'Left 3/6'));
      await settle(tester);
      expect(find.byKey(const Key('statusPanel')), findsOneWidget);
      expect(layerOpacity(tester), ControlsSettings.maxOpacity, reason: 'nothing behind the controls yet');

      app.client.nowMs = 1000;
      app.client.viewStart(arenaStart());
      await settle(tester);
      expect(find.byKey(const Key('arena')), findsNothing, reason: 'nothing is drawn before the first frame');
      app.client.viewFrame(arenaFrame(0));
      await settle(tester);

      expect(find.byKey(const Key('arena')), findsOneWidget);
      expect(layerOpacity(tester), 0.6, reason: 'the saved controlsOpacity');
      expect(find.byKey(const Key('statusPanel')), findsNothing, reason: 'the game draws its own status');

      app.client.viewEnd(const ViewEndMessage(reason: ViewEndReason.finished));
      await settle(tester);
      expect(find.byKey(const Key('arena')), findsNothing);
      expect(layerOpacity(tester), ControlsSettings.maxOpacity);
      expect(find.byKey(const Key('statusPanel')), findsOneWidget);
    });

    testWidgets('a game this app does not know says to update the app', (tester) async {
      final app = await pumpApp(tester, paired: true);
      app.client.nowMs = 1000;
      app.client.viewStart(const ViewStartMessage(game: 'mystery', snapshotVersion: 1, setup: {}, hz: 60));
      await settle(tester);

      expect(find.text(updateAppText), findsOneWidget);
      expect(find.byKey(const Key('arena')), findsNothing);
    });

    testWidgets('each frame\'s sounds play once through the party sound player', (tester) async {
      final sounds = party_test.FakeSoundPlayer();
      final app = await pumpApp(tester, paired: true, extra: [party.soundPlayerProvider.overrideWithValue(sounds)]);
      // Three steps, each arriving on time: the phone's clock is the host's,
      // as it is on a fast network.
      app.client.nowMs = 1000;
      app.client.viewStart(arenaStart());
      await settle(tester);
      app.client.viewFrame(arenaFrame(1, sounds: const ['hit']));
      app.client.nowMs = 1016;
      app.client.viewFrame(arenaFrame(2, atMs: 1016));
      app.client.nowMs = 1032;
      app.client.viewFrame(arenaFrame(3, atMs: 1032, sounds: const ['snap']));
      await settle(tester);
      expect(sounds.played, ['hit', 'snap'], reason: 'in step order');

      await settle(tester);
      expect(sounds.played, hasLength(2), reason: 'a frame\'s sounds play once, however many ticks draw it');
    });

    testWidgets('the game and the controls both fill the safe area, and the controls\' metrics measure all of it', (
      tester,
    ) async {
      // A notch: 48 + 48 across and 24 down are not ours to draw on.
      await joined(tester, padding: const FakeViewPadding(left: 48, top: 24, right: 48));
      expect(find.byKey(const Key('arena')), findsOneWidget);

      // The screen is 852 × 393; inside the safe area it is 756 × 369, and
      // the game takes all of it, from the very top.
      expect(tester.getRect(find.byType(FrameView)), const Rect.fromLTWH(48, 24, 756, 369));
      // There is no bar strip: the controls and their touch map take the whole
      // 369 px, and keep clear of the floating corner themselves.
      expect(tester.getRect(find.byType(ControlsLayer)), const Rect.fromLTWH(48, 24, 756, 369));
      final container = ProviderScope.containerOf(tester.element(find.byType(ControlsLayer)));
      final metrics = container.read(phoneMetricsProvider);
      expect(metrics.active, isTrue, reason: 'connected, so the touch metrics record');
      final map = metrics.segment?.map;
      expect(map?.widthMm, closeTo(756 / phonePxPerMm, 1e-9), reason: 'the body\'s width, not the screen\'s');
      expect(map?.heightMm, closeTo(369 / phonePxPerMm, 1e-9), reason: 'the body\'s height: all of the safe area');
    });

    final rallyLayout = GameLayoutMessage(
      modes: ['halves', 'dpad'],
      defaultMode: 'halves',
      hidden: {ControllerButton.a, ControllerButton.b, ControllerButton.x, ControllerButton.y},
    );

    // A joined phone splits the halves like the host phone: the left pad at the left edge, the right pad at the right.
    for (final (size, leftPad, rightPad) in [
      (const Size(844, 390), const Rect.fromLTRB(24, 56, 181.5, 374), const Rect.fromLTRB(662.5, 56, 820, 374)),
      (const Size(640, 360), const Rect.fromLTRB(24, 56, 130.5, 344), const Rect.fromLTRB(509.5, 56, 616, 344)),
    ]) {
      final label = '${size.width.toInt()}x${size.height.toInt()}';
      testWidgets('a joined phone splits the halves to the two screen edges, $label', (tester) async {
        final app = await joined(tester, screen: size);
        app.client.setLayout(rallyLayout);
        await settle(tester);
        final left = tester.getRect(find.byKey(const Key('halvesLeft')));
        final right = tester.getRect(find.byKey(const Key('halvesRight')));
        expect(left.left, leftPad.left + 4, reason: 'the left margin 24 and the half\'s 4');
        expect(size.width - right.right, left.left, reason: 'the right pad is the left pad mirrored');
        expect(right.right, rightPad.right - 4);
        expect(right.left, greaterThan(size.width / 2), reason: 'the right pad is under the right thumb');
        expect(left.width, right.width);
        expect(find.byKey(const Key('faceButtons')), findsNothing, reason: 'no face square behind the right half');
        // A tap on each pad steers its way.
        for (final (pad, want) in [(left, '-1,0'), (right, '1,0')]) {
          final touch = await tester.startGesture(pad.center);
          await tester.pump(const Duration(milliseconds: 20));
          expect(app.client.inputs.last, want, reason: 'a touch on $pad');
          await touch.up();
          await tester.pump(const Duration(milliseconds: 20));
        }
        // Nothing the phone draws overlaps a pad: the status pill, the corner, the round strip, Select and the summary.
        final pads = [leftPad, rightPad];
        final seen = <String, Rect>{};
        for (final key in ['statusPill', 'statusPanel', 'floatingCorner', 'roundStrip', 'inputSummary']) {
          if (find.byKey(Key(key)).evaluate().isNotEmpty) seen[key] = tester.getRect(find.byKey(Key(key)).first);
        }
        seen['select'] = tester.getRect(find.text('Select').first);
        expect(seen.keys, containsAll(['floatingCorner', 'select', 'inputSummary']));
        for (final MapEntry(key: name, value: r) in seen.entries) {
          for (final p in pads) {
            expect(p.overlaps(r), isFalse, reason: '$name $r over the pad $p at $label');
          }
        }
      });
    }

    // 6K: the status pill, its drift bar and the round strip stay in the free middle, clear of both pads and the corner.
    for (final size in const [Size(844, 390), Size(640, 360)]) {
      final label = '${size.width.toInt()}x${size.height.toInt()}';
      testWidgets('a joined phone in halves split keeps the pill, its bar and the round strip off the pads, $label', (
        tester,
      ) async {
        final app = await pumpApp(tester, paired: true, screen: size, saved: const {'statsConsent': true});
        app.client.emit(connected.copyWith(player: 1));
        app.client.setStatus(
          StatusMessage(text: '2nd Lap 1/3 5', progress: 0.5, shape: const StatusShape.circle(color: 0xFF3366CC)),
        );
        await settle(tester);
        app.client.nowMs = 1000;
        app.client.viewStart(
          ViewStartMessage(
            game: arenaModule.id,
            snapshotVersion: arenaModule.snapshotVersion,
            setup: arenaSetup,
            hz: 60,
            round: 1,
            rounds: 3,
          ),
        );
        await settle(tester);
        app.client.viewFrame(arenaFrame(0));
        app.client.setLayout(rallyLayout);
        await settle(tester);

        final pads = [
          tester.getRect(find.byKey(const Key('halvesLeft'))),
          tester.getRect(find.byKey(const Key('halvesRight'))),
        ];
        expect(pads[1].left, greaterThan(size.width / 2), reason: 'split');
        expect(find.byKey(const Key('roundStrip')), findsOneWidget);
        expect(find.byKey(const Key('statusPill')), findsOneWidget);
        expect(
          find.byKey(const Key('statusProgress')),
          findsNothing,
          reason: 'the pill rule: no progress bar at $label',
        );
        final readouts = <String, Rect>{
          'statusPill': tester.getRect(find.byKey(const Key('statusPill'))),
          'roundStrip': tester.getRect(find.byKey(const Key('roundStrip'))),
          if (find.byKey(const Key('statusProgress')).evaluate().isNotEmpty)
            'statusProgress': tester.getRect(find.byKey(const Key('statusProgress'))),
        };
        final corner = tester.getRect(find.byKey(const Key('floatingCorner')));
        for (final MapEntry(key: name, value: r) in readouts.entries) {
          for (final p in pads) {
            expect(p.overlaps(r), isFalse, reason: '$name $r over the pad $p at $label');
          }
          if (name != 'roundStrip') {
            expect(corner.overlaps(r), isFalse, reason: '$name $r over the corner $corner at $label');
          }
        }
        // The pill's text, when it has any, is drawn whole inside the pill.
        final pill = readouts['statusPill']!.inflate(0.5);
        for (final text
            in find.descendant(of: find.byKey(const Key('statusPill')), matching: find.byType(Text)).evaluate()) {
          final box = tester.getRect(find.byWidget(text.widget));
          expect(
            pill.contains(box.topLeft) && pill.contains(box.bottomRight),
            isTrue,
            reason: 'the pill text $box is clipped by the pill $pill at $label',
          );
        }
      });
    }

    // 6K: a joined phone in halves mode splits while a game runs (host wait included), and not once the game is over.
    testWidgets('a joined phone splits while the game runs and waits for the host, and not at the results or menu', (
      tester,
    ) async {
      final app = await joined(tester, screen: const Size(844, 390));
      app.client.setLayout(rallyLayout);
      await settle(tester);
      final container = ProviderScope.containerOf(tester.element(find.byType(ControlsLayer)));
      bool split() => container.read(splitHalvesProvider);
      expect(split(), isTrue, reason: 'during play');
      expect(tester.getRect(find.byKey(const Key('halvesRight'))).left, greaterThan(844 / 2));

      app.client.hostAway(30);
      await settle(tester);
      expect(split(), isTrue, reason: 'the host is away, the last frame stays');
      app.client.hostBack();
      await settle(tester);

      app.client.emit(connected.reconnecting(attempt: 1));
      await settle(tester);
      expect(container.read(hostWaitProvider), isNotNull, reason: 'a dropped link is a host wait');
      expect(split(), isTrue, reason: 'during the host wait after a drop');
      app.client.emit(connected);
      await settle(tester);

      app.client.viewStart(arenaStart());
      await settle(tester);
      app.client.viewFrame(arenaFrame(0));
      await settle(tester);
      expect(split(), isTrue, reason: 'a game running again');

      app.client.viewEnd(
        const ViewEndMessage(
          reason: ViewEndReason.finished,
          result: ViewResult(outcome: ViewOutcome.win, points: 5, round: 1, of: 3, place: 1),
        ),
      );
      await settle(tester);
      expect(find.byKey(const Key('resultCard')), findsOneWidget);
      expect(split(), isFalse, reason: 'the results screen, halves still selected');

      app.client.viewEnd(const ViewEndMessage(reason: ViewEndReason.finished));
      await settle(tester);
      expect(container.read(hostWaitProvider), isNull);
      expect(container.read(viewActiveProvider), isFalse);
      expect(split(), isFalse, reason: 'the menu, halves still selected');

      // Game 2 after the menu: the split comes back with the next game.
      app.client.viewStart(arenaStart());
      await settle(tester);
      app.client.viewFrame(arenaFrame(0));
      await settle(tester);
      expect(split(), isTrue, reason: 'game 2 running after the menu');
    });

    testWidgets('a joined phone on the results card goes to a wait state on host-away and keeps the split', (
      tester,
    ) async {
      final app = await joined(tester, screen: const Size(844, 390));
      app.client.setLayout(rallyLayout);
      await settle(tester);
      final container = ProviderScope.containerOf(tester.element(find.byType(ControlsLayer)));
      bool split() => container.read(splitHalvesProvider);

      app.client.viewStart(arenaStart());
      await settle(tester);
      app.client.viewFrame(arenaFrame(0));
      await settle(tester);
      app.client.viewEnd(
        const ViewEndMessage(
          reason: ViewEndReason.finished,
          result: ViewResult(outcome: ViewOutcome.win, points: 5, round: 1, of: 3, place: 1),
        ),
      );
      await settle(tester);
      expect(find.byKey(const Key('resultCard')), findsOneWidget);
      expect(split(), isFalse, reason: 'the results card, halves still selected');

      // The view sends HostAway, which clears the result (view.dart:148). That makes it a wait state,
      // so the pads go back to the edges, the same as host-away during play.
      app.client.hostAway(30);
      await settle(tester);
      expect(split(), isTrue, reason: 'host-away clears the result into a wait state');
    });

    testWidgets('a joined tablet keeps both halves side by side in the left thumb area', (tester) async {
      final app = await joined(tester, screen: const Size(1280, 800), tablet: true);
      app.client.setLayout(rallyLayout);
      await settle(tester);
      final left = tester.getRect(find.byKey(const Key('halvesLeft')));
      final right = tester.getRect(find.byKey(const Key('halvesRight')));
      expect(left.left, 28, reason: 'the left margin 24 and the half\'s 4');
      expect(right.left - left.right, 8, reason: 'side by side, a small gap');
      expect(right.right, lessThan(1280 / 2), reason: 'both halves stay under the left thumb');
      expect(left.width, right.width);
    });

    testWidgets('a joined phone in D-pad mode keeps its D-pad and face square', (tester) async {
      final app = await joined(tester, saved: const {'statsConsent': true, 'padMode': 'dpad'});
      app.client.setLayout(GameLayoutMessage());
      await settle(tester);
      expect(find.byKey(const Key('halvesLeft')), findsNothing);
      expect(find.byKey(const Key('dpad')), findsOneWidget);
      expect(find.byKey(const Key('faceButtons')), findsOneWidget);
      final dpad = tester.getRect(find.byKey(const Key('dpad')));
      expect(dpad.left, lessThan(852 / 2), reason: 'the D-pad stays under the left thumb');
    });

    testWidgets('a new client starts with no view, as when this phone starts hosting', (tester) async {
      await joined(tester);
      expect(find.byKey(const Key('arena')), findsOneWidget);

      // This phone starts hosting: its own player's client takes the screens
      // (m12 §3), and that client has seen no view.
      final container = ProviderScope.containerOf(tester.element(find.byType(ControlsLayer)));
      container.read(ownClientProvider.notifier).set(FakeClient());
      await settle(tester);

      expect(find.byKey(const Key('arena')), findsNothing);
      expect(layerOpacity(tester), ControlsSettings.maxOpacity);
    });

    testWidgets('showing the app again starts the sound engine once while a game is shown', (tester) async {
      final sounds = party_test.FakeSoundPlayer();
      final app = await pumpApp(tester, paired: true, extra: [party.soundPlayerProvider.overrideWithValue(sounds)]);
      app.client.nowMs = 1000;
      app.client.viewStart(arenaStart());
      await settle(tester);
      expect(sounds.restarts, 0);

      // The phone locked or another app took it, then back: iOS stopped the
      // app's sound (s5c).
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);

      expect(sounds.restarts, 1);
    });
  });

  group('the corner over a game (m12-phone-layout §0.7b, topbar1)', () {
    testWidgets('over a game the corner shows Pause and the dots, and the badge, at the controls\' opacity', (
      tester,
    ) async {
      final app = await pumpApp(tester, paired: true, saved: {'controlsOpacity': 0.6});
      app.client.emit(connected.copyWith(player: 1));
      await settle(tester);
      // Controller mode: the dots alone, and the host's name waits in the menu.
      expect(find.byKey(const Key('floatingDots')), findsOneWidget);
      expect(find.byKey(const Key('floatingPause')), findsNothing);
      expect(find.byKey(const Key('partyMenu')), findsNothing);
      expect(find.textContaining('Android TV'), findsNothing);

      app.client.nowMs = 1000;
      app.client.viewStart(arenaStart());
      await settle(tester);
      app.client.viewFrame(arenaFrame(0));
      await settle(tester);

      // Over the game: the player's badge, and Pause and the dots at the corner.
      expect(find.byKey(const Key('playerBadge')), findsOneWidget);
      // The look's badge, wearing player 1's character (M13 step 8, rule 7).
      final badge = tester.widget<party.ToyBadge>(find.byType(party.ToyBadge));
      expect(badge.number, 1);
      expect(badge.character, party.ToyCharacter.forPlayer(1));
      expect(find.byKey(const Key('linkDownDot')), findsNothing, reason: 'the link is up');
      expect(find.byKey(const Key('floatingPause')), findsOneWidget);
      expect(find.byKey(const Key('floatingDots')), findsOneWidget);
      // Nothing else: no host name, no ping, no status panel.
      expect(find.textContaining('Android TV'), findsNothing);
      expect(find.byKey(const Key('pingStats')), findsNothing);
      expect(find.byKey(const Key('statusPanel')), findsNothing);
      // Drawn at the controls' opacity, the saved one.
      expect(barOpacity(tester, const Key('floatingDots')), 0.6);
      expect(barOpacity(tester, const Key('floatingPause')), 0.6);
      // The player's badge, in the status pill, follows the same opacity.
      expect(barOpacity(tester, const Key('playerBadge')), 0.6);
    });

    testWidgets('the menu\'s connection row opens the Connect screen, so a joined game can always be left', (
      tester,
    ) async {
      await joined(tester);
      expect(tester.getSize(find.byKey(const Key('floatingDots'))), const Size(50, 50));

      await tester.tap(find.byKey(const Key('floatingDots')));
      await settle(tester);
      expect(tester.getSize(find.byKey(const Key('partyMenuTv'))).height, greaterThanOrEqualTo(48));
      await tester.tap(find.byKey(const Key('partyMenuTv')));
      await settle(tester);
      expect(find.byType(ConnectScreen), findsOneWidget);
      expect(find.text('Connect to a screen'), findsOneWidget);
    });

    testWidgets('the menu holds the three modes, and picking one switches the pad', (tester) async {
      await joined(tester);
      expect(find.byKey(const Key('inputSummary')), findsOneWidget, reason: 'the D-pad mode is on');

      await tester.tap(find.byKey(const Key('floatingDots')));
      await settle(tester);
      expect(find.text('D-pad'), findsOneWidget);
      expect(find.text('Gyro'), findsOneWidget);
      expect(find.text('Sticks'), findsOneWidget);

      await tester.tap(find.byKey(const Key('partyMenuMode-sticks')));
      await settle(tester);
      expect(find.byKey(const Key('leftStick')), findsOneWidget);
      expect(find.byKey(const Key('inputSummary')), findsNothing);

      // Back again, the same way.
      await tester.tap(find.byKey(const Key('partyMenuMode-dpad')));
      await settle(tester);
      expect(find.byKey(const Key('inputSummary')), findsOneWidget);
    });

    testWidgets('the menu holds the mode in use\'s settings, which open the dialog', (tester) async {
      await joined(tester);

      // D-pad has nothing to tune: the menu is the three modes alone.
      await tester.tap(find.byKey(const Key('floatingDots')));
      await settle(tester);
      expect(find.byKey(const Key('partyMenuTune')), findsNothing);
      await tester.tap(find.byKey(const Key('partyMenuMode-sticks')));
      await settle(tester);

      // Sticks adds "Stick settings" under the modes, and it opens the dialog.
      expect(find.byKey(const Key('partyMenuTune')), findsOneWidget);
      expect(find.text('Stick settings'), findsOneWidget);
      await tester.tap(find.byKey(const Key('partyMenuTune')));
      await settle(tester);
      expect(find.byKey(const Key('stickFloating')), findsOneWidget);

      // Done closes it, and the pad is still on the sticks.
      await tester.tap(find.text('Done'));
      await settle(tester);
      expect(find.byKey(const Key('leftStick')), findsOneWidget);
    });

    testWidgets('the corner keeps its touch sizes over a game, and the pad\'s body is the whole screen (C14 to C16)', (
      tester,
    ) async {
      final app = await pumpApp(tester, paired: true);
      app.client.emit(connected.copyWith(player: 1));
      await settle(tester);
      // The dots before the game: the size the corner must keep.
      final dots = tester.getSize(find.byKey(const Key('floatingDots')));
      expect(dots.width, greaterThanOrEqualTo(48));
      expect(dots.height, greaterThanOrEqualTo(48));

      app.client.nowMs = 1000;
      app.client.viewStart(arenaStart());
      await settle(tester);
      app.client.viewFrame(arenaFrame(0));
      await settle(tester);

      expect(tester.getSize(find.byKey(const Key('floatingDots'))), dots);
      final pause = tester.getSize(find.byKey(const Key('floatingPause')));
      expect(pause.width, greaterThanOrEqualTo(48));
      expect(pause.height, greaterThanOrEqualTo(48));
      // The corner is the 106 x 50 group at the top right, and Pause does not overlap the dots.
      final group = cornerRect(const Size(852, 393));
      expect(
        tester
            .getRect(find.byKey(const Key('floatingPause')))
            .overlaps(tester.getRect(find.byKey(const Key('floatingDots')))),
        isFalse,
      );
      expect(tester.getRect(find.byKey(const Key('floatingCorner'))), group);
      // No bar strip: the body `leftPadRects` measures the controls in is the whole screen.
      expect(tester.getRect(find.byType(ControlsLayer)), const Rect.fromLTWH(0, 0, 852, 393));
    });

    testWidgets('the corner goes back to the dots alone when the game ends', (tester) async {
      final app = await joined(tester);
      expect(find.byKey(const Key('floatingPause')), findsOneWidget);

      app.client.viewEnd(const ViewEndMessage(reason: ViewEndReason.finished));
      await settle(tester);

      expect(find.byKey(const Key('floatingPause')), findsNothing);
      expect(find.byKey(const Key('floatingDots')), findsOneWidget);
      expect(find.byKey(const Key('linkDownDot')), findsNothing);
      // The host's name and the mode labels are in the menu.
      await tester.tap(find.byKey(const Key('floatingDots')));
      await settle(tester);
      expect(
        find.descendant(of: find.byKey(const Key('partyMenuTv')), matching: find.textContaining('Android TV')),
        findsOneWidget,
      );
      expect(find.text('D-pad'), findsOneWidget, reason: 'the mode labels are in the menu');
    });
  });

  group('a round the host abandoned (m12 §0.5)', () {
    testWidgets('says the host was away too long, then goes after a moment', (tester) async {
      final app = await joined(tester);
      app.client.viewEnd(const ViewEndMessage(reason: ViewEndReason.abandoned));
      await settle(tester);
      expect(find.byKey(const Key('abandonedNotice')), findsOneWidget);
      expect(find.text('The host was away too long, so the round ended.'), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
      expect(find.byKey(const Key('abandonedNotice')), findsNothing);
    });

    testWidgets('a round that finished shows no notice', (tester) async {
      final app = await joined(tester);
      app.client.viewEnd(const ViewEndMessage(reason: ViewEndReason.finished));
      await settle(tester);
      expect(find.byKey(const Key('abandonedNotice')), findsNothing);
    });
  });
}
