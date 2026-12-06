import 'package:connection/connection.dart';
import 'package:controller/src/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:protocol/protocol.dart';

import 'support/fakes.dart';
import 'support/joined.dart';
import 'support/pump_app.dart';

const _active = OpeningMessage(active: true, seat: 2, players: 4, price: 3, games: 5);

const _round = ChoicesMessage(
  round: 1,
  title: 'Shop',
  cards: [ChoiceCard(id: 'save', title: 'Save')],
  endsInMs: 5000,
);

/// A client and a container made inside the test's own (fake-time) zone, so the 30 s limit runs on the test's clock.
Future<({FakeClient client, ProviderContainer container})> _fresh(WidgetTester tester) async {
  final client = FakeClient();
  final container = ProviderContainer(overrides: [clientProvider.overrideWithValue(client)])..read(openingProvider);
  addTearDown(container.dispose);
  client.emit(connected);
  await tester.pump();
  return (client: client, container: container);
}

/// OB4, the phone's side: the opening a joined phone holds, and every way it is cleared (opening1b, B3). The host's
/// side (what it sends, and when) is in test/systest/opening1b_wire*_test.dart in party_host.
void main() {
  late FakeClient client;
  late ProviderContainer container;

  /// Lets the stream listeners the providers hold run.
  Future<void> flush() => Future<void>.delayed(Duration.zero);

  setUp(() async {
    client = FakeClient();
    container = ProviderContainer(overrides: [clientProvider.overrideWithValue(client)]);
    container.read(openingProvider);
    client.emit(connected);
    await flush();
  });

  tearDown(() async {
    container.dispose();
    await client.dispose();
  });

  Future<void> start() async {
    client.opening(_active);
    await flush();
  }

  test('no opening is held before the host sends one', () {
    expect(container.read(openingProvider), isNull);
  });

  test('an active opening is held with the phone\'s own spot, the goal and the price', () async {
    await start();
    final opening = container.read(openingProvider);
    expect(opening, _active);
    expect((opening!.seat, opening.players, opening.price, opening.games), (2, 4, 3, 5));
  });

  test('active false clears it, as a finish, a skip and an abort all end it', () async {
    await start();
    client.opening(const OpeningMessage.ended());
    await flush();
    expect(container.read(openingProvider), isNull);
  });

  test('an opening that is not active never shows, so a stray active false sets nothing', () async {
    client.opening(const OpeningMessage.ended());
    await flush();
    expect(container.read(openingProvider), isNull);
  });

  test('a choices message clears it', () async {
    await start();
    client.choicesRound(_round);
    await flush();
    expect(container.read(openingProvider), isNull);
  });

  test('a view start clears it', () async {
    await start();
    client.viewStart(arenaStart());
    await flush();
    expect(container.read(openingProvider), isNull);
  });

  test('the host going away clears it', () async {
    await start();
    client.hostAway(30);
    await flush();
    expect(container.read(openingProvider), isNull);
  });

  test('a dropped link clears it, and it stays while the link is up', () async {
    await start();
    expect(container.read(openingProvider), isNotNull, reason: 'the link is up');
    client.emit(const ClientSnapshot(status: ClientStatus.idle));
    await flush();
    expect(container.read(openingProvider), isNull);
  });

  test('after a drop and a return the opening stays gone until the host sends active true again', () async {
    await start();
    client.emit(const ClientSnapshot(status: ClientStatus.idle));
    await flush();
    client.emit(connected);
    await flush();
    expect(container.read(openingProvider), isNull, reason: 'no active true came again');
    await start();
    expect(container.read(openingProvider), _active, reason: 'the host sent it again to the returning phone');
  });

  testWidgets('it clears itself 30 s after it was set, and not before', (tester) async {
    final (:client, :container) = await _fresh(tester);
    client.opening(_active);
    await tester.pump();
    await tester.pump(const Duration(seconds: 29));
    expect(container.read(openingProvider), _active, reason: 'at 29 s');
    await tester.pump(const Duration(seconds: 1));
    expect(container.read(openingProvider), isNull, reason: 'at 30 s');
  });

  testWidgets('a second active true (a returning phone) runs the 30 s again from there', (tester) async {
    final (:client, :container) = await _fresh(tester);
    client.opening(_active);
    await tester.pump();
    await tester.pump(const Duration(seconds: 20));
    client.opening(_active);
    await tester.pump();
    await tester.pump(const Duration(seconds: 20));
    expect(container.read(openingProvider), _active, reason: '20 s after the second message');
    await tester.pump(const Duration(seconds: 10));
    expect(container.read(openingProvider), isNull);
  });

  testWidgets('a cleared opening leaves no timer to clear a later one early', (tester) async {
    final (:client, :container) = await _fresh(tester);
    client.opening(_active);
    await tester.pump();
    await tester.pump(const Duration(seconds: 10));
    client.opening(const OpeningMessage.ended());
    await tester.pump();
    client.opening(_active);
    await tester.pump();
    await tester.pump(const Duration(seconds: 25));
    expect(container.read(openingProvider), _active, reason: 'the first timer is gone');
    await tester.pump(const Duration(seconds: 5));
    expect(container.read(openingProvider), isNull);
  });
}
