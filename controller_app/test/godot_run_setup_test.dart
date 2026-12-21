import 'dart:async';
import 'dart:io';

import 'package:controller/src/app_info.dart';
import 'package:controller/src/host/godot_run_setup.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:godot_host/godot_host.dart';
import 'package:party_host/party_host.dart' as party;

DateTime fixedNow() => DateTime.utc(2026, 12, 18, 10);

/// A run that ended on screen (`shown`) after its launch, with the app line of this version.
void writeEndedOnShown(Directory base) {
  final dir = Directory('${base.path}/godot-run')..createSync(recursive: true);
  File('${dir.path}/current.log').writeAsStringSync(
    '2026-12-18T10:00:00Z app v=$appVersion build=0 os=test model=unknown\n'
    '2026-12-18T10:00:01Z launch\n'
    '2026-12-18T10:00:05Z shown\n',
  );
}

final class _CountingSurface implements party.GodotSurface {
  int launches = 0;

  @override
  Future<void> launch(int port, String token) async => launches++;

  @override
  Future<void> front() async {}

  @override
  Future<void> back() async {}

  @override
  Future<void> park() async {}

  @override
  Future<void> finish() async {}
}

void main() {
  late Directory base;

  setUp(() {
    base = Directory.systemTemp.createTempSync('godot-run-setup-');
  });

  tearDown(() {
    base.deleteSync(recursive: true);
  });

  test('the maker begins a run record with the app line, the version and a sanitised os', () {
    final maker = godotRunStoreMaker(base: base, os: 'Test OS 1', now: fixedNow);
    maker();

    final lines = File('${base.path}/godot-run/current.log').readAsLinesSync();
    final first = party.GodotRecordLine.parse(lines.first);
    expect(first?.step, party.GodotStep.app);
    expect(first?.time, '2026-12-18T10:00:00.000Z');
    expect(first?.note, 'v=$appVersion build=0 os=Test_OS_1 model=unknown');
  });

  test('a second maker call returns the same store and begins no second run', () {
    final maker = godotRunStoreMaker(base: base, os: 'test-os', now: fixedNow);
    final first = maker();
    first.step(party.GodotStep.launch);
    first.step(party.GodotStep.shown);

    final second = maker();
    expect(identical(second, first), isTrue);
    expect(second.allowed, isTrue);
    final lines = File('${base.path}/godot-run/current.log').readAsLinesSync();
    expect(lines.where((line) => party.GodotRecordLine.parse(line)?.step == party.GodotStep.app), hasLength(1));
    expect(File('${base.path}/godot-run/prev-1.log').existsSync(), isFalse);
  });

  test('a previous run that ended on shown blocks this version and keeps its problem record', () {
    writeEndedOnShown(base);
    final store = godotRunStoreMaker(base: base, os: 'test-os', now: fixedNow)();

    expect(store.allowed, isFalse);
    expect(store.lastProblem, isNotNull);
  });

  test('on the test host there are no run overrides', () async {
    expect(await godotRunOverrides(), isEmpty);
  });

  test('on iOS a support folder that throws gives no overrides, so the app still opens', () async {
    final overrides = await godotRunOverrides(ios: true, supportDir: () async => throw StateError('no folder'));
    expect(overrides, isEmpty);
  });

  test('on iOS a support folder that never answers gives no overrides after the timeout', () async {
    final never = Completer<Directory>();
    final overrides = await godotRunOverrides(
      ios: true,
      supportDir: () => never.future,
      timeout: const Duration(milliseconds: 20),
    );
    expect(overrides, isEmpty);
  });

  test('on iOS the support folder gives one override: the run store', () async {
    final overrides = await godotRunOverrides(ios: true, supportDir: () async => base);
    expect(overrides, hasLength(1));
  });

  test('not on iOS: no overrides, and the support folder is never asked for', () async {
    var asked = 0;
    final overrides = await godotRunOverrides(
      ios: false,
      supportDir: () async {
        asked++;
        return base;
      },
    );
    expect(overrides, isEmpty);
    expect(asked, 0);
  });

  test('a blocked run shows no map home and launches no surface', () {
    writeEndedOnShown(base);
    final surface = _CountingSurface();
    final container = ProviderContainer(
      overrides: [
        godotHostEnabledProvider.overrideWithValue(true),
        godotKeepsRunningProvider.overrideWithValue(true),
        godotRunStoreMakerProvider.overrideWithValue(godotRunStoreMaker(base: base, os: 'test-os', now: fixedNow)),
        godotSurfaceProvider.overrideWithValue(surface),
      ],
    );
    addTearDown(container.dispose);

    expect(container.read(godotMapHomeProvider), isNull);
    expect(surface.launches, 0);
  });
}
