import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tvtest/src/godot_test.dart';
import 'package:tvtest/src/swap_probe.dart';
import 'package:tvtest/src/ui/godot_test_screen.dart';

import 'support/pump_app.dart';

class _FakeNative implements SwapProbeNative {
  _FakeNative(this.clock, {this.answers = const {}});

  final int Function() clock;
  final Map<String, String> answers;
  final calls = <String>[];
  final times = <int>[];

  Future<String> _record(String name) async {
    calls.add(name);
    times.add(clock());
    return answers[name] ?? 'ok';
  }

  @override
  Future<String> keepLaunch(String args) => _record('keepLaunch:$args');
  @override
  Future<String> front() => _record('front');
  @override
  Future<String> back() => _record('back');
  @override
  Future<String> finishGodot() => _record('finishGodot');
}

const _args = 'compatibility|--look=tv|--tour=night|--lightsper=2|--headlights=0';

int Function() _clock(WidgetTester tester) =>
    () => tester.binding.clock.now().millisecondsSinceEpoch;

bool _isTick(String l) => l.startsWith('KEEPALIVE tick ');

void main() {
  testWidgets('the sequence: launch, 15 s, ten back/front cycles at 8 s, front 10 min, back, finish', (tester) async {
    final now = _clock(tester);
    final start = now();
    final native = _FakeNative(now);
    final lines = <String>[];
    var done = false;
    SwapProbe(native: native, nowMs: now, log: lines.add).run().then((_) => done = true).ignore();
    await tester.pump(const Duration(seconds: 776));
    expect(done, isTrue);

    final expected = <String>['keepLaunch:$_args'];
    final secs = <int>[0];
    var t = 15;
    for (var i = 0; i < 10; i++) {
      expected.add('back');
      secs.add(t);
      t += 8;
      expected.add('front');
      secs.add(t);
      t += 8;
    }
    expected.add('front');
    secs.add(t);
    t += 600;
    expected.add('back');
    secs.add(t);
    expected.add('finishGodot');
    secs.add(t);
    expect(native.calls, expected);
    expect(native.times.map((ms) => (ms - start) ~/ 1000).toList(), secs);
    expect(lines.where((l) => l.startsWith('KEEPALIVE step ')).length, expected.length);
  });

  testWidgets('a tick prints once per second while running and none after', (tester) async {
    final now = _clock(tester);
    final lines = <String>[];
    SwapProbe(native: _FakeNative(now), nowMs: now, log: lines.add).run().ignore();
    await tester.pump(const Duration(seconds: 5));
    final ticks = lines.where(_isTick).toList();
    expect(ticks.length, 5);
    expect(ticks.first.split(' ').last, '1');
    expect(ticks.last.split(' ').last, '5');
    await tester.pump(const Duration(seconds: 800));
    expect(lines.where(_isTick).length, 775, reason: 'one per second for the 775 s the sequence takes');
    await tester.pump(const Duration(seconds: 30));
    expect(lines.where(_isTick).length, 775);
  });

  testWidgets('a "not available" answer stops the sequence and the ticks, and throws nothing', (tester) async {
    final now = _clock(tester);
    final native = _FakeNative(now, answers: {'keepLaunch:$_args': godotNotAvailable});
    final lines = <String>[];
    Object? error;
    var done = false;
    SwapProbe(native: native, nowMs: now, log: lines.add).run().then((_) => done = true).catchError((Object e) {
      error = e;
      return false;
    }).ignore();
    await tester.pump(const Duration(seconds: 60));
    expect(done, isTrue);
    expect(error, isNull);
    expect(native.calls, ['keepLaunch:$_args']);
    expect(lines.where(_isTick).length, lessThanOrEqualTo(1));
  });

  testWidgets('without the GODOT_TEST define the Swap probe button is absent', (tester) async {
    await pumpApp(tester);
    expect(find.text('Swap probe'), findsNothing);
  });

  testWidgets('with the flag on the Godot test screen has the Swap probe button', (tester) async {
    const channel = MethodChannel('thumbparty/godot_test');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async => 'not available');
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
    await pumpApp(tester, overrides: [godotTestEnabledProvider.overrideWithValue(true)]);
    await tapVisible(tester, find.text('Godot test'));
    await tester.pumpAndSettle();
    expect(find.byType(GodotTestScreen), findsOneWidget);
    expect(find.text('Swap probe'), findsOneWidget);
  });
}
