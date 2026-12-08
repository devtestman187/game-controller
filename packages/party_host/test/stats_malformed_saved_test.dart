import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/testing.dart';

import 'support/host_harness.dart';

/// A saved stats file with a malformed field must not take the Stats screen down (R2): the screen still opens, with
/// its title, and nothing is thrown.
void main() {
  testWidgets('a malformed saved session (a wrong-typed player install) still shows the Stats screen', (tester) async {
    final bad = sampleSession();
    bad['players'] = [
      {'install': 7},
    ];
    await pumpHost(tester, screen: const StatsScreen(), sessions: [bad]);
    expect(find.byType(StatsScreen), findsOneWidget);
    expect(find.text(HostText.stats), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
