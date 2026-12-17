import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/testing.dart';

void main() {
  group('HostPresence', () {
    late FakeHostService host;
    late int clockMs;
    late int abandoned;

    /// Whether the round the shell is asked to end was playing: a stand-in for abandonRound's answer.
    var roundPlaying = true;

    bool abandon() {
      abandoned++;
      return roundPlaying;
    }

    HostPresence presence() => HostPresence(host: host, onAbandon: abandon, nowMs: () => clockMs);

    setUp(() {
      host = FakeHostService(sampleState());
      clockMs = 0;
      abandoned = 0;
      roundPlaying = true;
    });

    test('hidden 10 s then shown: the game resumes, the round stays', () async {
      final p = presence();
      addTearDown(p.dispose);
      p.hidden();
      expect(p.away.value, isTrue, reason: 'away from the moment it is hidden');

      clockMs = 10000;
      await p.shown();
      expect(p.away.value, isFalse);
      expect(host.resumes, 1);
      expect(abandoned, 0, reason: '10 s is inside the 30 s grace');
    });

    test('hidden tells the game host it is away, and shown inside the grace tells it back', () async {
      final p = presence();
      addTearDown(p.dispose);
      p.hidden();
      expect(host.gameHost.hostAways, [30], reason: 'the default grace, so a viewer counts down from 30 s');

      clockMs = 10000;
      await p.shown();
      expect(host.resumes, 1);
      expect(host.gameHost.hostAways, [30, null], reason: 'back after the server restarted, before the game unpauses');
      expect(abandoned, 0);
    });

    test('shown after the grace abandons the round and tells the phones the host is back', () async {
      final p = HostPresence(host: host, onAbandon: abandon, nowMs: () => clockMs, graceS: 20);
      addTearDown(p.dispose);
      p.hidden();
      expect(host.gameHost.hostAways, [20], reason: 'the grace this presence was given');

      clockMs = 21000;
      await p.shown();
      expect(abandoned, 1);
      expect(host.gameHost.hostAways, [20, null], reason: 'a phone that waited never stays on its wait card');
    });

    test('shown after the grace with nothing playing still tells the phones the host is back', () async {
      roundPlaying = false;
      final p = presence();
      addTearDown(p.dispose);
      p.hidden();

      clockMs = 31000;
      await p.shown();
      expect(abandoned, 1, reason: 'the shell is asked, and answers that nothing was on');
      expect(host.gameHost.hostAways, [30, null]);
      expect(p.away.value, isFalse);
    });

    test('hidden 31 s then shown: the round is abandoned', () async {
      final p = presence();
      addTearDown(p.dispose);
      p.hidden();

      clockMs = 31000;
      await p.shown();
      expect(p.away.value, isFalse);
      expect(host.resumes, 1);
      expect(abandoned, 1);
    });

    test('an abandoned round ends while the game is still paused', () async {
      bool? awayWhenAbandoned;
      late final HostPresence p;
      p = HostPresence(
        host: host,
        onAbandon: () {
          awayWhenAbandoned = p.away.value;
          return true;
        },
        nowMs: () => clockMs,
      );
      addTearDown(p.dispose);
      p.hidden();
      clockMs = 31000;
      await p.shown();
      expect(awayWhenAbandoned, isTrue, reason: 'no step runs between coming back and leaving the round');
    });

    test('hidden twice without shown is one away period', () async {
      final p = presence();
      addTearDown(p.dispose);
      var changes = 0;
      p.away.addListener(() => changes++);

      p.hidden();
      p.hidden();
      expect(p.away.value, isTrue);
      expect(changes, 1, reason: 'the second report changed nothing');

      clockMs = 5000;
      await p.shown();
      expect(p.away.value, isFalse);
      expect(changes, 2);
      expect(abandoned, 0, reason: 'the grace counts from the first hidden report');
    });

    group('with Godot in front', () {
      var inFront = true;
      HostPresence godotPresence() =>
          HostPresence(host: host, onAbandon: abandon, nowMs: () => clockMs, godotInFront: () => inFront);

      setUp(() => inFront = true);

      test('hidden 60 s then shown: no away, no restart, no abandon', () async {
        final p = godotPresence();
        addTearDown(p.dispose);
        p.hidden();
        expect(p.away.value, isFalse);
        expect(host.gameHost.hostAways, isEmpty, reason: 'phones hear no host away');

        clockMs = 60000;
        await p.shown();
        expect(host.resumes, 0);
        expect(abandoned, 0);
        expect(host.gameHost.hostAways, isEmpty);
        expect(p.away.value, isFalse);
      });

      test('godot not in front: hidden and shown behave as before', () async {
        inFront = false;
        final p = godotPresence();
        addTearDown(p.dispose);
        p.hidden();
        expect(p.away.value, isTrue);
        expect(host.gameHost.hostAways, [30]);

        clockMs = 31000;
        await p.shown();
        expect(host.resumes, 1);
        expect(abandoned, 1);
        expect(host.gameHost.hostAways, [30, null]);
      });

      test('a hide during Godot, then Godot leaves, does not abandon on show', () async {
        final p = godotPresence();
        addTearDown(p.dispose);
        p.hidden();
        clockMs = 60000;
        inFront = false;
        await p.shown();
        expect(abandoned, 0);
        expect(host.resumes, 0);
        expect(p.away.value, isFalse);

        // A real hide afterwards starts a fresh grace period.
        clockMs = 70000;
        p.hidden();
        expect(p.away.value, isTrue);
        clockMs = 80000;
        await p.shown();
        expect(abandoned, 0, reason: '10 s into a fresh period is inside the grace');
        expect(host.resumes, 1);
      });

      test('a real hide, then Godot comes to the front: shown ends the away without restart or abandon', () async {
        inFront = false;
        final p = godotPresence();
        addTearDown(p.dispose);
        p.hidden();
        clockMs = 60000;
        inFront = true;
        await p.shown();
        expect(p.away.value, isFalse);
        expect(abandoned, 0);
        expect(host.resumes, 0);
        expect(host.gameHost.hostAways, [30, null], reason: 'phones that were told away hear the host is back');
      });
    });

    test('dispose stops listening: later lifecycle reports do nothing', () async {
      final p = presence();
      p.dispose();
      p.hidden();
      expect(p.away.value, isFalse);
      clockMs = 60000;
      await p.shown();
      expect(host.resumes, 0);
      expect(abandoned, 0);
    });
  });

  testWidgets('a Pausable with the host away pauses the game without the menu', (tester) async {
    final away = ValueNotifier<bool>(false);
    addTearDown(away.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          hostServiceProvider.overrideWithValue(FakeHostService(sampleState())),
          hostAwayProvider.overrideWithValue(away),
        ],
        child: MaterialApp(home: Pausable(enabled: true, builder: (context, paused) => Text('paused: $paused'))),
      ),
    );
    expect(find.text('paused: false'), findsOneWidget);

    away.value = true;
    await tester.pump();
    expect(find.text('paused: true'), findsOneWidget);
    expect(find.byKey(const Key('pauseMenu')), findsNothing, reason: 'away opens no menu');

    away.value = false;
    await tester.pump();
    expect(find.text('paused: false'), findsOneWidget);
  });
}
