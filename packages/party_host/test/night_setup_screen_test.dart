import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/night_pick.dart';
import 'package:party_host/src/night/night_pick_provider.dart';
import 'package:party_host/src/night/night_played_store.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/night_setup_options.dart';
import 'package:party_host/src/night/variant.dart';
import 'package:party_host/src/ui/night_setup_widgets.dart';
import 'package:puzzle_game/puzzle_game.dart' show Level;

import 'support/all_looks.dart';
import 'support/host_harness.dart';
import 'support/night_harness.dart';
import 'support/toy_fonts.dart';

/// The owner's rule: every touch target is at least this many logical pixels on a side.
const _minTargetDp = 48.0;

/// The smallest text a chip shows on a phone, in logical pixels.
const _minTextDp = 14.0;

/// How far under a size the floating-point noise of the frame's scale may measure and still count as that size.
const _toleranceDp = 0.01;

/// How far one drag of the list scrolls, in frame px.
const _dragPx = 300.0;

/// The phones the screen must fit, as portrait phones: 360x640 and the narrowest, 320x640.
const _phones = {'360x640': Size(360, 640), '320x640': Size(320, 640)};

/// A screen so tall that the whole list is built, to look at every row at once.
const _tallScreen = Size(960, 4000);

/// The text the setup shows outside its chips: the five row labels, the picker's help line and the cat note.
final _labelTexts = [
  NightSetupText.nightType,
  NightSetupText.howLong,
  NightSetupText.games,
  NightSetupText.easiest,
  NightSetupText.hardest,
  NightSetupText.whoPicks,
  NightSetupText.pickerHelp(NightPicker.host),
  NightSetupText.catNote,
];

/// The prefs key the settings are saved under.
const _prefsKey = 'party_night_settings_v1';

/// The list's own scrollable.
Finder _list() => find.descendant(of: find.byKey(const Key('nightSetupList')), matching: find.byType(Scrollable));

/// Every chip's key, one per option the screen offers. [rally] adds the Car speed buttons, which show only on a [tablet]
/// with Wind-Up Rally in the pool.
List<Key> _chipKeys({bool tablet = false, bool rally = false}) => [
  const Key('setupKids'),
  const Key('setupNightType-quick'),
  const Key('setupNightType-cityRush'),
  for (final length in NightSetupOptions.offeredLengths) Key('setupLength-${length.name}'),
  for (final game in NightSetupOptions.offeredGamesFor(rallyOffered: tablet)) Key('setupGame-${game.name}'),
  for (final level in Level.values) Key('setupEasiest-${level.name}'),
  for (final level in Level.values) Key('setupHardest-${level.name}'),
  for (final picker in NightSetupOptions.offeredPickers) Key('setupPicker-${picker.name}'),
  if (rally) ...const [
    Key('setupRallySpeedDown'),
    Key('setupRallySpeedUp'),
    Key('setupRallyCarSizeDown'),
    Key('setupRallyCarSizeUp'),
  ],
];

/// What [finder] measures on the device, in logical pixels: the frame scales its layout, so the corners go through the
/// transforms.
Size _onScreen(WidgetTester tester, Finder finder) {
  final box = tester.renderObject<RenderBox>(finder);
  final topLeft = box.localToGlobal(Offset.zero);
  final bottomRight = box.localToGlobal(box.size.bottomRight(Offset.zero));
  return Size(bottomRight.dx - topLeft.dx, bottomRight.dy - topLeft.dy);
}

/// The screen alone in the frame at [size] in [look], on a phone host; on a [tablet] host, which offers Wind-Up Rally.
Future<void> _pumpSetup(WidgetTester tester, HostLook look, Size size, {bool tablet = false}) => pumpHostLook(
  tester,
  look,
  screen: const NightSetupScreen(),
  size: size,
  framed: true,
  overrides: [rallyOfferedProvider.overrideWithValue(tablet)],
);

/// In a City Rush night the "How long" row is the start card's fixed pill, with no 3 and no 5 rounds chip.
void _expectCityRushLength(WidgetTester tester) {
  expect(find.byKey(const Key('nightCityRushLength')), findsOneWidget, reason: 'the fixed pill shows');
  expect(find.text(NightText.cityRushGames), findsOneWidget);
  expect(find.byKey(const Key('setupLength-three')), findsNothing, reason: 'no 3 rounds chip in City Rush');
  expect(find.byKey(const Key('setupLength-five')), findsNothing, reason: 'no 5 rounds chip in City Rush');
}

/// Scrolls the list until the chip [key] shows.
Future<Finder> _reach(WidgetTester tester, Key key) async {
  final finder = find.byKey(key);
  await tester.scrollUntilVisible(finder, _dragPx, scrollable: _list());
  return finder;
}

NightSettings _settings(WidgetTester tester) => appContainer(tester).read(nightSettingsProvider);

/// Whether the primary focus sits on the widget keyed [key], or under it.
bool _focusUnder(String key) {
  final target = find.byKey(Key(key)).evaluate();
  final context = FocusManager.instance.primaryFocus?.context;
  if (target.isEmpty || context == null) return false;
  var found = context == target.first;
  context.visitAncestorElements((element) {
    if (element == target.first) found = true;
    return !found;
  });
  return found;
}

String _heldBy() {
  final node = FocusManager.instance.primaryFocus;
  return 'primaryFocus=${node?.debugLabel} context=${node?.context?.widget.runtimeType}';
}

/// Puts Wind-Up Rally in the night's pool, which is what shows the rally's two rows.
void _poolRally(WidgetTester tester) {
  appContainer(tester)
      .read(nightSettingsProvider.notifier)
      .update(const NightSettings().copyWith(pool: {'windUpRally'}));
}

