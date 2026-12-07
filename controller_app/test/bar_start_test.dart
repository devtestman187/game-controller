import 'package:controller/src/providers.dart';
import 'package:controller/src/ui/pad_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:protocol/protocol.dart';

import 'support/pump_app.dart';

/// The smallest screen the app runs at, the landscape phone the chip is read at and the largest one checked.
const _screens = {'568x320': Size(568, 320), '667x375': Size(667, 375), '956x440': Size(956, 440)};

/// topbar1: the bar's Start button is the floating Pause (50x50, an icon with the game's word for Start as its label):
/// the touch target it must keep at every screen is 48 dp both ways.
const _minDp = 48.0;

/// A phone that shows a game behind its controls, as the host route does, so the corner has its Pause.
class _ShownGame extends GameShownNotifier {
  @override
  bool build() => true;
}

final _pause = find.byKey(const Key('floatingPause'));
final _padStart = find.byWidgetPredicate((w) => w is SmallButton && w.button == ControllerButton.start);

/// The Pause button's label: the Semantics label its icon button carries.
String? _pauseLabel(WidgetTester tester) {
  final semantics = find.descendant(
    of: _pause,
    matching: find.byWidgetPredicate((w) => w is Semantics && w.properties.label != null),
  );
  return tester.widget<Semantics>(semantics.first).properties.label;
}

Future<TestApp> _pump(WidgetTester tester, {bool game = true, bool tv = false, Size? screen}) async {
  final app = await pumpApp(
    tester,
    paired: true,
    screen: screen ?? const Size(568, 320),
    extra: [
      if (tv) party.toyTvProvider.overrideWithValue(true),
      if (game) gameShownProvider.overrideWith(() => _ShownGame()),
    ],
  );
  app.client.emit(connected);
  await settle(tester);
  return app;
}

void main() {
  group('Start is on the pad outside a game and floats as Pause over a game', () {
    testWidgets('a game shown: the corner has a button labelled Pause and the pad has no Start', (tester) async {
      final app = await _pump(tester);
      app.client.setLayout(GameLayoutMessage(labels: {ControllerButton.start: 'Pause'}));
      await settle(tester);
      expect(_pause, findsOneWidget);
      expect(_pauseLabel(tester), 'Pause');
      expect(find.text('Start'), findsNothing);
      expect(_padStart, findsNothing, reason: 'the pad draws no second pill');
    });

    for (final mode in ['dpad', 'gyro', 'sticks']) {
      testWidgets('a game shown in $mode mode: the pad draws no Start pill', (tester) async {
        final app = await pumpApp(
          tester,
          paired: true,
          saved: {'padMode': mode},
          extra: [gameShownProvider.overrideWith(() => _ShownGame())],
        );
        app.client.emit(connected);
        await settle(tester);
        await tester.pump(const Duration(seconds: 2));
        await settle(tester);
        expect(_pause, findsOneWidget);
        expect(_padStart, findsNothing);
      });
    }

    testWidgets('a layout that hides Start: the corner has no Pause', (tester) async {
      final app = await _pump(tester);
      app.client.setLayout(GameLayoutMessage(hidden: {ControllerButton.start}));
      await settle(tester);
      expect(_pause, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the menu layout: no Pause in the corner', (tester) async {
      final app = await _pump(tester);
      app.client.setLayout(party.menuLayout);
      await settle(tester);
      expect(_pause, findsNothing);
    });

    testWidgets('no game shown: the pad keeps its Start pill and the corner has no Pause', (tester) async {
      await _pump(tester, game: false);
      expect(_pause, findsNothing);
      expect(find.text('Start'), findsOneWidget);
    });

    testWidgets('a press on the Pause button sends Start', (tester) async {
      final app = await _pump(tester);
      await tester.tap(_pause);
      await tester.pump();
      expect(app.client.inputs, ['START 0,0', '0,0']);
    });

    for (final screen in _screens.entries) {
      for (final tv in [false, true]) {
        final where = '${screen.key} in the ${tv ? 'TV' : 'menu'} look';
        testWidgets('the Pause button keeps a 48x48 target and nothing overflows at $where', (tester) async {
          await _pump(tester, tv: tv, screen: screen.value);
          final rect = tester.getRect(_pause);
          expect(rect.height, greaterThanOrEqualTo(_minDp), reason: 'height at $where');
          expect(rect.width, greaterThanOrEqualTo(_minDp), reason: 'width at $where');
          expect(tester.takeException(), isNull, reason: 'a layout error at $where');
        });
      }
    }
  });
}
