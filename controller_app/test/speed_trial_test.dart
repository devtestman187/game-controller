// The speed test trial: one button on the iPhone's Home that starts Godot and brings it to the front, and no 3D map
// on iOS while the trial pack is in the map file's place.
import 'dart:io';

import 'package:controller/src/trial/speed_trial.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:godot_host/godot_host.dart';
import 'package:party_host/party_host.dart' as party;

import 'support/pump_app.dart';

const _label = 'Speed test (trial)';

/// The calls on the Godot channel, in order; `launch` answers the next of [answers] ('throw' makes it throw). Each call
/// is also added to [events] by its method name, so a test can see the screen-awake calls in the same order.
List<MethodCall> _godotCalls(WidgetTester tester, {List<String>? answers, List<String>? events}) {
  final calls = <MethodCall>[];
  const channel = MethodChannel('thumbparty/godot_host');
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
    calls.add(call);
    events?.add(call.method);
    if (call.method != 'launch' || answers == null || answers.isEmpty) return 'ok';
    final answer = answers.removeAt(0);
    if (answer == 'throw') throw StateError('engine crashed');
    return answer;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null));
  return calls;
}

/// Records the screen-awake calls in [events] as 'awake on' or 'awake off'.
class _FakeAwake implements party.ScreenAwake {
  _FakeAwake(this.events);

  final List<String> events;

  @override
  Future<void> set(bool on) async => events.add(on ? 'awake on' : 'awake off');
}

/// Home of an unpaired landscape phone, its coach marks seen. The safe area is an iPhone's: 47 at each side, 21 below.
Future<void> _home(
  WidgetTester tester, {
  bool isIOS = true,
  bool tablet = false,
  party.GodotRunStore? store,
  List<String>? events,
}) async {
  await pumpApp(
    tester,
    isIOS: isIOS,
    tablet: tablet,
    toConnect: false,
    saved: {'showTips': false},
    screen: const Size(844, 390),
    padding: const FakeViewPadding(left: 47, right: 47, bottom: 21),
    // The real wakelock's platform call never answers inside a widget test, so every Home gets the fake.
    extra: [
      if (store != null) godotRunStoreProvider.overrideWithValue(store),
      party.screenAwakeProvider.overrideWithValue(_FakeAwake(events ?? [])),
    ],
  );
  await settle(tester);
}

Future<void> _tap(WidgetTester tester) async {
  await tester.tap(find.text(_label));
  await settle(tester);
}

void main() {
  testWidgets('an iPhone has the button on Home, big enough and on screen without scrolling', (tester) async {
    await _home(tester);
    final button = find.widgetWithText(party.ToyButton, _label);
    expect(button, findsOneWidget);
    final rect = tester.getRect(button);
    expect(rect.height, greaterThanOrEqualTo(48));
    // The safe area of 844x390 with those insets.
    expect(const Rect.fromLTRB(47, 0, 797, 369).contains(rect.topLeft), isTrue, reason: '$rect');
    expect(const Rect.fromLTRB(47, 0, 797, 369).contains(rect.bottomRight), isTrue, reason: '$rect');
    final words = tester.widget<Text>(find.text(_label));
    final size = words.style?.fontSize ?? DefaultTextStyle.of(tester.element(find.text(_label))).style.fontSize!;
    expect(size, greaterThanOrEqualTo(14), reason: 'the phone text floor');
  });

  testWidgets('an Android phone has no button', (tester) async {
    await _home(tester, isIOS: false);
    expect(find.text(_label), findsNothing);
  });

  testWidgets('an iPad has no button', (tester) async {
    await _home(tester, tablet: true);
    expect(find.text(_label), findsNothing);
  });

  testWidgets('a tap starts Godot then fronts it, and the next tap only fronts', (tester) async {
    final calls = _godotCalls(tester);
    await _home(tester);
    await _tap(tester);
    expect([for (final c in calls) c.method], ['launch', 'front']);
    // There is no feed: the port and the token are only there because the native side asks for them.
    expect(calls.first.arguments, {'port': 0, 'token': 'trial'});
    await _tap(tester);
    expect([for (final c in calls) c.method], ['launch', 'front', 'front']);
  });

  testWidgets('a start that fails is not fronted, and the next tap tries again', (tester) async {
    final calls = _godotCalls(tester, answers: ['not available']);
    await _home(tester);
    await _tap(tester);
    expect([for (final c in calls) c.method], ['launch']);
    await _tap(tester);
    expect([for (final c in calls) c.method], ['launch', 'launch', 'front']);
  });

  testWidgets('the screen is kept awake before the front, and again on the second tap', (tester) async {
    final events = <String>[];
    _godotCalls(tester, events: events);
    await _home(tester, events: events);
    await _tap(tester);
    expect(events, ['awake on', 'launch', 'front']);
    await _tap(tester);
    expect(events, ['awake on', 'launch', 'front', 'awake on', 'front']);
  });

  testWidgets('a start that fails turns the screen awake back off and shows the message', (tester) async {
    final events = <String>[];
    _godotCalls(tester, answers: ['not available'], events: events);
    await _home(tester, events: events);
    await _tap(tester);
    expect(events, ['awake on', 'launch', 'awake off']);
    expect(find.text('Speed test did not start'), findsOneWidget);
  });

  testWidgets('the tap after a failed start tries again and fronts the engine', (tester) async {
    final events = <String>[];
    _godotCalls(tester, answers: ['not available'], events: events);
    await _home(tester, events: events);
    await _tap(tester);
    await _tap(tester);
    expect(events, ['awake on', 'launch', 'awake off', 'awake on', 'launch', 'front']);
  });

  testWidgets('a start that throws turns the screen awake off, shows the message, and tries again', (tester) async {
    final events = <String>[];
    _godotCalls(tester, answers: ['throw'], events: events);
    await _home(tester, events: events);
    await _tap(tester);
    expect(events, ['awake on', 'launch', 'awake off']);
    expect(find.text('Speed test did not start'), findsOneWidget);
    await _tap(tester);
    expect(events, ['awake on', 'launch', 'awake off', 'awake on', 'launch', 'front']);
  });

  testWidgets("the launch names the run record's folder, so the engine's log is shared", (tester) async {
    final calls = _godotCalls(tester);
    final store = party.GodotRunStore(dir: Directory('run-folder'), version: '1');
    await _home(tester, store: store);
    await _tap(tester);
    expect(calls.first.arguments, {'port': 0, 'token': 'trial', 'record': 'run-folder'});
  });

  test('the 3D map is off on an iOS release build and unchanged elsewhere', () {
    bool on(TargetPlatform platform, {bool flag = false, bool release = true}) =>
        trialGodotHostOn(flag: flag, release: release, web: false, platform: platform);
    expect(on(TargetPlatform.iOS), isFalse);
    expect(on(TargetPlatform.iOS, flag: true, release: false), isFalse);
    expect(on(TargetPlatform.android), isFalse);
    expect(on(TargetPlatform.android, flag: true), isTrue);
    expect(on(TargetPlatform.windows, flag: true), isTrue);
  });

  test('the app starts with the trial overrides', () {
    // main() cannot be run in a test, so the wiring is read from the source.
    expect(File('lib/main.dart').readAsStringSync(), contains('...speedTrialOverrides,'));
    expect(speedTrialOverrides, hasLength(1));
  });
}
