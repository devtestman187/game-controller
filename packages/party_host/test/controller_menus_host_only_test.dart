import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/testing.dart';

import 'support/host_harness.dart';

/// Counts what each button got.
class _Presses {
  final counts = <String, int>{};
  void call(String id) => counts[id] = (counts[id] ?? 0) + 1;
  int of(String id) => counts[id] ?? 0;
}

/// A column of buttons; the ids in [hostOnly] sit under [HostOnly].
class _Screen extends StatelessWidget {
  const _Screen({required this.ids, required this.hostOnly, required this.presses});

  final List<String> ids;
  final Set<String> hostOnly;
  final _Presses presses;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final id in ids)
            Builder(
              builder: (_) {
                final button = HostButton(key: Key(id), label: id, onPressed: () => presses(id));
                return hostOnly.contains(id) ? HostOnly(child: button) : button;
              },
            ),
        ],
      ),
    ),
  );
}

Future<(FakeHostService, _Presses)> _pump(WidgetTester tester, List<String> ids, Set<String> hostOnly) async {
  final presses = _Presses();
  final fake = await pumpHost(
    tester,
    screen: _Screen(ids: ids, hostOnly: hostOnly, presses: presses),
  );
  await neutral(tester, fake, ['p1']);
  return (fake, presses);
}

Future<void> _focus(WidgetTester tester, String id) async {
  Focus.of(tester.element(focusText(id))).requestFocus();
  await tester.pump();
}

void main() {
  testWidgets('a pad cannot press a HostOnly button, even with the focus on it', (tester) async {
    final (fake, presses) = await _pump(tester, ['free', 'host'], {'host'});
    await _focus(tester, 'host');
    await press(tester, fake, 'p1', GamepadButton.a);
    expect(presses.of('host'), 0, reason: 'the pad\'s A never reaches a HostOnly button');
  });

  testWidgets('a pad direction never lands on a HostOnly button and A still works on the rest', (tester) async {
    final (fake, presses) = await _pump(tester, ['free', 'host'], {'host'});
    await _focus(tester, 'free');
    await press(tester, fake, 'p1', GamepadButton.dpadDown);
    expect(focused(tester, 'host'), isFalse, reason: 'down must not leave the focus on the HostOnly button');
    expect(focused(tester, 'free'), isTrue, reason: 'with nothing else to press the focus returns where it was');
    await press(tester, fake, 'p1', GamepadButton.a);
    expect(presses.of('free'), 1);
    expect(presses.of('host'), 0);
  });

  testWidgets('a pad direction steps past a HostOnly button to the next pressable one', (tester) async {
    final (fake, presses) = await _pump(tester, ['one', 'host', 'two'], {'host'});
    await _focus(tester, 'one');
    await press(tester, fake, 'p1', GamepadButton.dpadDown);
    expect(focused(tester, 'two'), isTrue, reason: 'down skips the HostOnly button');
    await press(tester, fake, 'p1', GamepadButton.dpadUp);
    expect(focused(tester, 'one'), isTrue, reason: 'up skips it too');
    expect(presses.of('host'), 0);
  });

  testWidgets('where only HostOnly buttons are pressable, pad A, B and directions do nothing', (tester) async {
    final (fake, presses) = await _pump(tester, ['host1', 'host2'], {'host1', 'host2'});
    // Push a settings-like screen over the first, as the TV does.
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    final presses2 = _Presses();
    navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => _Screen(ids: ['hostA', 'hostB'], hostOnly: {'hostA', 'hostB'}, presses: presses2),
      ),
    );
    await navigated(tester);
    await _focus(tester, 'hostA');
    for (final b in [
      GamepadButton.dpadDown,
      GamepadButton.dpadUp,
      GamepadButton.dpadLeft,
      GamepadButton.dpadRight,
      GamepadButton.a,
      GamepadButton.b,
    ]) {
      await press(tester, fake, 'p1', b);
      await navigated(tester);
      expect(find.byKey(const Key('hostA')), findsOneWidget, reason: '${b.name} must not leave the screen');
      expect(focused(tester, 'hostA'), isTrue, reason: '${b.name} must not move the focus');
    }
    expect(presses.counts, isEmpty);
    expect(presses2.counts, isEmpty);
  });

  testWidgets('the remote or keyboard OK still presses a HostOnly button', (tester) async {
    final (_, presses) = await _pump(tester, ['free', 'host'], {'host'});
    await _focus(tester, 'host');
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pump();
    expect(presses.of('host'), 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(presses.of('host'), 2);
  });
}
