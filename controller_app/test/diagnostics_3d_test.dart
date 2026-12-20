import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:godot_host/godot_host.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:party_host/party_host.dart' show ToyButton;

import 'support/pump_app.dart';
import 'support/readability_probe.dart';
import 'support/test_font.dart';
import 'touch_targets_test.dart' show minTargetDp;

const _app = '2026-12-19T10:00:00.000Z app v=1.0.17 build=42 os=iOS 26 model=iPad';

/// The steps of a run that reached the screen and then ended with no exit line: the verdict calls it bad.
const _onScreen = [
  party.GodotStep.launch,
  party.GodotStep.view,
  party.GodotStep.firstFrame,
  party.GodotStep.connected,
  party.GodotStep.ready,
  party.GodotStep.shown,
];

/// A screen tall enough to build the whole page at once, so an absent section is really absent.
const _tall = Size(852, 4000);

/// The smallest phone the app runs at, and a common landscape phone.
const _phones = <({Size device, String label})>[
  (device: Size(568, 320), label: '568x320'),
  (device: Size(844, 390), label: '844x390'),
];

late Directory tmp;
late Directory dir;

party.GodotRunStore _store(String version) =>
    party.GodotRunStore(dir: dir, version: version, now: () => DateTime.utc(2026, 12, 19, 10));

/// A folder holding one bad run of 1.0.17 as the previous run. With [blocked] the store of 1.0.17 starts after it, so
/// that version is blocked; without, 1.0.18 starts and is allowed.
party.GodotRunStore _afterBadRun({required bool blocked}) {
  dir.createSync(recursive: true);
  final first = _store('1.0.17')..begin(_app);
  for (final step in _onScreen) {
    first.step(step);
  }
  final store = _store(blocked ? '1.0.17' : '1.0.18')
    ..begin(_app.replaceFirst('1.0.17', blocked ? '1.0.17' : '1.0.18'));
  return store;
}

/// A folder with a run that ended well: no problem kept, nothing blocked.
party.GodotRunStore _cleanStore() {
  dir.createSync(recursive: true);
  return _store('1.0.18')..begin(_app);
}

List<Override> _on(party.GodotRunStore? store) => [
  godotKeepsRunningProvider.overrideWithValue(true),
  godotRunStoreProvider.overrideWithValue(store),
];

/// Opens Diagnostics under the overrides, on a fresh app.
Future<void> _open(WidgetTester tester, List<Override> extra, {Size screen = _tall}) async {
  await tester.pumpWidget(const SizedBox());
  await pumpApp(tester, isIOS: true, extra: extra, screen: screen);
  // An unpaired launch has no floating dots: its Connect screen has the Diagnostics button.
  await tester.tap(find.byTooltip('Diagnostics'));
  await settleMenuRoute(tester);
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));

