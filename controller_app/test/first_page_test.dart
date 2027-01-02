// The app's first page: an iPhone goes straight to the new game on bare paper, every other device to the old game, and
// a game that did not start says so in words a child can read.
import 'dart:async';
import 'dart:io';

import 'package:controller/src/home/home_text.dart';
import 'package:controller/src/new_game/first_page.dart';
import 'package:controller/src/new_game/game_door.dart';
import 'package:controller/src/new_game/map_home_off.dart';
import 'package:controller/src/new_game/not_started_page.dart';
import 'package:controller/src/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;

import 'support/pump_app.dart';
import 'support/test_font.dart';

const _paper = Color(0xFFFFF6E4);

class _FakeDoor implements GameDoor {
  final _end = Completer<DoorEnd>();
  int opened = 0;

  @override
  Future<DoorEnd> open() {
    opened++;
    return _end.future;
  }

  /// The door ends like this: one pump for the page to hear it, one for its picture.
  Future<void> ends(WidgetTester tester, DoorEnd end) async {
    _end.complete(end);
    await tester.pump();
    await tester.pump();
  }
}

/// A stand-in for the old game that counts how often it is started.
class _OldGame extends StatefulWidget {
  const _OldGame(this.starts);

  final List<String> starts;

  @override
  State<_OldGame> createState() => _OldGameState();
}

class _OldGameState extends State<_OldGame> {
  @override
  void initState() {
    super.initState();
    widget.starts.add('old game');
  }

  @override
  Widget build(BuildContext context) => const ColoredBox(color: Color(0xFF7ACB5A));
}

Future<(_FakeDoor, List<String>)> _open(WidgetTester tester, {bool iPhone = true, bool tablet = false}) async {
  final door = _FakeDoor();
  final starts = <String>[];
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        isIOSProvider.overrideWithValue(iPhone),
        isTabletProvider.overrideWithValue(tablet),
        gameDoorProvider.overrideWithValue(door),
      ],
      child: FirstPage(oldGame: _OldGame(starts)),
    ),
  );
  await tester.pump();
  return (door, starts);
}

