import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tvtest/src/godot_test.dart';
import 'package:tvtest/src/ui/godot_test_screen.dart';
import 'package:tvtest/src/ui/home/home_screen.dart';

import 'support/pump_app.dart';

const _channel = MethodChannel('thumbparty/godot_test');

/// Answers `launch` with [answer] and records the renderers asked for.
List<Object?> _fakeNative(WidgetTester tester, String answer) {
  final launches = <Object?>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (call) async {
    if (call.method == 'launch') launches.add(call.arguments);
    return answer;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, null));
  return launches;
}

/// What the native side does when the Godot process ends: tells Flutter.
Future<void> _nativeReturned(WidgetTester tester, int elapsedMs) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    _channel.name,
    _channel.codec.encodeMethodCall(MethodCall('returned', elapsedMs)),
    (_) {},
  );
  await tester.pumpAndSettle();
}

Future<void> _openGodotScreen(WidgetTester tester) async {
  await tapVisible(tester, find.text('Godot test'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('without the GODOT_TEST define there is no Godot test entry', (tester) async {
    expect(godotTestEnabled, isFalse, reason: 'a test run has no --dart-define');
    await pumpApp(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Godot test'), findsNothing);
  });

  testWidgets('with the flag on, the home screen shows the Godot test entry', (tester) async {
    await pumpApp(tester, overrides: [godotTestEnabledProvider.overrideWithValue(true)]);
    expect(find.text('Godot test'), findsOneWidget);
    await _openGodotScreen(tester);
    expect(find.byType(GodotTestScreen), findsOneWidget);
    expect(find.text('Compatibility'), findsOneWidget);
    expect(find.text('Mobile'), findsOneWidget);
  });

  testWidgets('a "not available" answer shows a message and no exception', (tester) async {
    final launches = _fakeNative(tester, 'not available');
    await pumpApp(tester, overrides: [godotTestEnabledProvider.overrideWithValue(true)]);
    await _openGodotScreen(tester);
    await tester.tap(find.text('Compatibility'));
    await tester.pumpAndSettle();
    expect(launches, ['compatibility']);
    expect(find.text('Godot is not available in this build.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('after Godot returns, the screen and its state survive and a second launch works', (tester) async {
    final launches = _fakeNative(tester, 'started');
    await pumpApp(tester, overrides: [godotTestEnabledProvider.overrideWithValue(true)]);
    await _openGodotScreen(tester);

    await tester.tap(find.text('Mobile'));
    await tester.pumpAndSettle();
    expect(launches, ['mobile']);
    expect(find.text('Godot is running.'), findsOneWidget);

    await _nativeReturned(tester, 4200);
    expect(find.byType(GodotTestScreen), findsOneWidget, reason: 'still on the same screen');
    expect(find.text('Back from Godot after 4200 ms. Launches: 1'), findsOneWidget);

    await tester.tap(find.text('Compatibility'));
    await tester.pumpAndSettle();
    expect(launches, ['mobile', 'compatibility']);
    await _nativeReturned(tester, 900);
    expect(find.text('Back from Godot after 900 ms. Launches: 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