void main() {
  setUpAll(loadLookFonts);

  for (final phone in _phones.entries) {
    for (final look in HostLook.values) {
      final label = '${phone.key}/${look.name}';
      testWidgets('at $label the screen has no overflow, every row is reached by scrolling and every chip is at '
          'least 48 dp with text of at least 14 dp', (tester) async {
        await _pumpSetup(tester, look, phone.value, tablet: true);
        expect(tester.takeException(), isNull, reason: 'nothing overflows at $label');
        for (final key in _chipKeys(tablet: true)) {
          final finder = await _reach(tester, key);
          final size = _onScreen(tester, finder);
          expect(size.width, greaterThanOrEqualTo(_minTargetDp - _toleranceDp), reason: '$key is wide enough');
          expect(size.height, greaterThanOrEqualTo(_minTargetDp - _toleranceDp), reason: '$key is tall enough');
          final text = tester.widget<Text>(find.descendant(of: finder, matching: find.byType(Text)));
          final scale = phone.value.width / 960;
          expect(text.style?.fontSize, isNotNull, reason: '$key has a text size');
          expect((text.style?.fontSize ?? 0) * scale, greaterThanOrEqualTo(_minTextDp - _toleranceDp));
        }
        expect(tester.takeException(), isNull, reason: 'scrolling overflows nothing at $label');
      });

      testWidgets('at $label the Done button is on screen with the list scrolled to its end, and the last row can be '
          'tapped', (tester) async {
        await _pumpSetup(tester, look, phone.value);
        await tester.fling(_list(), const Offset(0, -4000), 4000);
        await tester.pumpAndSettle();
        final done = find.byKey(const Key('setupDone'));
        expect(done, findsOneWidget);
        final rect = tester.getRect(done);
        final screen = Offset.zero & phone.value;
        final corners = [tester.getTopLeft(done), tester.getBottomRight(done), tester.getCenter(done)];
        expect(corners.every(screen.contains), isTrue, reason: 'Done is inside the screen, rect $rect');

        // The Bolts section is under the rows, so from the list's end the last row is reached by scrolling up.
        final vote = find.byKey(const Key('setupPicker-vote'));
        await tester.scrollUntilVisible(vote, -_dragPx, scrollable: _list());
        await tester.tap(vote);
        await tester.pumpAndSettle();
        expect(_settings(tester).picker, NightPicker.vote, reason: 'the last row was tapped');
        expect(find.text(NightSetupText.pickerVoteHelp), findsOneWidget, reason: 'the Vote help line shows');
      });
    }
  }

  for (final phone in _phones.entries) {
    for (final look in HostLook.values) {
      testWidgets(
        'at ${phone.key}/${look.name} the row labels, the help line and the cat note show text of at least 14 dp',
        (tester) async {
          await _pumpSetup(tester, look, phone.value);
          for (final text in _labelTexts) {
            final finder = find.text(text);
            await tester.scrollUntilVisible(finder, _dragPx, scrollable: _list());
            expect(finder, findsOneWidget, reason: '"$text" is on the screen');
            final scale = HostFrameInfo.maybeOf(tester.element(finder))?.scale ?? 1;
            final fontSize = tester.widget<Text>(finder).style?.fontSize ?? 0;
            expect(
              fontSize * scale,
              greaterThanOrEqualTo(_minTextDp - _toleranceDp),
              reason: '"$text" is at least 14 dp',
            );
          }
        },
      );
    }
  }

  testWidgets("Done is the footer's button: below 48 dp on a phone like every footer button (knownBelow48Host), and "
      'always on screen', (tester) async {
    await forEachLook(tester, (look) async {
      for (final phone in _phones.values) {
        await _pumpSetup(tester, look, phone);
        await tester.fling(_list(), const Offset(0, -4000), 4000);
        await tester.pumpAndSettle();
        final done = find.byKey(const Key('setupDone'));
        expect(done, findsOneWidget, reason: 'Done is in the footer at ${look.name} $phone');
        expect(_onScreen(tester, done).height, lessThan(_minTargetDp), reason: 'Done is a footer button, under 48 dp');
        final screen = Offset.zero & phone;
        final corners = [tester.getTopLeft(done), tester.getBottomRight(done), tester.getCenter(done)];
        expect(corners.every(screen.contains), isTrue, reason: 'Done is on screen at ${look.name} $phone');
      }
    });
  });

  testWidgets('every chip of every row is drawn, and no row offers Rotating, Arena Race, 8 rounds or the cat', (
    tester,
  ) async {
    await _pumpSetup(tester, HostLook.menu, _tallScreen, tablet: true);
    for (final key in _chipKeys(tablet: true)) {
      expect(find.byKey(key), findsOneWidget, reason: '$key is a chip of the screen');
    }
    for (final word in ['Rotating', 'Arena Race', '8 rounds', 'Cat', 'Chaos']) {
      expect(find.text(word), findsNothing, reason: 'no chip says $word');
    }
    expect(find.text(NightSetupText.catNote), findsOneWidget, reason: 'the cat is only a note');
    expect(find.byType(NightSetupChip), findsNWidgets(_chipKeys(tablet: true).length));
  });

  testWidgets('a phone host offers no Wind-Up Rally chip, and a stored pool naming it shows no rally rows', (
    tester,
  ) async {
    await _pumpSetup(tester, HostLook.menu, _tallScreen);
    expect(find.byKey(const Key('setupGame-windUpRally')), findsNothing, reason: 'not offered on a phone host');
    expect(find.byType(NightSetupChip), findsNWidgets(_chipKeys().length));
    _poolRally(tester);
    await tester.pumpAndSettle();
    expect(find.text('Laps'), findsNothing);
    expect(find.text('Steering help'), findsNothing);
  });

  testWidgets('the rally rows are hidden while Wind-Up Rally is not in the pool', (tester) async {
    await _pumpSetup(tester, HostLook.menu, _tallScreen, tablet: true);
    expect(find.text('Laps'), findsNothing);
    expect(find.text('Steering help'), findsNothing);
    expect(find.text('Drift'), findsNothing);
    expect(find.byKey(const Key('setupRallyLaps-3')), findsNothing);
  });

  testWidgets('with Wind-Up Rally in the pool the rally rows show, and a tap sets the laps and the steering help', (
    tester,
  ) async {
    await _pumpSetup(tester, HostLook.menu, _tallScreen, tablet: true);
    _poolRally(tester);
    await tester.pumpAndSettle();
    expect(find.text('Laps'), findsOneWidget);
    expect(find.text('Steering help'), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(const Key('setupRallyHelp-off')), matching: find.text('Off')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byKey(const Key('setupRallyHelp-strong')), matching: find.text('Strong')),
      findsOneWidget,
    );
    expect(_settings(tester).rallyLaps, 5, reason: 'the default is five laps');
    expect(_settings(tester).steeringHelp, RallySteeringHelp.light, reason: 'the default is light help');
    expect(find.text('Drift'), findsOneWidget);
    for (final (name, word) in [('quick', 'Quick'), ('normal', 'Normal'), ('slow', 'Slow')]) {
      expect(
        find.descendant(of: find.byKey(Key('setupRallyDrift-$name')), matching: find.text(word)),
        findsOneWidget,
        reason: 'the Drift choice "$word"',
      );
    }
    expect(_settings(tester).drift, RallyDrift.normal, reason: 'the default is Normal drift');

    await tester.tap(find.byKey(const Key('setupRallyLaps-3')));
    await tester.pumpAndSettle();
    expect(_settings(tester).rallyLaps, 3);

    await tester.tap(find.byKey(const Key('setupRallyHelp-strong')));
    await tester.pumpAndSettle();
    expect(_settings(tester).steeringHelp, RallySteeringHelp.strong);
    final prefs = appContainer(tester).read(prefsProvider);
    expect(prefs.getString(_prefsKey), contains('"rallyLaps":3'), reason: 'the laps are saved');
    expect(prefs.getString(_prefsKey), contains('"steeringHelp":"strong"'), reason: 'the help is saved');

    await tester.tap(find.byKey(const Key('setupRallyDrift-slow')));
    await tester.pumpAndSettle();
    expect(_settings(tester).drift, RallyDrift.slow);
    expect(prefs.getString(_prefsKey), contains('"drift":"slow"'), reason: 'the Drift choice is saved');
  });

  /// The words in the Car speed row's value text.
  String speedWords(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('setupRallySpeedValue'))).data!;

  testWidgets(
    'the Car speed row is minus, the speed and plus; 1x is the default; four taps on plus reach 2x and save it',
    (tester) async {
      await _pumpSetup(tester, HostLook.menu, _tallScreen, tablet: true);
      _poolRally(tester);
      await tester.pumpAndSettle();
      expect(find.text('Car speed'), findsOneWidget);
      expect(
        find.descendant(of: find.byKey(const Key('setupRallySpeedDown')), matching: find.text('−')),
        findsOneWidget,
      );
      expect(find.descendant(of: find.byKey(const Key('setupRallySpeedUp')), matching: find.text('+')), findsOneWidget);
      expect(speedWords(tester), '1x');
      expect(_settings(tester).rallySpeed, 1.0, reason: 'the default is 1x');
      expect(find.byKey(const Key('setupRallySpeed-1.25')), findsNothing, reason: 'no chip per speed any more');

      for (final word in ['1.25x', '1.5x', '1.75x', '2x']) {
        await tester.tap(find.byKey(const Key('setupRallySpeedUp')));
        await tester.pumpAndSettle();
        expect(speedWords(tester), word);
      }
      expect(_settings(tester).rallySpeed, 2.0);
      final prefs = appContainer(tester).read(prefsProvider);
      expect(prefs.getString(_prefsKey), contains('"rallySpeed":2.0'), reason: 'the Car speed is saved');

      await tester.tap(find.byKey(const Key('setupRallySpeedDown')));
      await tester.pumpAndSettle();
      expect(speedWords(tester), '1.75x');
      expect(_settings(tester).rallySpeed, 1.75);
      expect(prefs.getString(_prefsKey), contains('"rallySpeed":1.75'));
    },
  );

  testWidgets('plus at 5x and minus at 1x change nothing', (tester) async {
    await _pumpSetup(tester, HostLook.menu, _tallScreen, tablet: true);
    _poolRally(tester);
    await tester.pumpAndSettle();
    final atOne = _settings(tester);
    await tester.tap(find.byKey(const Key('setupRallySpeedDown')));
    await tester.pumpAndSettle();
    expect(_settings(tester), atOne, reason: 'minus at 1x');
    expect(speedWords(tester), '1x');

    final notifier = appContainer(tester).read(nightSettingsProvider.notifier);
    notifier.update(atOne.copyWith(rallySpeed: 4.75));
    await tester.pumpAndSettle();
    expect(speedWords(tester), '4.75x');
    await tester.tap(find.byKey(const Key('setupRallySpeedUp')));
    await tester.pumpAndSettle();
    expect(speedWords(tester), '5x');
    final atFive = _settings(tester);
    expect(atFive.rallySpeed, 5.0);
    await tester.tap(find.byKey(const Key('setupRallySpeedUp')));
    await tester.pumpAndSettle();
    expect(_settings(tester), atFive, reason: 'plus at 5x');
    expect(speedWords(tester), '5x');
    expect(tester.takeException(), isNull);
  });

  testWidgets('with remote keys focus reaches minus and plus, they step the speed, and focus stays on plus at 5x', (
    tester,
  ) async {
    await _pumpSetup(tester, HostLook.tv, _tallScreen, tablet: true);
    _poolRally(tester);
    await tester.pumpAndSettle();

    // The list has no first focus of its own: the remote starts on the first chip, then D-pad moves reach the rest.
    final firstChip = find.descendant(of: find.byKey(const Key('setupKids')), matching: find.byType(GestureDetector));
    Focus.of(tester.element(firstChip)).requestFocus();
    await tester.pump();
    var moves = 0;
    while (!_focusUnder('setupRallySpeedDown') && !_focusUnder('setupRallySpeedUp') && moves < 40) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      moves++;
    }
    // Moving down from the row above lands on whichever button is nearer; left of it is minus.
    if (_focusUnder('setupRallySpeedUp')) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
    }
    expect(_focusUnder('setupRallySpeedDown'), isTrue, reason: 'focus reaches minus: ${_heldBy()}');
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pump();
    expect(_settings(tester).rallySpeed, 1.0, reason: 'minus at 1x does nothing');
    expect(_focusUnder('setupRallySpeedDown'), isTrue, reason: 'focus stays on minus at 1x: ${_heldBy()}');

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(_focusUnder('setupRallySpeedUp'), isTrue, reason: 'one move right reaches plus: ${_heldBy()}');
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(_settings(tester).rallySpeed, 1.5, reason: 'two presses on plus');

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pump();
    expect(_settings(tester).rallySpeed, 1.25, reason: 'minus steps down');

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    for (var press = 0; press < 20; press++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pump();
    }
    expect(_settings(tester).rallySpeed, 5.0, reason: 'plus stops at 5x');
    expect(speedWords(tester), '5x');
    expect(_focusUnder('setupRallySpeedUp'), isTrue, reason: 'focus stays on plus at 5x: ${_heldBy()}');
    expect(tester.takeException(), isNull);
  });

  final speedRowSizes = {..._phones, 'tv 1920x1080': const Size(1920, 1080)};
  for (final size in speedRowSizes.entries) {
    for (final look in HostLook.values) {
      testWidgets('at ${size.key}/${look.name} the Car speed row is readable: both buttons 48 dp, text 14 dp, one '
          'line, nothing clipped at 4.75x', (tester) async {
        await _pumpSetup(tester, look, size.value, tablet: true);
        _poolRally(tester);
        appContainer(tester).read(nightSettingsProvider.notifier).update(_settings(tester).copyWith(rallySpeed: 4.75));
        await tester.pumpAndSettle();
        final screen = Offset.zero & size.value;
        for (final key in const [Key('setupRallySpeedDown'), Key('setupRallySpeedUp')]) {
          final finder = await _reach(tester, key);
          final box = _onScreen(tester, finder);
          expect(box.width, greaterThanOrEqualTo(_minTargetDp - _toleranceDp), reason: '$key is wide enough');
          expect(box.height, greaterThanOrEqualTo(_minTargetDp - _toleranceDp), reason: '$key is tall enough');
          final text = tester.widget<Text>(find.descendant(of: finder, matching: find.byType(Text)));
          final scale = HostFrameInfo.maybeOf(tester.element(finder))?.scale ?? 1;
          expect((text.style?.fontSize ?? 0) * scale, greaterThanOrEqualTo(_minTextDp - _toleranceDp), reason: '$key');
          expect(tester.getTopLeft(finder).dx, greaterThanOrEqualTo(screen.left), reason: '$key starts on screen');
          expect(tester.getBottomRight(finder).dx, lessThanOrEqualTo(screen.right), reason: '$key ends on screen');
        }
        final valueFinder = await _reach(tester, const Key('setupRallySpeedValue'));
        final value = tester.widget<Text>(valueFinder);
        final scale = HostFrameInfo.maybeOf(tester.element(valueFinder))?.scale ?? 1;
        final fontSize = value.style?.fontSize ?? 0;
        expect(fontSize * scale, greaterThanOrEqualTo(_minTextDp - _toleranceDp), reason: 'the speed text 14 dp');
        expect(value.data, '4.75x');
        final painter = TextPainter(
          text: TextSpan(text: value.data, style: value.style),
          textDirection: TextDirection.ltr,
        )..layout();
        final shown = tester.renderObject<RenderBox>(valueFinder).size;
        expect(shown.width, greaterThanOrEqualTo(painter.width), reason: 'the speed text is not clipped');
        expect(shown.height, lessThan(painter.height * 1.5), reason: 'the speed is one line, not two');
        expect(tester.takeException(), isNull, reason: 'nothing overflows');
      });
    }
  }

  /// The words in the Car size row's value text.
  String sizeWords(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('setupRallyCarSizeValue'))).data!;

  testWidgets('the Car size row is minus, the size and plus; 100% is the default; minus steps down to 50% and saves', (
    tester,
  ) async {
    await _pumpSetup(tester, HostLook.menu, _tallScreen, tablet: true);
    _poolRally(tester);
    await tester.pumpAndSettle();
    expect(find.text('Car size'), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(const Key('setupRallyCarSizeDown')), matching: find.text('−')),
      findsOneWidget,
    );
    expect(find.descendant(of: find.byKey(const Key('setupRallyCarSizeUp')), matching: find.text('+')), findsOneWidget);
    expect(sizeWords(tester), '100%');
    expect(_settings(tester).rallyCarSize, 1.0, reason: 'the default is 100%');
    final prefs = appContainer(tester).read(prefsProvider);
    final steps = {'90%': 0.9, '80%': 0.8, '70%': 0.7, '60%': 0.6, '50%': 0.5};
    for (final step in steps.entries) {
      await tester.tap(find.byKey(const Key('setupRallyCarSizeDown')));
      await tester.pumpAndSettle();
      expect(sizeWords(tester), step.key);
      expect(_settings(tester).rallyCarSize, step.value);
    }
    expect(prefs.getString(_prefsKey), contains('"rallyCarSize":0.5'), reason: 'the Car size is saved');
    await tester.tap(find.byKey(const Key('setupRallyCarSizeUp')));
    await tester.pumpAndSettle();
    expect(sizeWords(tester), '60%');
    expect(_settings(tester).rallyCarSize, 0.6);
    expect(_settings(tester).rallySpeed, 1.0, reason: 'the Car speed is not touched');
  });

  testWidgets('plus at 100% and minus at 50% change nothing', (tester) async {
    await _pumpSetup(tester, HostLook.menu, _tallScreen, tablet: true);
    _poolRally(tester);
    await tester.pumpAndSettle();
    final atFull = _settings(tester);
    await tester.tap(find.byKey(const Key('setupRallyCarSizeUp')));
    await tester.pumpAndSettle();
    expect(_settings(tester), atFull, reason: 'plus at 100%');
    expect(sizeWords(tester), '100%');
    final notifier = appContainer(tester).read(nightSettingsProvider.notifier);
    notifier.update(atFull.copyWith(rallyCarSize: 0.5));
    await tester.pumpAndSettle();
    final atHalf = _settings(tester);
    await tester.tap(find.byKey(const Key('setupRallyCarSizeDown')));
    await tester.pumpAndSettle();
    expect(_settings(tester), atHalf, reason: 'minus at 50%');
    expect(sizeWords(tester), '50%');
    expect(tester.takeException(), isNull);
  });

  testWidgets('with remote keys focus stays on the Car size ends and the buttons step the size', (tester) async {
    await _pumpSetup(tester, HostLook.tv, _tallScreen, tablet: true);
    _poolRally(tester);
    await tester.pumpAndSettle();
    final firstChip = find.descendant(of: find.byKey(const Key('setupKids')), matching: find.byType(GestureDetector));
    Focus.of(tester.element(firstChip)).requestFocus();
    await tester.pump();
    var moves = 0;
    while (!_focusUnder('setupRallyCarSizeDown') && !_focusUnder('setupRallyCarSizeUp') && moves < 60) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      moves++;
    }
    if (_focusUnder('setupRallyCarSizeUp')) {
      // At 100% plus is the end: it does nothing and keeps the focus.
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pump();
      expect(_settings(tester).rallyCarSize, 1.0, reason: 'plus at 100% does nothing');
      expect(_focusUnder('setupRallyCarSizeUp'), isTrue, reason: 'focus stays on plus at 100%: ${_heldBy()}');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
    }
    expect(_focusUnder('setupRallyCarSizeDown'), isTrue, reason: 'focus reaches minus: ${_heldBy()}');
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(_settings(tester).rallyCarSize, 0.8, reason: 'two presses on minus');
    for (var press = 0; press < 10; press++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.select);
      await tester.pump();
    }
    expect(_settings(tester).rallyCarSize, 0.5, reason: 'minus stops at 50%');
    expect(_focusUnder('setupRallyCarSizeDown'), isTrue, reason: 'focus stays on minus at 50%: ${_heldBy()}');
    expect(tester.takeException(), isNull);
  });

  for (final size in speedRowSizes.entries) {
    for (final look in HostLook.values) {
      testWidgets('at ${size.key}/${look.name} the Car size row is readable: both buttons 48 dp, text 14 dp, one '
          'line, nothing clipped at 100%', (tester) async {
        await _pumpSetup(tester, look, size.value, tablet: true);
        _poolRally(tester);
        await tester.pumpAndSettle();
        final screen = Offset.zero & size.value;
        for (final key in const [Key('setupRallyCarSizeDown'), Key('setupRallyCarSizeUp')]) {
          final finder = await _reach(tester, key);
          final box = _onScreen(tester, finder);
          expect(box.width, greaterThanOrEqualTo(_minTargetDp - _toleranceDp), reason: '$key is wide enough');
          expect(box.height, greaterThanOrEqualTo(_minTargetDp - _toleranceDp), reason: '$key is tall enough');
          expect(tester.getTopLeft(finder).dx, greaterThanOrEqualTo(screen.left), reason: '$key starts on screen');
          expect(tester.getBottomRight(finder).dx, lessThanOrEqualTo(screen.right), reason: '$key ends on screen');
        }
        final valueFinder = await _reach(tester, const Key('setupRallyCarSizeValue'));
        final value = tester.widget<Text>(valueFinder);
        final scale = HostFrameInfo.maybeOf(tester.element(valueFinder))?.scale ?? 1;
        expect((value.style?.fontSize ?? 0) * scale, greaterThanOrEqualTo(_minTextDp - _toleranceDp));
        expect(value.data, '100%');
        final painter = TextPainter(
          text: TextSpan(text: value.data, style: value.style),
          textDirection: TextDirection.ltr,
        )..layout();
        final shown = tester.renderObject<RenderBox>(valueFinder).size;
        expect(shown.width, greaterThanOrEqualTo(painter.width), reason: 'the size text is not clipped');
        expect(shown.height, lessThan(painter.height * 1.5), reason: 'the size is one line, not two');
        expect(tester.takeException(), isNull, reason: 'nothing overflows');
      });
    }
  }

  for (final phone in _phones.entries) {
    for (final look in HostLook.values) {
      testWidgets('at ${phone.key}/${look.name} the rally rows fit: labels at 14 dp, chips at 48 dp and 14 dp text, '
          'no overflow', (tester) async {
        await _pumpSetup(tester, look, phone.value, tablet: true);
        _poolRally(tester);
        await tester.pumpAndSettle();
        final scale = phone.value.width / 960;
        for (final label in ['Laps', 'Steering help', 'Drift', 'Car speed', 'Car size']) {
          final finder = find.text(label);
          await tester.scrollUntilVisible(finder, _dragPx, scrollable: _list());
          expect(finder, findsOneWidget, reason: '"$label" is on the screen');
          final labelScale = HostFrameInfo.maybeOf(tester.element(finder))?.scale ?? 1;
          final fontSize = tester.widget<Text>(finder).style?.fontSize ?? 0;
          expect(fontSize * labelScale, greaterThanOrEqualTo(_minTextDp - _toleranceDp), reason: '"$label" 14 dp');
          // A label is one line of text; two lines of it is the most the row may take.
          expect(_onScreen(tester, finder).height, lessThanOrEqualTo(2 * fontSize * labelScale * 1.5 + _toleranceDp));
        }
        // The labels end at the last row; _reach only scrolls down, so go back to the top first.
        await tester.drag(_list(), const Offset(0, 6000));
        await tester.pumpAndSettle();
        final chips = [
          for (final laps in rallyLapChoices) Key('setupRallyLaps-$laps'),
          for (final help in RallySteeringHelp.values) Key('setupRallyHelp-${help.name}'),
          for (final drift in RallyDrift.values) Key('setupRallyDrift-${drift.name}'),
          const Key('setupRallySpeedDown'),
          const Key('setupRallySpeedUp'),
          const Key('setupRallyCarSizeDown'),
          const Key('setupRallyCarSizeUp'),
        ];
        for (final key in chips) {
          final finder = await _reach(tester, key);
          final size = _onScreen(tester, finder);
          expect(size.width, greaterThanOrEqualTo(_minTargetDp - _toleranceDp), reason: '$key is wide enough');
          expect(size.height, greaterThanOrEqualTo(_minTargetDp - _toleranceDp), reason: '$key is tall enough');
          final text = tester.widget<Text>(find.descendant(of: finder, matching: find.byType(Text)));
          expect((text.style?.fontSize ?? 0) * scale, greaterThanOrEqualTo(_minTextDp - _toleranceDp), reason: '$key');
        }
        expect(tester.takeException(), isNull, reason: 'nothing overflows at ${phone.key}/${look.name}');
      });
    }
  }

  testWidgets('a tap changes the setting and the saved prefs, and a refused toggle changes nothing', (tester) async {
    await _pumpSetup(tester, HostLook.menu, _tallScreen);
    final prefs = appContainer(tester).read(prefsProvider);

    await tester.tap(find.byKey(const Key('setupLength-five')));
    await tester.pumpAndSettle();
    expect(_settings(tester).length, NightLength.five);
    expect(prefs.getString(_prefsKey), contains('"length":"five"'), reason: 'the change is saved');

    await tester.tap(find.byKey(const Key('setupGame-shapeRace')));
    await tester.pumpAndSettle();
    expect(_settings(tester).pool, {'bumperRound'}, reason: 'Shape Race is off, the Bumper Round stays');

    final before = _settings(tester);
    await tester.tap(find.byKey(const Key('setupGame-bumperRound')));
    await tester.pumpAndSettle();
    expect(_settings(tester), before, reason: 'the last game cannot be turned off');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Hardest Medium leaves no Block Castle in the playable pool, and Easiest above Hardest moves Hardest up',
    (tester) async {
      await _pumpSetup(tester, HostLook.menu, _tallScreen);
      await tester.tap(find.byKey(const Key('setupHardest-medium')));
      await tester.pumpAndSettle();
      expect(_settings(tester).difficultyMax, Level.medium);
      final library = testMaps();
      final playable = [
        for (final variant in launchVariants((mapId) => mapTierLevel(library, mapId)))
          if (nightPlayableGames.contains(variant.game)) variant,
      ];
      final pool = variantPool(playable, _settings(tester));
      expect(pool, isNotEmpty, reason: 'Medium still plays some variant');
      expect(pool.where((variant) => variant.mapId == 'block-castle'), isEmpty, reason: 'Block Castle is Hard');
      await tester.tap(find.byKey(const Key('setupEasiest-hard')));
      await tester.pumpAndSettle();
      expect(_settings(tester).difficultyMin, Level.hard);
      expect(_settings(tester).difficultyMax, Level.hard, reason: 'Hardest moved up to Easiest');
    },
  );

  testWidgets('"Kids night" gives the Kids preset and then reads chosen', (tester) async {
    await _pumpSetup(tester, HostLook.menu, _tallScreen);
    await tester.tap(find.byKey(const Key('setupKids')));
    await tester.pumpAndSettle();
    expect(_settings(tester), NightSettings.kids);
    expect(_settings(tester).isKids, isTrue);
    final chip = tester.widget<NightSetupChip>(find.byKey(const Key('setupKids')));
    expect(chip.isSelected, isTrue, reason: 'the Kids chip reads chosen while the preset is on');
  });

  testWidgets('a running night shows the settings read-only: every chip is disabled', (tester) async {
    await _pumpSetup(tester, HostLook.menu, _tallScreen);
    appContainer(tester).read(partyNightProvider.notifier).start(length: NightLength.three, awards: threeAwards);
    await tester.pumpAndSettle();
    for (final key in _chipKeys()) {
      expect(tester.widget<NightSetupChip>(find.byKey(key)).onPressed, isNull, reason: '$key is disabled');
    }
    final before = _settings(tester);
    await tester.tap(find.byKey(const Key('setupLength-five')), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(_settings(tester), before, reason: 'a tap on a disabled chip changes nothing');
  });

  testWidgets('a running night on a tablet with Wind-Up Rally shows the Car speed buttons read-only, at 1x too', (
    tester,
  ) async {
    await _pumpSetup(tester, HostLook.menu, _tallScreen, tablet: true);
    _poolRally(tester);
    await tester.pumpAndSettle();
    expect(_settings(tester).rallySpeed, 1.0, reason: 'the speed sits at 1x, so minus is at its end');
    appContainer(tester).read(partyNightProvider.notifier).start(length: NightLength.three, awards: threeAwards);
    await tester.pumpAndSettle();
    for (final key in _chipKeys(tablet: true, rally: true)) {
      expect(tester.widget<NightSetupChip>(find.byKey(key)).onPressed, isNull, reason: '$key is disabled');
    }
    expect(
      tester.widget<NightSetupChip>(find.byKey(const Key('setupRallySpeedDown'))).onPressed,
      isNull,
      reason: 'minus at its 1x end has no no-op callback while the night runs',
    );
    final before = _settings(tester);
    await tester.tap(find.byKey(const Key('setupRallySpeedUp')), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(_settings(tester), before, reason: 'a tap on a disabled plus changes nothing');
    expect(speedWords(tester), '1x');
  });

  testWidgets('the night type chips select, City Rush forces five rounds and locks three rounds, and both are saved', (
    tester,
  ) async {
    await _pumpSetup(tester, HostLook.menu, _tallScreen);
    final prefs = appContainer(tester).read(prefsProvider);
    final quick = tester.widget<NightSetupChip>(find.byKey(const Key('setupNightType-quick')));
    expect(quick.isSelected, isTrue, reason: 'a Quick night is the default');

    await tester.tap(find.byKey(const Key('setupNightType-cityRush')));
    await tester.pumpAndSettle();
    expect(_settings(tester).cityRush, isTrue);
    expect(_settings(tester).length, NightLength.five, reason: 'City Rush is five games');
    expect(prefs.getString(_prefsKey), contains('"cityRush":true'), reason: 'City Rush is saved');
    expect(find.text(NightSetupText.cityRushHelp), findsOneWidget, reason: 'the City Rush line shows');
    _expectCityRushLength(tester);

    await tester.tap(find.byKey(const Key('setupNightType-quick')));
    await tester.pumpAndSettle();
    expect(_settings(tester).cityRush, isFalse);
    expect(prefs.getString(_prefsKey), contains('"cityRush":false'), reason: 'the Quick night is saved');
    expect(find.text(NightSetupText.cityRushHelp), findsNothing, reason: 'the City Rush line is gone');
    expect(find.byKey(const Key('nightCityRushLength')), findsNothing, reason: 'a Quick night has no fixed pill');
    for (final key in const [Key('setupLength-three'), Key('setupLength-five')]) {
      expect(tester.widget<NightSetupChip>(find.byKey(key)).onPressed, isNotNull, reason: '$key is on again');
    }
    await tester.tap(find.byKey(const Key('setupLength-three')));
    await tester.pumpAndSettle();
    expect(_settings(tester).length, NightLength.three, reason: 'a Quick night can be three rounds');
    await tester.tap(find.byKey(const Key('setupLength-five')));
    await tester.pumpAndSettle();
    expect(_settings(tester).length, NightLength.five);
    expect(tester.takeException(), isNull);
  });

  for (final phone in _phones.entries) {
    for (final look in HostLook.values) {
      testWidgets('at ${phone.key}/${look.name} City Rush is reached by scrolling and locks three rounds', (
        tester,
      ) async {
        await _pumpSetup(tester, look, phone.value);
        await tester.tap(await _reach(tester, const Key('setupNightType-cityRush')));
        await tester.pumpAndSettle();
        expect(_settings(tester).cityRush, isTrue, reason: 'City Rush is on at ${phone.key}/${look.name}');
        await tester.scrollUntilVisible(find.byKey(const Key('nightCityRushLength')), _dragPx, scrollable: _list());
        _expectCityRushLength(tester);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('a Kids night can be City Rush, and the Kids chip still reads chosen', (tester) async {
    await _pumpSetup(tester, HostLook.menu, _tallScreen);
    await tester.tap(find.byKey(const Key('setupKids')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('setupNightType-cityRush')));
    await tester.pumpAndSettle();
    expect(_settings(tester).isKids, isTrue, reason: 'a City Rush Kids night is still Kids');
    expect(tester.widget<NightSetupChip>(find.byKey(const Key('setupKids'))).isSelected, isTrue);
  });

  testWidgets('City Rush then Kids: the night stays City Rush and the Kids chip reads chosen', (tester) async {
    await _pumpSetup(tester, HostLook.menu, _tallScreen);
    await tester.tap(find.byKey(const Key('setupNightType-cityRush')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('setupKids')));
    await tester.pumpAndSettle();
    expect(_settings(tester).cityRush, isTrue, reason: 'Kids keeps the City Rush night type');
    expect(_settings(tester).length, NightLength.five);
    expect(_settings(tester).isKids, isTrue);
    expect(tester.widget<NightSetupChip>(find.byKey(const Key('setupKids'))).isSelected, isTrue);
    expect(tester.widget<NightSetupChip>(find.byKey(const Key('setupNightType-cityRush'))).isSelected, isTrue);
    expect(tester.widget<NightSetupChip>(find.byKey(const Key('setupNightType-quick'))).isSelected, isFalse);
  });

  testWidgets('Quick then Kids: the night is Kids with three rounds and is not City Rush', (tester) async {
    await _pumpSetup(tester, HostLook.menu, _tallScreen);
    await tester.tap(find.byKey(const Key('setupKids')));
    await tester.pumpAndSettle();
    expect(_settings(tester).cityRush, isFalse);
    expect(_settings(tester).length, NightLength.three);
    expect(_settings(tester).isKids, isTrue);
    expect(tester.widget<NightSetupChip>(find.byKey(const Key('setupNightType-quick'))).isSelected, isTrue);
  });

  testWidgets('Done leaves the screen', (tester) async {
    await pumpHostLook(tester, HostLook.menu, screen: const StubHome(), framed: true);
    Navigator.of(tester.element(find.byType(StubHome)))
        .push(MaterialPageRoute<void>(builder: (_) => const NightSetupScreen()));
    await tester.pumpAndSettle();
    expect(find.byType(NightSetupScreen), findsOneWidget);
    await tester.tap(find.byKey(const Key('setupDone')));
    await tester.pumpAndSettle();
    expect(find.byType(NightSetupScreen), findsNothing);
  });

  group('the start card', () {
    Future<void> pumpStart(WidgetTester tester, HostLook look, NightSettings settings) async {
      final fake = await pumpHostLook(tester, look, screen: const NightStartScreen(seed: 7));
      fake.removeController('p2');
      fake.emit();
      appContainer(tester).read(nightSettingsProvider.notifier).update(settings);
      await tester.pumpAndSettle();
    }

    testWidgets('with the host picking it has the two game buttons and the Set up button', (tester) async {
      await forEachLook(tester, (look) async {
        await pumpStart(tester, look, const NightSettings(picker: NightPicker.host));
        expect(find.byKey(const Key('nightShapeRace')), findsOneWidget);
        expect(find.byKey(const Key('nightBumper')), findsOneWidget);
        expect(find.byKey(const Key('nightStartPick')), findsNothing);
        expect(find.text(NightText.pickRound(1)), findsOneWidget);
        await tester.tap(find.byKey(const Key('nightSetup')));
        await tester.pumpAndSettle();
        expect(find.byType(NightSetupScreen), findsOneWidget, reason: 'Set up opens the setup screen');
      });
    });

    testWidgets('the header segment writes the length to the settings', (tester) async {
      await pumpStart(tester, HostLook.menu, const NightSettings());
      await tester.tap(find.text(NightText.fiveRounds));
      await tester.pumpAndSettle();
      expect(_settings(tester).length, NightLength.five);
    });

    testWidgets('with the director picking it has one start button and says the games are picked', (tester) async {
      await forEachLook(tester, (look) async {
        await pumpStart(tester, look, const NightSettings());
        expect(find.byKey(const Key('nightStartPick')), findsOneWidget);
        expect(find.byKey(const Key('nightShapeRace')), findsNothing);
        expect(find.byKey(const Key('nightBumper')), findsNothing);
        expect(find.text(NightSetupText.gamesPickedForYou), findsOneWidget);
        expect(find.text(NightText.pickRound(1)), findsNothing);
      });
    });

    testWidgets('the app default, with nothing saved, is the director start card', (tester) async {
      // The real settings notifier, not the harness's host-picks one, over empty prefs.
      await pumpHost(tester, screen: const NightStartScreen(seed: 7), hostPicks: false);
      expect(appContainer(tester).read(nightSettingsProvider).picker, NightPicker.director);
      expect(find.byKey(const Key('nightStartPick')), findsOneWidget);
      expect(find.byKey(const Key('nightShapeRace')), findsNothing);
      expect(find.text(NightSetupText.gamesPickedForYou), findsOneWidget);
    });

    testWidgets('the start button with a Bumper Round pool opens the Arena waiting card, one variant played', (
      tester,
    ) async {
      await pumpStart(tester, HostLook.menu, const NightSettings(pool: {'bumperRound'}));
      await tester.tap(find.byKey(const Key('nightStartPick')));
      await tester.pumpAndSettle();
      expect(find.byType(GameScreen), findsOneWidget);
      final pick = appContainer(tester).read(nightPickProvider);
      expect(pick?.variant.game, VariantGame.bumperRound);
      expect(NightPlayedStore(appContainer(tester).read(prefsProvider)).load(), [pick?.variant.id]);
    });

    testWidgets('the start button with a Shape Race pool and one player opens the puzzle', (tester) async {
      await pumpStart(tester, HostLook.menu, const NightSettings(pool: {'shapeRace'}));
      await tester.tap(find.byKey(const Key('nightStartPick')));
      // The puzzle's clock keeps running, so the route is let in with a few frames instead of settling.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(PuzzleScreen), findsOneWidget);
      final pick = appContainer(tester).read(nightPickProvider);
      expect(NightPlayedStore(appContainer(tester).read(prefsProvider)).load(), [pick?.variant.id]);
    });
  });
}
