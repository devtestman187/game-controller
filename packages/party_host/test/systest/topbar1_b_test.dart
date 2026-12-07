import 'package:connection/connection.dart' show HostSnapshot;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/testing.dart';

import '../support/host_harness.dart';

/// topbar1 Part B, TB8 (docs/test/system-test-plan.md): the night's start card shows the pairing code in its header, in
/// a pill next to the title, and the rounds chips stand between it and the phone's floating buttons. When the host
/// makes a new code the pill shows it. Written before the pill exists.
const _phone = Size(852, 393);
const _cornerPx = 66.0;
const _seed = 7;

Future<FakeHostService> _pumpCard(WidgetTester tester) => pumpHost(
  tester,
  screen: const NightStartScreen(seed: _seed),
  size: _phone,
  framed: true,
  overrides: [hostCornerInsetProvider.overrideWithValue(_cornerPx)],
);

void main() {
  testWidgets('TB8: the start card\'s header shows the current code in a pill', (tester) async {
    await _pumpCard(tester);
    final pill = find.byKey(const Key('nightStartCode'));
    expect(pill, findsOneWidget);
    expect(find.descendant(of: pill, matching: find.text('Code')), findsOneWidget);
    expect(find.descendant(of: pill, matching: find.text(sampleState().host.pairingCode)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TB8: the pill stands left of the rounds chips and the chips end before the corner', (tester) async {
    await _pumpCard(tester);
    final pill = tester.getRect(find.byKey(const Key('nightStartCode')));
    final chips = tester.getRect(find.byType(RoundSegment));
    expect(pill.right, lessThanOrEqualTo(chips.left), reason: 'the code is left of the chips: $pill $chips');
    expect(chips.right, lessThanOrEqualTo(_phone.width - _cornerPx + 0.01), reason: 'the chips clear the corner');
    final header = tester.getRect(find.byKey(const Key('hostFrameHeader')));
    expect(pill.top, greaterThanOrEqualTo(header.top));
    expect(pill.bottom, lessThanOrEqualTo(header.bottom));
    expect(tester.takeException(), isNull);
  });

  testWidgets('TB8: a new code from the host shows in the pill', (tester) async {
    final fake = await _pumpCard(tester);
    final old = fake.state.host;
    fake.state = HostViewState(
      hostName: fake.state.hostName,
      host: HostSnapshot(running: old.running, port: old.port, pairingCode: '8316', controllers: old.controllers),
      addresses: fake.state.addresses,
      advertise: fake.state.advertise,
      advertisedName: fake.state.advertisedName,
      advertiseError: fake.state.advertiseError,
      serverError: fake.state.serverError,
      sims: fake.state.sims,
    );
    fake.emit();
    await tester.pumpAndSettle();
    final pill = find.byKey(const Key('nightStartCode'));
    expect(find.descendant(of: pill, matching: find.text('8316')), findsOneWidget);
    expect(find.descendant(of: pill, matching: find.text(sampleState().host.pairingCode)), findsNothing);
  });
}
