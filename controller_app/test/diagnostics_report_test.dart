import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:godot_host/godot_host.dart';
import 'package:party_host/party_host.dart' as party;

import 'support/pump_app.dart';
import 'support/test_font.dart';

const _app = '2026-12-19T10:00:00.000Z app v=1.0.17 build=42 os=iOS 26 model=iPad';
const _app18 = '2026-12-19T10:00:00.000Z app v=1.0.18 build=43 os=iOS 26 model=iPad';

/// The steps of a run that reached the screen and then ended with no exit line: the verdict calls it bad.
const _onScreen = [
  party.GodotStep.launch,
  party.GodotStep.view,
  party.GodotStep.firstFrame,
  party.GodotStep.connected,
  party.GodotStep.ready,
  party.GodotStep.shown,
];

/// The most the 3D map may add to the report, the problem and the last runs together.
const _cap = 60000;

/// The report without the screen's own parts (about 2 KB): a loose bound, far below an uncut engine log.
const _plainReportBound = 5000;

late Directory tmp;
late Directory dir;

party.GodotRunStore _store(String version) =>
    party.GodotRunStore(dir: dir, version: version, now: () => DateTime.utc(2026, 12, 19, 10));

/// Leaves the folder holding one bad run as the previous run, with the live run started after it. The engine log is
/// written only when given.
void _badPreviousRun({String? engineLog}) {
  dir.createSync(recursive: true);
  final first = _store('1.0.17')..begin(_app);
  for (final step in _onScreen) {
    first.step(step);
  }
  if (engineLog != null) File('${dir.path}/godot.log').writeAsStringSync(engineLog);
  _store('1.0.18')
    ..begin(_app18)
    ..step(party.GodotStep.launch);
}

/// Opens Diagnostics and copies its report, with the clipboard mocked, under the given overrides.
Future<String> _report(WidgetTester tester, List<Override> extra) async {
  // An empty frame first: a fresh app then gets a fresh ProviderScope, which may take other overrides than the last one.
  await tester.pumpWidget(const SizedBox());
  await pumpApp(tester, extra: extra);
  String? copied;
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'Clipboard.setData') {
      final args = call.arguments as Map<Object?, Object?>;
      copied = args['text']?.toString();
    }
    return null;
  });
  addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
  // An unpaired launch has no floating dots: its Connect screen has the Diagnostics button.
  if (find.byKey(const Key('floatingDots')).evaluate().isEmpty) {
    await tester.tap(find.byTooltip('Diagnostics'));
    await settleMenuRoute(tester);
  } else {
    await openDiagnostics(tester);
  }
  await tester.tap(find.byTooltip('Copy report'));
  await settle(tester);
  return copied ?? fail('Nothing was copied');
}

void main() {
  setUpAll(loadHostFonts);

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('diagnostics_report_');
    dir = Directory('${tmp.path}/godot');
  });

  tearDown(() {
    tmp.deleteSync(recursive: true);
  });

  testWidgets('keep-running on with no run store adds no 3D map text', (tester) async {
    final report = await _report(tester, [
      godotKeepsRunningProvider.overrideWithValue(true),
      godotRunStoreProvider.overrideWithValue(null),
    ]);
    expect(report, isNot(contains('Last 3D map problem')));
    expect(report.length, lessThan(_plainReportBound));
  });

  testWidgets('keep-running off ignores a run store that holds a bad run', (tester) async {
    _badPreviousRun();
    final store = _store('1.0.18');
    final problem = store.problemReport(maxChars: _cap);
    expect(problem, isNotNull);
    final report = await _report(tester, [
      godotKeepsRunningProvider.overrideWithValue(false),
      godotRunStoreProvider.overrideWithValue(store),
    ]);
    expect(report, isNot(contains(problem!)));
  });

  testWidgets('a bad last run adds the 3D map problem and the last runs', (tester) async {
    _badPreviousRun();
    final store = _store('1.0.18');
    final problem = store.problemReport(maxChars: _cap);
    final lastRuns = store.lastRunsReport(maxChars: _cap);
    expect(problem, isNotNull);
    expect(lastRuns, isNotNull);
    final report = await _report(tester, [
      godotKeepsRunningProvider.overrideWithValue(true),
      godotRunStoreProvider.overrideWithValue(store),
    ]);
    expect(report, contains(problem!));
    expect(report, contains(lastRuns!));
  });

  testWidgets('with no problem and no runs the store adds nothing to the report', (tester) async {
    dir.createSync(recursive: true);
    final store = _store('1.0.18');
    expect(store.problemReport(maxChars: _cap), isNull);
    expect(store.lastRunsReport(maxChars: _cap), isNull);
    final report = await _report(tester, [
      godotKeepsRunningProvider.overrideWithValue(true),
      godotRunStoreProvider.overrideWithValue(store),
    ]);
    expect(report, isNot(contains('Last 3D map problem')));
    expect(report.length, lessThan(_plainReportBound));
  });

  testWidgets('the problem and the last runs together add at most 60,000 characters', (tester) async {
    // About 400 KB of engine log: the store reads only its last 256 KB, and the report must cut it to the cap.
    final line = '2026-12-19T10:00:00.000Z shown mem=900 free=100 heat=0 ${'x' * 200}\n';
    _badPreviousRun(engineLog: line * 2000);
    final store = _store('1.0.18');
    final problem = store.problemReport(maxChars: _cap);
    expect(problem, isNotNull);
    final report = await _report(tester, [
      godotKeepsRunningProvider.overrideWithValue(true),
      godotRunStoreProvider.overrideWithValue(store),
    ]);
    expect(report, contains(problem!));
    expect(report.length, lessThan(_cap + _plainReportBound));
  });
}
