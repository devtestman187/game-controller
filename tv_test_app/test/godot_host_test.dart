import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:tvtest/src/godot_host.dart';

class _CountingSurface implements GodotSurface {
  @override
  Future<void> launch(int port, String token) async {}
  @override
  Future<void> front() async {}
  @override
  Future<void> back() async {}
  @override
  Future<void> finish() async {}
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

    test('front, back and finish are plain calls with those names', () async {
      final surface = ChannelGodotSurface();
      await surface.front();
      await surface.back();
      await surface.finish();
      expect(calls.map((c) => c.method), ['front', 'back', 'finish']);
    });

    test('a missing native side is not an error', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
      await ChannelGodotSurface().front();
      await ChannelGodotSurface().launch(1, 'x');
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
}
