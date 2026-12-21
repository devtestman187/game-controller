import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:godot_host/godot_host.dart';
import 'package:party_host/party_host.dart';

class _CountingSurface implements GodotSurface {
  @override
  Future<void> launch(int port, String token) async {}
  @override
  Future<void> front() async {}
  @override
  Future<void> park() async {}
  @override
  Future<void> back() async {}
  @override
  Future<void> finish() async {}
}

/// Hands a test the godotAllowAgain call, with a Ref from a provider (the call takes a ref, not a container).
final allowAgainProbe = Provider<void Function()>(
  (ref) =>
      () => godotAllowAgain(ref),
);

/// No night on this host: the night's state is null.
class _NoNight extends PartyNight {
  @override
  NightState? build() => null;
}

/// A night running on this host: the night's state is not null.
class _HostedNight extends PartyNight {
  @override
  NightState? build() => NightState.start(length: NightLength.three, awards: NightAward.values.take(3).toList());

  void over() => state = null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ChannelGodotSurface', () {
    late List<MethodCall> calls;
    late MethodChannel channel;

    setUp(() {
      calls = [];
      channel = const MethodChannel('thumbparty/godot_host');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return 'ok';
      });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
    });

    test('launch carries the port and the token', () async {
      await ChannelGodotSurface().launch(40123, 'abcdef0123456789abcdef0123456789');
      expect(calls, hasLength(1));
      expect(calls.single.method, 'launch');
      expect(calls.single.arguments, {'port': 40123, 'token': 'abcdef0123456789abcdef0123456789'});
    });

    test('launch with a look adds the look arguments next to the port and token', () async {
      await ChannelGodotSurface(lookArgs: godotLookArgs('night')).launch(40123, 'abcdef0123456789abcdef0123456789');
      expect(calls.single.arguments, {
        'port': 40123,
        'token': 'abcdef0123456789abcdef0123456789',
        'look': ['--lightsper=2', '--headlights=0'],
      });
    });

    test('front, back and finish are plain calls with those names', () async {
      final surface = ChannelGodotSurface();
      await surface.front();
      await surface.back();
      await surface.finish();
      expect(calls.map((c) => c.method), ['front', 'back', 'finish']);
    });

    test('park is a plain call named park', () async {
      await ChannelGodotSurface().park();
      expect(calls.map((c) => c.method), ['park']);
    });

    test('a missing native side is not an error', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
      await ChannelGodotSurface().front();
      await ChannelGodotSurface().launch(1, 'x');
    });

    test('with no handler registered every call is a quiet "not available"', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
      final surface = ChannelGodotSurface(lookArgs: godotLookArgs('night'));
      await expectLater(surface.launch(40123, 'abcdef0123456789abcdef0123456789'), completes);
      await expectLater(surface.front(), completes);
      await expectLater(surface.back(), completes);
      await expectLater(surface.finish(), completes);
      expect(calls, isEmpty, reason: 'nothing reached a handler');
    });

    test('a native "not available" answer is not an error either', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return 'not available';
      });
      final surface = ChannelGodotSurface();
      await expectLater(surface.launch(1, 'x'), completes);
      await expectLater(surface.finish(), completes);
      expect(calls.map((c) => c.method), ['launch', 'finish']);
    });

    test('a failing native call is swallowed too', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(code: 'bad_args');
      });
      await expectLater(ChannelGodotSurface().launch(1, 'x'), completes);
    });
  });

  group('the iOS prepare calls: cover, start and uncover', () {
    late List<MethodCall> calls;
    const channel = MethodChannel('thumbparty/godot_host');
    const token = 'abcdef0123456789abcdef0123456789';

    setUp(() {
      calls = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return 'ok';
      });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
    });

    test('cover sends the words, and the record folder when there is one', () async {
      final dir = Directory.systemTemp.createTempSync('godot-host-cover-');
      addTearDown(() => dir.deleteSync(recursive: true));
      await ChannelGodotSurface().cover('Getting the map ready');
      await ChannelGodotSurface(record: dir.path).cover('Getting the map ready');
      expect(calls.map((c) => c.method), ['cover', 'cover']);
      expect(calls[0].arguments, {'words': 'Getting the map ready'});
      expect(calls[1].arguments, {'words': 'Getting the map ready', 'record': dir.path});
    });

    test('uncover is a plain call with no arguments', () async {
      await ChannelGodotSurface().uncover();
      expect(calls.single.method, 'uncover');
      expect(calls.single.arguments, isNull);
    });

    test('uncover with no native side or a failing native call is swallowed', () async {
      await expectLater(ChannelGodotSurface().uncover(), completes);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(code: 'bad_args');
      });
      await expectLater(ChannelGodotSurface().uncover(), completes);
    });

    test('start sends the same launch keys as a normal launch, and returns true on success', () async {
      final ok = await ChannelGodotSurface(lookArgs: godotLookArgs('night')).start(40123, token);
      expect(ok, isTrue);
      expect(calls.single.method, 'launch');
      expect(calls.single.arguments, {
        'port': 40123,
        'token': token,
        'look': ['--lightsper=2', '--headlights=0'],
      });
    });

    test('start with a record folder sends it, and never sends a test key or takes the armed kind', () async {
      final dir = Directory.systemTemp.createTempSync('godot-host-start-');
      addTearDown(() => dir.deleteSync(recursive: true));
      var taken = 0;
      final ok = await ChannelGodotSurface(
        record: dir.path,
        takeTest: () {
          taken++;
          return 'crash';
        },
      ).start(40123, token);
      expect(ok, isTrue);
      expect(calls.single.arguments, {'port': 40123, 'token': token, 'record': dir.path});
      expect(taken, 0);
    });

    test('start is false on a platform exception, on a missing native side and on a native refusal', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        throw PlatformException(code: 'bad_args');
      });
      expect(await ChannelGodotSurface().start(1, 'x'), isFalse);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
      expect(await ChannelGodotSurface().start(1, 'x'), isFalse);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        return 'not available';
      });
      expect(await ChannelGodotSurface().start(1, 'x'), isFalse);
    });

    test('an armed test kind is still armed after start, through the real provider', () async {
      final dir = Directory.systemTemp.createTempSync('godot-host-start-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final container = ProviderContainer(
        overrides: [
          godotKeepsRunningProvider.overrideWithValue(true),
          godotRunStoreMakerProvider.overrideWithValue(() => GodotRunStore(dir: dir, version: '1.0.0')),
        ],
      );
      addTearDown(container.dispose);
      container.read(godotTestProblemProvider.notifier).arm(GodotTestProblem.crash);
      final surface = container.read(godotSurfaceProvider) as GodotPrepareSurface;
      expect(await surface.start(40123, token), isTrue);
      expect((calls.single.arguments as Map).containsKey('test'), isFalse);
      expect(container.read(godotTestProblemProvider), GodotTestProblem.crash);
    });

    test('a background during prepare is recorded, and not after prepared', () {
      final dir = Directory.systemTemp.createTempSync('godot-host-prepare-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final container = ProviderContainer(
        overrides: [
          godotHostEnabledProvider.overrideWithValue(true),
          godotKeepsRunningProvider.overrideWithValue(true),
          godotSurfaceProvider.overrideWithValue(_CountingSurface()),
          godotRunStoreMakerProvider.overrideWithValue(() {
            final store = GodotRunStore(dir: dir, version: '1.0.0');
            store.begin(
              GodotRecordLine.appLine(
                time: '2026-12-20T10:00:00Z',
                version: '1.0.0',
                build: 1,
                os: 'test',
                model: 'test',
              ).toLine(),
            );
            return store;
          }),
        ],
      );
      addTearDown(container.dispose);
      final home = container.read(godotMapHomeProvider)!;
      home.onStep!(GodotStep.prepare, '');
      WidgetsBinding.instance.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      WidgetsBinding.instance.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      home.onStep!(GodotStep.prepared, '');
      WidgetsBinding.instance.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      final steps = [
        for (final line in File('${dir.path}/current.log').readAsLinesSync()) GodotRecordLine.parse(line)!.step,
      ];
      expect(steps, [GodotStep.app, GodotStep.prepare, GodotStep.background, GodotStep.foreground, GodotStep.prepared]);
    });
  });

  group('the GODOT_LOOK choice', () {
    test('each look names the Godot project switches', () {
      expect(godotLookArgs('night'), ['--lightsper=2', '--headlights=0']);
      expect(godotLookArgs('pools'), ['--lamps=pools']);
      expect(godotLookArgs('off'), ['--lights=none']);
      expect(godotLookArgs('day'), isEmpty, reason: 'day is the feed init look, not a switch');
    });

    test('no look is today: no arguments and the night look in the feed', () {
      expect(godotLook, isEmpty);
      expect(godotLookArgs(''), isEmpty);
      expect(godotFeedLook(''), 'night');
      expect(godotFeedLook('night'), 'night');
      expect(godotFeedLook('pools'), 'night');
      expect(godotFeedLook('off'), 'night');
      expect(godotFeedLook('day'), 'day');
    });

    test('a look nobody knows is an error, not a silent default', () {
      expect(() => godotLookArgs('dusk'), throwsArgumentError);
    });
  });

  group('the touch UI switch on every launch', () {
    test('the TV says --touch-ui=0 and a phone says --touch-ui=1', () {
      expect(godotTouchArg(touch: false), '--touch-ui=0');
      expect(godotTouchArg(touch: true), '--touch-ui=1');
    });

    test('the look switches come first, then the touch switch', () {
      expect(godotLaunchArgs('night', touch: false), ['--lightsper=2', '--headlights=0', '--touch-ui=0']);
      expect(godotLaunchArgs('', touch: false), ['--touch-ui=0']);
      expect(godotLaunchArgs('night', touch: true), ['--lightsper=2', '--headlights=0', '--touch-ui=1']);
      expect(godotLaunchArgs('', touch: true), ['--touch-ui=1']);
    });

    test('keep-running is added last when asked for, and absent by default', () {
      expect(godotLaunchArgs('night', touch: false, keepRunning: true), [
        '--lightsper=2',
        '--headlights=0',
        '--touch-ui=0',
        '--keep-running=1',
      ]);
      expect(godotLaunchArgs('', touch: true, keepRunning: true), ['--touch-ui=1', '--keep-running=1']);
      expect(godotLaunchArgs('night', touch: true), ['--lightsper=2', '--headlights=0', '--touch-ui=1']);
      expect(godotLaunchArgs('', touch: true), ['--touch-ui=1']);
    });

    test('an iOS surface launches with --keep-running=1 last', () async {
      final calls = <MethodCall>[];
      const channel = MethodChannel('thumbparty/godot_host');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return 'ok';
      });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null),
      );
      final container = ProviderContainer(overrides: [godotKeepsRunningProvider.overrideWithValue(true)]);
      addTearDown(container.dispose);
      await container.read(godotSurfaceProvider).launch(40123, 'abcdef0123456789abcdef0123456789');
      expect(calls.single.arguments, {
        'port': 40123,
        'token': 'abcdef0123456789abcdef0123456789',
        'look': ['--touch-ui=0', '--keep-running=1'],
      });
    });

    test('the TV default surface launches with --touch-ui=0, with no look set', () async {
      final calls = <MethodCall>[];
      const channel = MethodChannel('thumbparty/godot_host');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return 'ok';
      });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null),
      );
      expect(godotLook, isEmpty);
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await container.read(godotSurfaceProvider).launch(40123, 'abcdef0123456789abcdef0123456789');
      expect(calls.single.arguments, {
        'port': 40123,
        'token': 'abcdef0123456789abcdef0123456789',
        'look': ['--touch-ui=0'],
      });
    });
  });

  group('the keep-running switch (iOS only)', () {
    // A test run is never a release iOS build (kIsWeb is false here too), so the platform is set by hand.
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    test('on for iOS, off for every other platform', () {
      const expected = {
        TargetPlatform.iOS: true,
        TargetPlatform.android: false,
        TargetPlatform.macOS: false,
        TargetPlatform.windows: false,
        TargetPlatform.linux: false,
        TargetPlatform.fuchsia: false,
      };
      for (final entry in expected.entries) {
        debugDefaultTargetPlatformOverride = entry.key;
        final container = ProviderContainer();
        final value = container.read(godotKeepsRunningProvider);
        container.dispose();
        expect(value, entry.value, reason: '${entry.key}');
      }
    });

    test('the map home keeps its feed for the app run only when the switch is on', () {
      for (final keep in [true, false]) {
        final dir = Directory.systemTemp.createTempSync('godot-host-keep-');
        addTearDown(() => dir.deleteSync(recursive: true));
        final container = ProviderContainer(
          overrides: [
            godotHostEnabledProvider.overrideWithValue(true),
            godotSurfaceProvider.overrideWith((ref) => _CountingSurface()),
            godotKeepsRunningProvider.overrideWithValue(keep),
            godotRunStoreMakerProvider.overrideWithValue(() => GodotRunStore(dir: dir, version: '1.0.0')),
          ],
        );
        addTearDown(container.dispose);
        expect(container.read(godotMapHomeProvider)!.keepsRunning, keep);
      }
    });
  });

  group('the record folder and the test kind on a launch (batch A3, slice 3a)', () {
    late List<MethodCall> calls;
    const channel = MethodChannel('thumbparty/godot_host');
    const token = 'abcdef0123456789abcdef0123456789';

    setUp(() {
      calls = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return 'ok';
      });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
    });

    test('a record folder goes with the launch, next to the port and token', () async {
      final dir = Directory.systemTemp.createTempSync('godot-host-record-');
      addTearDown(() => dir.deleteSync(recursive: true));
      await ChannelGodotSurface(record: dir.path).launch(40123, token);
      expect(calls.single.arguments, {'port': 40123, 'token': token, 'record': dir.path});
    });

    test('a test kind goes with the record folder as test', () async {
      final dir = Directory.systemTemp.createTempSync('godot-host-record-');
      addTearDown(() => dir.deleteSync(recursive: true));
      await ChannelGodotSurface(record: dir.path, takeTest: () => 'crash').launch(40123, token);
      expect(calls.single.arguments, {'port': 40123, 'token': token, 'record': dir.path, 'test': 'crash'});
    });

    test('a test kind without a record folder sends neither key, and is not taken', () async {
      var taken = 0;
      await ChannelGodotSurface(
        takeTest: () {
          taken++;
          return 'hang';
        },
      ).launch(40123, token);
      expect(calls.single.arguments, {'port': 40123, 'token': token});
      expect(taken, 0, reason: 'with no record folder the armed test stays armed for a launch that has one');
    });

    test('keep-running on with a store: the surface launch names the store folder', () async {
      final dir = Directory.systemTemp.createTempSync('godot-host-record-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final container = ProviderContainer(
        overrides: [
          godotKeepsRunningProvider.overrideWithValue(true),
          godotRunStoreMakerProvider.overrideWithValue(() => GodotRunStore(dir: dir, version: '1.0.0')),
        ],
      );
      addTearDown(container.dispose);
      await container.read(godotSurfaceProvider).launch(40123, token);
      expect(calls.single.arguments, {
        'port': 40123,
        'token': token,
        'look': ['--touch-ui=0', '--keep-running=1'],
        'record': dir.path,
      });
    });

    test('keep-running off with a store: the launch map is today\'s map, with no record', () async {
      final dir = Directory.systemTemp.createTempSync('godot-host-record-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final container = ProviderContainer(
        overrides: [
          godotKeepsRunningProvider.overrideWithValue(false),
          godotRunStoreMakerProvider.overrideWithValue(() => GodotRunStore(dir: dir, version: '1.0.0')),
        ],
      );
      addTearDown(container.dispose);
      await container.read(godotSurfaceProvider).launch(40123, token);
      expect(calls.single.arguments, {
        'port': 40123,
        'token': token,
        'look': ['--touch-ui=0'],
      });
    });

    test('keep-running on with no store: the launch map has no record and no test', () async {
      final container = ProviderContainer(overrides: [godotKeepsRunningProvider.overrideWithValue(true)]);
      addTearDown(container.dispose);
      await container.read(godotSurfaceProvider).launch(40123, token);
      expect(calls.single.arguments, {
        'port': 40123,
        'token': token,
        'look': ['--touch-ui=0', '--keep-running=1'],
      });
    });
  });

  group('the armed test problem and allowing the 3D map again (batch A3, slice 3b)', () {
    late List<MethodCall> calls;
    const channel = MethodChannel('thumbparty/godot_host');
    const token = 'abcdef0123456789abcdef0123456789';

    setUp(() {
      calls = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return 'ok';
      });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
    });

    ProviderContainer storeContainer(Directory dir) => ProviderContainer(
      overrides: [
        godotKeepsRunningProvider.overrideWithValue(true),
        godotRunStoreMakerProvider.overrideWithValue(() => GodotRunStore(dir: dir, version: '1.0.0')),
      ],
    );

    test('the armed test problem is none by default', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(container.read(godotTestProblemProvider), GodotTestProblem.none);
    });

    test('a launch with a kind sends it once, and the next launch sends no test', () async {
      final dir = Directory.systemTemp.createTempSync('godot-host-armed-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final container = storeContainer(dir);
      addTearDown(container.dispose);
      container.read(godotTestProblemProvider.notifier).arm(GodotTestProblem.crash);
      final surface = container.read(godotSurfaceProvider);
      await surface.launch(40123, token);
      await surface.launch(40123, token);
      expect(calls.map((call) => call.arguments), [
        {
          'port': 40123,
          'token': token,
          'look': ['--touch-ui=0', '--keep-running=1'],
          'record': dir.path,
          'test': 'crash',
        },
        {
          'port': 40123,
          'token': token,
          'look': ['--touch-ui=0', '--keep-running=1'],
          'record': dir.path,
        },
      ]);
      expect(container.read(godotTestProblemProvider), GodotTestProblem.none);
    });

    test('each kind is sent under its own name', () async {
      final dir = Directory.systemTemp.createTempSync('godot-host-armed-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final container = storeContainer(dir);
      addTearDown(container.dispose);
      final surface = container.read(godotSurfaceProvider);
      for (final kind in [
        GodotTestProblem.crash,
        GodotTestProblem.exit,
        GodotTestProblem.hang,
        GodotTestProblem.noready,
      ]) {
        container.read(godotTestProblemProvider.notifier).arm(kind);
        await surface.launch(40123, token);
      }
      expect(calls.map((call) => (call.arguments as Map)['test']), ['crash', 'exit', 'hang', 'noready']);
    });

    test('none sends no test key', () async {
      final dir = Directory.systemTemp.createTempSync('godot-host-armed-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final container = storeContainer(dir);
      addTearDown(container.dispose);
      await container.read(godotSurfaceProvider).launch(40123, token);
      expect((calls.single.arguments as Map).containsKey('test'), isFalse);
    });

    test('with no store the armed kind is not taken: no test key, and it stays armed', () async {
      final container = ProviderContainer(overrides: [godotKeepsRunningProvider.overrideWithValue(true)]);
      addTearDown(container.dispose);
      container.read(godotTestProblemProvider.notifier).arm(GodotTestProblem.crash);
      await container.read(godotSurfaceProvider).launch(40123, token);
      expect((calls.single.arguments as Map).containsKey('test'), isFalse);
      expect(container.read(godotTestProblemProvider), GodotTestProblem.crash);
    });

    test('godotAllowAgain clears the block and asks the map home again when no night runs', () {
      final dir = Directory.systemTemp.createTempSync('godot-host-allow-');
      addTearDown(() => dir.deleteSync(recursive: true));
      File('${dir.path}${Platform.pathSeparator}block.json')
          .writeAsStringSync(const GodotBlock(version: '1.0.0', reason: 'test', at: '2026-12-19T00:00:00Z').toJson());
      final container = ProviderContainer(
        overrides: [
          godotHostEnabledProvider.overrideWithValue(true),
          godotKeepsRunningProvider.overrideWithValue(true),
          godotRunStoreMakerProvider.overrideWithValue(() => GodotRunStore(dir: dir, version: '1.0.0')),
          godotSurfaceProvider.overrideWith((ref) => _CountingSurface()),
          partyNightProvider.overrideWith(_NoNight.new),
        ],
      );
      addTearDown(container.dispose);
      final store = container.read(godotRunStoreProvider)!;
      expect(store.allowed, isFalse);
      expect(container.read(godotMapHomeProvider), isNull);
      container.read(allowAgainProbe)();
      expect(store.allowed, isTrue);
      expect(container.read(godotMapHomeProvider), isNotNull);
    });

    test('godotAllowAgainProvider clears the block and asks the map home again, as godotAllowAgain does', () {
      final dir = Directory.systemTemp.createTempSync('godot-host-allow-');
      addTearDown(() => dir.deleteSync(recursive: true));
      File('${dir.path}${Platform.pathSeparator}block.json')
          .writeAsStringSync(const GodotBlock(version: '1.0.0', reason: 'test', at: '2026-12-19T00:00:00Z').toJson());
      final container = ProviderContainer(
        overrides: [
          godotHostEnabledProvider.overrideWithValue(true),
          godotKeepsRunningProvider.overrideWithValue(true),
          godotRunStoreMakerProvider.overrideWithValue(() => GodotRunStore(dir: dir, version: '1.0.0')),
          godotSurfaceProvider.overrideWith((ref) => _CountingSurface()),
          partyNightProvider.overrideWith(_NoNight.new),
        ],
      );
      addTearDown(container.dispose);
      final store = container.read(godotRunStoreProvider)!;
      expect(store.allowed, isFalse);
      expect(container.read(godotMapHomeProvider), isNull);
      container.read(godotAllowAgainProvider)();
      expect(store.allowed, isTrue);
      expect(container.read(godotMapHomeProvider), isNotNull);
    });

    test('godotAllowAgain with a hosted night running allows the store but does not rebuild the home', () {
      final dir = Directory.systemTemp.createTempSync('godot-host-allow-');
      addTearDown(() => dir.deleteSync(recursive: true));
      File('${dir.path}${Platform.pathSeparator}block.json')
          .writeAsStringSync(const GodotBlock(version: '1.0.0', reason: 'test', at: '2026-12-19T00:00:00Z').toJson());
      final container = ProviderContainer(
        overrides: [
          godotHostEnabledProvider.overrideWithValue(true),
          godotKeepsRunningProvider.overrideWithValue(true),
          godotRunStoreMakerProvider.overrideWithValue(() => GodotRunStore(dir: dir, version: '1.0.0')),
          godotSurfaceProvider.overrideWith((ref) => _CountingSurface()),
          partyNightProvider.overrideWith(_HostedNight.new),
        ],
      );
      addTearDown(container.dispose);
      final store = container.read(godotRunStoreProvider)!;
      expect(container.read(godotMapHomeProvider), isNull);
      container.read(allowAgainProbe)();
      expect(store.allowed, isTrue);
      expect(container.read(godotMapHomeProvider), isNull, reason: 'the home counts from the next night');
      (container.read(partyNightProvider.notifier) as _HostedNight).over();
      expect(
        container.read(godotMapHomeProvider),
        isNotNull,
        reason: 'the night is over: the next one has the 3D home',
      );
    });

    test('a night that ends while the 3D map is still off leaves it off', () {
      final dir = Directory.systemTemp.createTempSync('godot-host-allow-');
      addTearDown(() => dir.deleteSync(recursive: true));
      File('${dir.path}${Platform.pathSeparator}block.json')
          .writeAsStringSync(const GodotBlock(version: '1.0.0', reason: 'test', at: '2026-12-19T00:00:00Z').toJson());
      final container = ProviderContainer(
        overrides: [
          godotHostEnabledProvider.overrideWithValue(true),
          godotKeepsRunningProvider.overrideWithValue(true),
          godotRunStoreMakerProvider.overrideWithValue(() => GodotRunStore(dir: dir, version: '1.0.0')),
          godotSurfaceProvider.overrideWith((ref) => _CountingSurface()),
          partyNightProvider.overrideWith(_HostedNight.new),
        ],
      );
      addTearDown(container.dispose);
      expect(container.read(godotMapHomeProvider), isNull);
      (container.read(partyNightProvider.notifier) as _HostedNight).over();
      expect(container.read(godotMapHomeProvider), isNull);
    });

    test('godotAllowAgain with no store does nothing', () {
      final container = ProviderContainer(overrides: [godotKeepsRunningProvider.overrideWithValue(false)]);
      addTearDown(container.dispose);
      expect(container.read(godotRunStoreProvider), isNull);
      expect(() => container.read(allowAgainProbe)(), returnsNormally);
    });
  });

  group('the GODOT_HOST gate', () {
    test('unset: no Godot surface is created and there is no map home', () {
      var created = 0;
      final container = ProviderContainer(
        overrides: [
          godotSurfaceProvider.overrideWith((ref) {
            created++;
            return _CountingSurface();
          }),
        ],
      );
      addTearDown(container.dispose);
      expect(godotHostEnabled, isFalse);
      expect(container.read(godotMapHomeProvider), isNull);
      expect(created, 0);
    });

    test('unset: the night hooks attach nothing and no Godot surface is created', () {
      var created = 0;
      final container = ProviderContainer(
        overrides: [
          godotSurfaceProvider.overrideWith((ref) {
            created++;
            return _CountingSurface();
          }),
        ],
      );
      addTearDown(container.dispose);
      container.read(godotHomeDriverProvider);
      expect(created, 0);
      expect(container.read(godotMapHomeProvider), isNull);
    });

    test('set: one map home over the surface', () {
      var created = 0;
      final container = ProviderContainer(
        overrides: [
          godotHostEnabledProvider.overrideWithValue(true),
          godotSurfaceProvider.overrideWith((ref) {
            created++;
            return _CountingSurface();
          }),
        ],
      );
      addTearDown(container.dispose);
      final home = container.read(godotMapHomeProvider);
      expect(home, isNotNull);
      expect(identical(container.read(godotMapHomeProvider), home), isTrue);
      expect(created, 1);
    });
  });

  group('godotHostOn (the 3D home is on with the flag, and in an iOS release build)', () {
    // A test run is never a release iOS build (kReleaseMode and kIsWeb are false here too), so release, web and the
    // platform are fed in by hand.
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    const platforms = [
      TargetPlatform.iOS,
      TargetPlatform.android,
      TargetPlatform.macOS,
      TargetPlatform.windows,
      TargetPlatform.linux,
      TargetPlatform.fuchsia,
    ];

    test('with the flag on it is true on every platform, release or not, web or not', () {
      for (final platform in platforms) {
        for (final release in [false, true]) {
          for (final web in [false, true]) {
            expect(
              godotHostOn(flag: true, release: release, web: web, platform: platform),
              isTrue,
              reason: '$platform release=$release web=$web',
            );
          }
        }
      }
    });

    test('with the flag off only a release iOS build that is not web is on', () {
      const rows = [
        (TargetPlatform.iOS, false, false, false),
        (TargetPlatform.iOS, true, false, true),
        (TargetPlatform.iOS, true, true, false),
        (TargetPlatform.iOS, false, true, false),
        (TargetPlatform.android, true, false, false),
        (TargetPlatform.macOS, true, false, false),
        (TargetPlatform.windows, true, false, false),
        (TargetPlatform.linux, true, false, false),
        (TargetPlatform.fuchsia, true, false, false),
      ];
      for (final (platform, release, web, expected) in rows) {
        expect(
          godotHostOn(flag: false, release: release, web: web, platform: platform),
          expected,
          reason: '$platform release=$release web=$web',
        );
      }
    });

    test('the provider is off on every platform in a test run (flag off, not a release build)', () {
      for (final platform in platforms) {
        debugDefaultTargetPlatformOverride = platform;
        final container = ProviderContainer();
        addTearDown(container.dispose);
        expect(container.read(godotHostEnabledProvider), isFalse, reason: '$platform');
      }
    });
  });

  group('godotInFrontOverride (the host counts as present while Godot is in front)', () {
    test('a build with the gate off: nothing is ever in front', () {
      final container = ProviderContainer(overrides: [godotInFrontOverride]);
      addTearDown(container.dispose);
      expect(container.read(hostGodotInFrontProvider)(), isFalse);
    });

    test('follows the map home: in front reads true, back reads false, at the time of the call', () {
      final home = _FrontHome();
      addTearDown(home.dispose);
      final container = ProviderContainer(
        overrides: [godotMapHomeProvider.overrideWithValue(home), godotInFrontOverride],
      );
      addTearDown(container.dispose);
      final inFront = container.read(hostGodotInFrontProvider);
      expect(inFront(), isFalse);
      home.front = true;
      expect(inFront(), isTrue);
      home.front = false;
      expect(inFront(), isFalse);
    });
  });
}

/// A map home whose front flag the test sets.
final class _FrontHome extends GodotMapHome {
  _FrontHome() : super(surface: _CountingSurface());

  bool front = false;

  @override
  bool get godotInFront => front;
}