/// A landscape iPhone of [size]; [sides] and [bottom] are its safe area's insets.
void _screen(WidgetTester tester, Size size, {double sides = 0, double bottom = 0, double textScale = 1}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.view.padding = FakeViewPadding(left: sides, right: sides, bottom: bottom);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

void main() {
  // The words are measured in the fonts a phone draws them with.
  setUpAll(loadHostFonts);

  testWidgets('an iPhone shows bare paper, opens the door once and starts nothing of the old game', (tester) async {
    final (door, starts) = await _open(tester);
    expect(door.opened, 1);
    expect(starts, isEmpty);
    expect(tester.widget<ColoredBox>(find.byType(ColoredBox)).color, _paper);
    expect(tester.getRect(find.byType(ColoredBox)), Offset.zero & const Size(800, 600));
    expect(find.byType(RichText), findsNothing);
    await door.ends(tester, DoorEnd.newGame);
    expect(starts, isEmpty, reason: 'the page stays bare under the game');
    expect(find.byType(ColoredBox), findsOneWidget);
    expect(door.opened, 1);
  });

  testWidgets('an iPad opens the new game as an iPhone does', (tester) async {
    final (door, starts) = await _open(tester, tablet: true);
    expect(door.opened, 1);
    expect(starts, isEmpty);
  });

  testWidgets('an Android phone and tablet start the old game at once and never open the door', (tester) async {
    for (final tablet in [false, true]) {
      final (door, starts) = await _open(tester, iPhone: false, tablet: tablet);
      expect(starts, ['old game'], reason: 'Android, tablet $tablet');
      expect(door.opened, 0);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('asked for the old game at the icon, the app goes on to it', (tester) async {
    final (door, starts) = await _open(tester);
    await door.ends(tester, DoorEnd.oldGame);
    expect(starts, ['old game']);
    expect(find.byType(NotStartedPage), findsNothing);
  });

  testWidgets('a game that did not start says so, and its button starts the old game', (tester) async {
    final (door, starts) = await _open(tester);
    await door.ends(tester, DoorEnd.notStarted);
    expect(
      [for (final text in tester.widgetList<Text>(find.byType(Text))) text.data],
      ['The game did not start.', 'Close the app and open it again.', 'Old game'],
    );
    expect(starts, isEmpty);
    await tester.tap(find.text('Old game'));
    await tester.pump();
    expect(starts, ['old game']);
    expect(door.opened, 1);
  });

  testWidgets('with an engine that runs and never drew, the page has its two lines and no old game', (tester) async {
    final (door, starts) = await _open(tester);
    await door.ends(tester, DoorEnd.neverDrew);
    expect(
      [for (final text in tester.widgetList<Text>(find.byType(Text))) text.data],
      ['The game did not start.', 'Close the app and open it again.'],
    );
    expect(find.byType(party.ToyButton), findsNothing);
    expect(starts, isEmpty);
  });

  for (final (name, size, sides, bottom, scale) in [
    ('the smallest iPhone', const Size(568, 320), 0.0, 0.0, 1.0),
    ('the smallest iPhone with large text', const Size(568, 320), 0.0, 0.0, 1.3),
    ('an iPhone 13', const Size(844, 390), 47.0, 21.0, 1.0),
    ('the largest iPhone', const Size(956, 440), 62.0, 21.0, 1.0),
  ]) {
    testWidgets('the words can be read on $name', (tester) async {
      _screen(tester, size, sides: sides, bottom: bottom, textScale: scale);
      final (door, _) = await _open(tester);
      await door.ends(tester, DoorEnd.notStarted);
      expect(tester.takeException(), isNull);
      final safe = Rect.fromLTRB(sides, 0, size.width - sides, size.height - bottom);
      final words = find.byType(RichText);
      expect(words, findsNWidgets(3));
      for (final element in words.evaluate()) {
        final text = element.widget as RichText;
        final said = text.text.toPlainText();
        final rect = tester.getRect(find.byWidget(text));
        expect(safe.contains(rect.topLeft) && safe.contains(rect.bottomRight), isTrue, reason: '$said at $rect');
        final style = text.text.style!;
        // The phone's floor is 14; these lines are all there is to read, so they stand well over it.
        expect(text.textScaler.scale(style.fontSize!), greaterThanOrEqualTo(18), reason: said);
        // At most two lines: a line is at least as high as its font size.
        expect(rect.height, lessThan(style.fontSize! * scale * 3), reason: said);
        expect(_contrast(style.color!, _paper), greaterThanOrEqualTo(4.5), reason: said);
      }
      expect(tester.getSize(find.byType(party.ToyButton)).height, greaterThanOrEqualTo(48));
    });
  }

  testWidgets('the old Home has no button of the trial, and none of its words', (tester) async {
    await pumpApp(tester, isIOS: true, toConnect: false, saved: {'showTips': false});
    expect(find.text(HomeText.joinGame), findsOneWidget);
    expect(find.textContaining('Speed test'), findsNothing);
    expect(find.textContaining('trial'), findsNothing);
  });

  test('the old 3D map is off on an iPhone, where its file is the new game, and unchanged elsewhere', () {
    bool on(TargetPlatform platform, {bool flag = false, bool release = true}) =>
        mapHomeOn(flag: flag, release: release, web: false, platform: platform);
    expect(on(TargetPlatform.iOS), isFalse);
    expect(on(TargetPlatform.iOS, flag: true, release: false), isFalse);
    expect(on(TargetPlatform.android), isFalse);
    expect(on(TargetPlatform.android, flag: true), isTrue);
    expect(on(TargetPlatform.windows, flag: true), isTrue);
  });

  test('the app starts with the first page and without the old map', () {
    // main() cannot be run in a test, so the wiring is read from the source.
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains('child: const FirstPage(oldGame: ControllerApp()),'));
    expect(main, contains('mapHomeOffOverride,'));
  });
}

/// The contrast of two colors (WCAG 2).
double _contrast(Color a, Color b) {
  final lights = [a.computeLuminance() + 0.05, b.computeLuminance() + 0.05]..sort();
  return lights[1] / lights[0];
}
