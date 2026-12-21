import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:godot_host/godot_host.dart';
import 'package:party_host/party_host.dart';

/// What the guard tests count: surfaces made and launches asked of them.
class _Counts {
  int surfaces = 0;
  int launches = 0;
}

class _GuardSurface implements GodotSurface {
  _GuardSurface(this.counts);

  final _Counts counts;

  @override
  Future<void> launch(int port, String token) async {
    counts.launches++;
  }

  @override
  Future<void> front() async {}

  @override
  Future<void> park() async {}
  @override
  Future<void> back() async {}

  @override
  Future<void> finish() async {}
}

/// A temp folder for one test, removed when the test ends.
Directory _tempDir() {
  final dir = Directory.systemTemp.createTempSync('godot-run-guard-');
  addTearDown(() => dir.deleteSync(recursive: true));
  return dir;
}

String _appLine(String time) =>
    GodotRecordLine.appLine(time: time, version: '1.0.0', build: 1, os: 'test', model: 'test').toLine();

/// A container with the Godot gate on. With [dir], the run store is made for that folder and version 1.0.0 (and begins).
ProviderContainer _container({required _Counts counts, required bool keepsRunning, Directory? dir}) {
  final container = ProviderContainer(
    overrides: [
      godotHostEnabledProvider.overrideWithValue(true),
      godotKeepsRunningProvider.overrideWithValue(keepsRunning),
      godotSurfaceProvider.overrideWith((ref) {
        counts.surfaces++;
        return _GuardSurface(counts);
      }),
      if (dir != null)
        godotRunStoreMakerProvider.overrideWithValue(() {
          final store = GodotRunStore(dir: dir, version: '1.0.0');
          store.begin(_appLine('2026-12-19T10:00:00Z'));
          return store;
        }),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

List<GodotStep> _steps(Directory dir) => [
  for (final line in File('${dir.path}/current.log').readAsLinesSync()) GodotRecordLine.parse(line)!.step,
];

void _lifecycle(AppLifecycleState state) => WidgetsBinding.instance.handleAppLifecycleStateChanged(state);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the run guard', () {
    test('a block on the version: no map home, no surface, no launch', () {
      final dir = _tempDir();
      File('${dir.path}/current.log')
          .writeAsStringSync('${_appLine('2026-12-18T09:00:00Z')}\n2026-12-18T09:05:00Z shown\n');
      final counts = _Counts();
      final container = _container(counts: counts, keepsRunning: true, dir: dir);
      expect(container.read(godotMapHomeProvider), isNull);
      expect(counts.surfaces, 0);
      expect(counts.launches, 0);
      expect(container.read(godotRunStoreProvider)!.allowed, isFalse);
    });

    test('keeps running with no maker: no map home (the 2D home), and the surface is never made', () {
      final counts = _Counts();
      final container = _container(counts: counts, keepsRunning: true);
      expect(container.read(godotRunStoreProvider), isNull);
      expect(container.read(godotMapHomeProvider), isNull);
      expect(counts.surfaces, 0);
      expect(counts.launches, 0);
    });

    test('a maker that throws: no run store and no map home (the 2D home), and nothing throws', () {
      final container = ProviderContainer(
        overrides: [
          godotHostEnabledProvider.overrideWithValue(true),
          godotKeepsRunningProvider.overrideWithValue(true),
          godotRunStoreMakerProvider.overrideWithValue(() => throw const FileSystemException('no folder')),
        ],
      );
      addTearDown(container.dispose);
      expect(container.read(godotRunStoreProvider), isNull);
      expect(container.read(godotMapHomeProvider), isNull);
    });

    test('keeps running off with no maker, or with a maker: the 3D home exists and onStep is null, as today', () {
      final cases = [(keepsRunning: false, dir: false), (keepsRunning: false, dir: true)];
      for (final c in cases) {
        final dir = c.dir ? _tempDir() : null;
        final counts = _Counts();
        final container = _container(counts: counts, keepsRunning: c.keepsRunning, dir: dir);
        expect(container.read(godotRunStoreProvider), isNull, reason: '$c');
        final home = container.read(godotMapHomeProvider);
        expect(home, isNotNull, reason: '$c');
        expect(home!.onStep, isNull, reason: '$c');
        expect(counts.surfaces, 1, reason: '$c');
      }
    });

    test('an allowed store records launch, background, foreground and finish, and nothing after finish', () {
      final dir = _tempDir();
      final counts = _Counts();
      final container = _container(counts: counts, keepsRunning: true, dir: dir);
      final home = container.read(godotMapHomeProvider)!;
      expect(home.onStep, isNotNull);
      home.onStep!(GodotStep.launch, '');
      _lifecycle(AppLifecycleState.hidden);
      _lifecycle(AppLifecycleState.resumed);
      home.onStep!(GodotStep.finish, '');
      _lifecycle(AppLifecycleState.hidden);
      _lifecycle(AppLifecycleState.resumed);
      expect(_steps(dir), [
        GodotStep.app,
        GodotStep.launch,
        GodotStep.background,
        GodotStep.foreground,
        GodotStep.finish,
      ]);
    });

    test('inactive, hidden, paused, then resumed: exactly one background and one foreground', () {
      final dir = _tempDir();
      final container = _container(counts: _Counts(), keepsRunning: true, dir: dir);
      final home = container.read(godotMapHomeProvider)!;
      home.onStep!(GodotStep.launch, '');
      _lifecycle(AppLifecycleState.inactive);
      _lifecycle(AppLifecycleState.hidden);
      _lifecycle(AppLifecycleState.paused);
      _lifecycle(AppLifecycleState.resumed);
      home.onStep!(GodotStep.finish, '');
      expect(_steps(dir), [
        GodotStep.app,
        GodotStep.launch,
        GodotStep.background,
        GodotStep.foreground,
        GodotStep.finish,
      ]);
    });

    test('detached between launch and finish records one background', () {
      final dir = _tempDir();
      final container = _container(counts: _Counts(), keepsRunning: true, dir: dir);
      final home = container.read(godotMapHomeProvider)!;
      home.onStep!(GodotStep.launch, '');
      _lifecycle(AppLifecycleState.detached);
      expect(_steps(dir), [GodotStep.app, GodotStep.launch, GodotStep.background]);
    });

    test('an inactive app as the last thing is not a bad verdict', () {
      final dir = _tempDir();
      final container = _container(counts: _Counts(), keepsRunning: true, dir: dir);
      final home = container.read(godotMapHomeProvider)!;
      home.onStep!(GodotStep.launch, '');
      home.onStep!(GodotStep.ready, '');
      home.onStep!(GodotStep.shown, '');
      _lifecycle(AppLifecycleState.inactive);
      final lines = File('${dir.path}/current.log').readAsLinesSync();
      final verdict = verdictOf(lines);
      expect(verdict.bad, isFalse);
      expect(verdict.lastStep, GodotStep.background);
    });

    test('hidden before any launch records nothing', () {
      final dir = _tempDir();
      final container = _container(counts: _Counts(), keepsRunning: true, dir: dir);
      container.read(godotMapHomeProvider);
      _lifecycle(AppLifecycleState.hidden);
      _lifecycle(AppLifecycleState.resumed);
      expect(_steps(dir), [GodotStep.app]);
    });

    test('a non-empty note reaches the file as the note of a problem line', () {
      final dir = _tempDir();
      final container = _container(counts: _Counts(), keepsRunning: true, dir: dir);
      final home = container.read(godotMapHomeProvider)!;
      home.onStep!(GodotStep.problem, 'port taken');
      final last = GodotRecordLine.parse(File('${dir.path}/current.log').readAsLinesSync().last)!;
      expect(last.step, GodotStep.problem);
      expect(last.note, 'port taken');
    });

    test('an empty note writes a problem line with no note', () {
      final dir = _tempDir();
      final container = _container(counts: _Counts(), keepsRunning: true, dir: dir);
      final home = container.read(godotMapHomeProvider)!;
      home.onStep!(GodotStep.problem, '');
      final last = GodotRecordLine.parse(File('${dir.path}/current.log').readAsLinesSync().last)!;
      expect(last.step, GodotStep.problem);
      expect(last.note, isNull);
    });
  });
}
