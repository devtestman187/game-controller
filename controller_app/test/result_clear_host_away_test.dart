import 'package:controller/src/providers/view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol/protocol.dart';

import 'support/host_app.dart';
import 'support/joined.dart';
import 'support/pump_app.dart';

/// The owner's decision: the result card goes when the TV goes away (B2 follow-up). A result card left over a TV that
/// has gone would hide the menu dots with nothing on screen to explain it, so a host going away clears the card and the
/// dots come back.

Finder _dots() => find.byKey(const Key('floatingDots'));

const _result = ViewResult(outcome: ViewOutcome.win, points: 5, round: 1, of: 3, place: 1);

void main() {
  testWidgets('the TV going away clears the result card, and the dots come back', (tester) async {
    final app = await joined(tester);
    app.client.viewEnd(const ViewEndMessage(reason: ViewEndReason.finished, result: _result));
    await settle(tester);
    final container = hostContainer(tester);
    expect(container.read(viewResultProvider), isNotNull, reason: 'the card is up before the TV goes');
    expect(_dots(), findsNothing, reason: 'the card hides the dots');

    app.client.hostAway(30);
    await settle(tester);
    expect(container.read(viewResultProvider), isNull, reason: 'the TV is away, so the card is cleared');
    expect(_dots(), findsOneWidget);
  });
}