void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadIconFont);

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('diagnostics_3d_');
    dir = Directory('${tmp.path}/godot');
  });

  tearDown(() {
    tmp.deleteSync(recursive: true);
  });

  group('when the section shows', () {
    testWidgets('keep-running off adds nothing, even with a store that holds a problem', (tester) async {
      final store = _afterBadRun(blocked: true);
      await _open(tester, [
        godotKeepsRunningProvider.overrideWithValue(false),
        godotRunStoreProvider.overrideWithValue(store),
      ]);
      expect(find.text('3D map'), findsNothing);
      expect(find.text('Last 3D map problem'), findsNothing);
      expect(find.text('Test a 3D crash'), findsNothing);
    });

    testWidgets('keep-running on with no store adds nothing', (tester) async {
      await _open(tester, _on(null));
      expect(find.text('3D map'), findsNothing);
      expect(find.text('Last 3D map problem'), findsNothing);
      expect(find.text('Test a 3D crash'), findsNothing);
    });

    testWidgets('keep-running on with a store shows the heading, both rows and the test button', (tester) async {
      await _open(tester, _on(_cleanStore()));
      expect(find.text('3D map'), findsNWidgets(2), reason: 'the heading and the row');
      expect(find.text('Last 3D map problem'), findsOneWidget);
      expect(find.text('Test a 3D crash'), findsOneWidget);
    });
  });

  group('the last problem row', () {
    testWidgets('says None when no problem is kept', (tester) async {
      await _open(tester, _on(_cleanStore()));
      expect(find.text('None'), findsOneWidget);
    });

    testWidgets('shows the time and the step of the kept problem', (tester) async {
      await _open(tester, _on(_afterBadRun(blocked: false)));
      expect(find.text('None'), findsNothing);
      expect(find.text('2026-12-19 10:00:00 UTC, shown'), findsOneWidget);
    });
  });

  group('the on and off row', () {
    testWidgets('on says On and has no Turn 3D map on button', (tester) async {
      await _open(tester, _on(_afterBadRun(blocked: false)));
      expect(find.text('On'), findsOneWidget);
      expect(find.text('Off after a problem'), findsNothing);
      expect(find.text('Turn 3D map on'), findsNothing);
    });

    testWidgets('off says Off after a problem, and the button clears the block', (tester) async {
      final store = _afterBadRun(blocked: true);
      expect(store.allowed, isFalse);
      await _open(tester, _on(store));
      expect(find.text('Off after a problem'), findsOneWidget);
      expect(find.text('On'), findsNothing);

      await tester.tap(find.text('Turn 3D map on'));
      await settle(tester);

      expect(store.allowed, isTrue, reason: 'the block is gone');
      expect(find.text('On'), findsOneWidget);
      expect(find.text('Off after a problem'), findsNothing);
      expect(find.text('Turn 3D map on'), findsNothing);
    });
  });

  group('the test list', () {
    const choices = {
      'Crash': GodotTestProblem.crash,
      'App closes': GodotTestProblem.exit,
      'Freeze': GodotTestProblem.hang,
      'Never starts': GodotTestProblem.noready,
      'No test': GodotTestProblem.none,
    };

    for (final entry in choices.entries) {
      testWidgets('${entry.key} arms ${entry.value.name}', (tester) async {
        await _open(tester, _on(_cleanStore()));
        // A value that differs from every choice but the one under test, so a no-op cannot pass.
        final container = _container(tester);
        container
            .read(godotTestProblemProvider.notifier)
            .arm(entry.value == GodotTestProblem.crash ? GodotTestProblem.hang : GodotTestProblem.crash);

        await tester.tap(find.text('Test a 3D crash'));
        await settle(tester);
        for (final label in choices.keys) {
          expect(find.text(label), findsOneWidget, reason: 'the list offers "$label"');
        }
        await tester.tap(find.text(entry.key));
        await settle(tester);

        expect(container.read(godotTestProblemProvider), entry.value);
        expect(find.text('Never starts'), findsNothing, reason: 'the list closes after a choice');
      });
    }
  });

  group('readable on a phone', () {
    for (final phone in _phones) {
      testWidgets('floors, lines, clipping and 48 dp targets at ${phone.label}, off state', (tester) async {
        await _open(tester, _on(_afterBadRun(blocked: true)), screen: phone.device);
        // The section is taller than the smallest phone's screen: read its top, then its buttons.
        await scrollTo(tester, find.text('Last 3D map problem'));
        // Each group is centered on the screen, so no text sits under the bar or at the screen's edge; only the texts
        // that group is about are judged (the others are partly scrolled away).
        final seen = <ReadabilityRow>[];
        Future<void> read(String anchor, Set<String> wanted) async {
          await Scrollable.ensureVisible(tester.element(find.text(anchor)), alignment: 0.5);
          await settle(tester);
          seen.addAll(
            probeReadability(
              tester,
              screen: 'diagnostics-3d',
              size: phone.label,
            ).where((r) => wanted.contains(r.text.toLowerCase())),
          );
        }

        await read('Last 3D map problem', {'3d map', 'last 3d map problem'});
        await read('Turn 3D map on', {'turn 3d map on'});
        await read('Test a 3D crash', {'test a 3d crash'});
        expect(tester.takeException(), isNull, reason: 'no overflow at ${phone.label}');

        const mine = {'3d map', 'last 3d map problem', 'turn 3d map on', 'test a 3d crash'};
        expect(seen.map((r) => r.text.toLowerCase()).toSet(), mine, reason: 'the probe saw every text of the section');
        final failing = [
          for (final r in seen)
            if (!r.passes) '${r.key} (${r.failure}, ${r.px} px, ${r.lines} lines, ${r.clipped} ${r.overlaps})',
        ];
        expect(failing, isEmpty);

        // The two values are selectable text, which the probe does not walk: measure them here, at the size they draw at
        // (font size x the text scaler), at most 2 lines high, inside the screen.
        for (final value in ['Off after a problem', '2026-12-19 10:00:00 UTC, shown']) {
          await tester.ensureVisible(find.text(value));
          await tester.pump();
          final text = tester.widget<EditableText>(find.text(value));
          final px = (text.textScaler ?? TextScaler.noScaling).scale(text.style.fontSize ?? 0);
          debugPrint('MEASURE ${phone.label} "$value" $px px');
          expect(px, greaterThanOrEqualTo(14), reason: '"$value" is drawn at $px px, floor 14');
          final box = tester.getRect(find.text(value));
          expect(box.height, lessThanOrEqualTo(px * 1.6 * 2), reason: '"$value" takes more than 2 lines ($box)');
          final screen = Offset.zero & phone.device;
          expect(
            screen.contains(box.topLeft) && screen.contains(box.bottomRight - const Offset(0.5, 0.5)),
            isTrue,
            reason: '"$value" $box lies outside the screen $screen',
          );
        }

        for (final label in ['Turn 3D map on', 'Test a 3D crash']) {
          final button = find.ancestor(of: find.text(label), matching: find.byType(ToyButton));
          expect(button, findsOneWidget);
          final size = tester.getSize(button);
          expect(size.height, greaterThanOrEqualTo(minTargetDp), reason: '$label is ${size.height} dp tall');
          expect(size.width, greaterThanOrEqualTo(minTargetDp), reason: '$label is ${size.width} dp wide');
        }
      });

      testWidgets('the list opened at ${phone.label} reads and its buttons are 48 dp', (tester) async {
        await _open(tester, _on(_cleanStore()), screen: phone.device);
        await scrollTo(tester, find.text('Test a 3D crash'));
        await tester.tap(find.text('Test a 3D crash'));
        await settle(tester);
        expect(tester.takeException(), isNull);

        const labels = ['Crash', 'App closes', 'Freeze', 'Never starts', 'No test'];
        for (final label in labels) {
          await tester.ensureVisible(find.text(label));
          await tester.pump();
          final button = find.ancestor(of: find.text(label), matching: find.byType(ToyButton));
          expect(button, findsOneWidget, reason: label);
          expect(tester.getSize(button).height, greaterThanOrEqualTo(minTargetDp), reason: label);
        }
        final rows = probeReadability(tester, screen: 'diagnostics-3d-list', size: phone.label);
        final seen = rows.where((r) => labels.contains(r.text)).toList();
        final failing = [
          for (final r in seen)
            if (r.px < 14 || r.lines > 2 || r.clipped.isNotEmpty) '${r.key} (${r.failure}, ${r.px} px)',
        ];
        expect(failing, isEmpty);
      });
    }
  });
}
