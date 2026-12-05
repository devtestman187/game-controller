import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/testing.dart';
import 'package:protocol/protocol.dart';
import 'package:puzzle_game/puzzle_game.dart';

import '../support/host_harness.dart' show harnessNow, testPuzzles;
import 'systest_support.dart';

/// The join screen over real WebSocket phones: a phone that drops while the sides are being picked keeps its side,
/// shows as away, and is back on the same side; Start is not held up by it and the match begins with it in. The
/// join_screen_test cases do the same with the fake host's `setAway`.

/// The host service the join screen reads its share-view flag and pairing code from; the game host itself is the
/// system test's real one.
final class _ServiceOverHost implements HostService {
  _ServiceOverHost(this.gameHost, {required this.shareView});

  @override
  final GameHost gameHost;

  @override
  bool shareView;

  @override
  HostViewState get state => sampleState();

  @override
  Stream<HostViewState> get changes => const Stream.empty();

  @override
  Stream<AwayEnded> get awayEnded => const Stream.empty();

  @override
  Stream<String> get gameSounds => const Stream.empty();

  @override
  final StatsService stats = FakeStats();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// A host shape the join screen is tried on.
typedef _Variant = ({String name, bool local});

const _variants = <_Variant>[(name: 'TV host', local: false), (name: 'phone host', local: true)];

const _choice = PuzzleChoice(level: Level.easy, puzzleId: 'house');

/// The 960x540 frame the join screen is drawn in.
const _frame = Size(960, 540);

/// What the join screen is open on: the system test, the phones and, on a phone host, its own player.
typedef _Join = ({Systest t, SystestPhone p1, SystestPhone p2, String? localId});

Future<_Join> _openJoin(WidgetTester tester, {required bool local}) async {
  final sounds = FakeSoundPlayer();
  late final Systest t;
  String? localId;
  t = await openSystest(
    tester,
    webSocket: true,
    overrides: [
      hostServiceProvider.overrideWith((ref) => _ServiceOverHost(t.host, shareView: local)),
      puzzleLibraryProvider.overrideWith((ref) => testPuzzles()),
      soundPlayerProvider.overrideWithValue(sounds),
      screenAwakeProvider.overrideWithValue(FakeScreenAwake()),
      lookClockProvider.overrideWithValue(() => harnessNow),
      ownPlayerIdProvider.overrideWith((ref) => localId),
    ],
  );
  if (local) localId = t.host.addLocalPlayer(nickname: 'Keys').id;
  final p1 = await t.addPhone('phone-1');
  final p2 = await t.addPhone('phone-2');
  tester.view.physicalSize = _frame;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: t.container,
      child: ToyStillSky(child: _JoinApp()),
    ),
  );
  await tester.pump(const Duration(milliseconds: 500));
  expect(find.byType(JoinScreen), findsOneWidget);
  return (t: t, p1: p1, p2: p2, localId: localId);
}

class _JoinApp extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ref.watch(toyLookProvider);
    return ToyLookScope(
      look: look,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: toyTheme(look),
        builder: (context, child) => HostFocusScope(child: ControllerMenus(child: child!)),
        home: const JoinScreen(choice: _choice),
      ),
    );
  }
}

/// [phone] presses [button] and lets go; the host sees each state before the next step, and the screen's own tick
/// (every 16 ms) reads it.
Future<void> _press(_Join join, SystestPhone phone, GamepadButton button, ControllerButton sent) async {
  bool held() => join.t.host.gamepad(phone.id).pressed(button);
  phone.client.sendInput({sent});
  await join.t.until(held);
  await join.t.elapse(const Duration(milliseconds: 100));
  phone.client.sendInput({});
  await join.t.until(() => !held());
  await join.t.elapse(const Duration(milliseconds: 100));
}

/// Drops [phone] and waits until the host lists it away and the screen has heard it.
Future<void> _drop(_Join join, SystestPhone phone) async {
  phone.client.disconnect();
  await join.t.until(() => join.t.host.players.any((p) => p.id == phone.id && p.away));
  await join.t.elapse(const Duration(milliseconds: 300));
}

/// A system test whose join screen is taken off the tree at its end, before the system test lets go of the host's
/// providers (the screen's timers read them on the next pump).
void _joinTest(String description, Future<void> Function(WidgetTester tester) body) {
  systestWidgets(description, (tester) async {
    try {
      await body(tester);
    } finally {
      await tester.pumpWidget(const SizedBox());
    }
  });
}

/// The text of [phone]'s row, from the row's number: the names are cut short on the screen, so the number is the
/// stable part.
Finder _row(_Join join, SystestPhone phone) {
  final number = join.t.host.players.singleWhere((p) => p.id == phone.id).number;
  return find.textContaining('P$number ');
}

/// The side panel ('left' or 'right') that holds [phone]'s row, or null when it is on neither.
String? _sideOf(_Join join, SystestPhone phone) {
  for (final side in ['left', 'right']) {
    if (find.descendant(of: find.byKey(Key('side-$side')), matching: _row(join, phone)).evaluate().isNotEmpty) {
      return side;
    }
  }
  return null;
}

PuzzleSide _puzzleSide(String side) => side == 'left' ? PuzzleSide.left : PuzzleSide.right;

void main() {
  for (final variant in _variants) {
    _joinTest(
      '${variant.name}: a phone that drops on the join screen keeps its side, shows as away and is back on it, and '
      'the match begins with it in',
      (tester) async {
        final join = await _openJoin(tester, local: variant.local);
        final (:t, :p1, :p2, :localId) = join;
        await _press(join, p1, GamepadButton.a, ControllerButton.a);
        await _press(join, p2, GamepadButton.a, ControllerButton.a);
        final side = _sideOf(join, p1);
        expect(side, isNotNull, reason: 'A put the phone on a side');
        final other = _sideOf(join, p2);
        expect(other, isNotNull);
        expect(find.textContaining('is away'), findsNothing);

        await _drop(join, p1);
        expect(_sideOf(join, p1), side, reason: 'the side is held while it is away');
        expect(find.textContaining('is away'), findsOneWidget, reason: 'the row says it is away');
        final dimmed = tester.widgetList<Opacity>(
          find.ancestor(of: find.textContaining('is away'), matching: find.byType(Opacity)),
        );
        expect(dimmed.any((row) => row.opacity < 1), isTrue, reason: 'the away row is dimmed');

        await t.rejoin(p1);
        await t.elapse(const Duration(milliseconds: 300));
        expect(find.textContaining('is away'), findsNothing, reason: 'the away line is gone');
        expect(_sideOf(join, p1), side, reason: 'back on the same side');
        expect(_sideOf(join, p2), other, reason: 'the other phone did not move');

        await _press(join, p1, GamepadButton.start, ControllerButton.start);
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(PuzzleScreen), findsOneWidget, reason: 'Start began the match');
        final teams = tester.widget<PuzzleScreen>(find.byType(PuzzleScreen)).teams;
        expect(teams['phone-1'], _puzzleSide(side!), reason: 'the returned phone is in, on its own side');
        expect(teams['phone-2'], _puzzleSide(other!));
        if (localId != null) expect(teams, contains(localId), reason: 'the phone host plays too');
        expect(tester.takeException(), isNull);
      },
    );

    _joinTest('${variant.name}: Start is not held up while a phone is away: the match begins with its side held', (
      tester,
    ) async {
      final join = await _openJoin(tester, local: variant.local);
      final (:t, :p1, :p2, :localId) = join;
      await _press(join, p1, GamepadButton.a, ControllerButton.a);
      await _press(join, p2, GamepadButton.a, ControllerButton.a);
      final side = _sideOf(join, p1);
      final other = _sideOf(join, p2);
      expect(side, isNotNull);
      expect(other, isNotNull);

      await _drop(join, p1);
      expect(find.textContaining('is away'), findsOneWidget);
      await _press(join, p2, GamepadButton.start, ControllerButton.start);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(PuzzleScreen), findsOneWidget, reason: 'an away phone does not block Start');
      final teams = tester.widget<PuzzleScreen>(find.byType(PuzzleScreen)).teams;
      expect(teams['phone-1'], _puzzleSide(side!), reason: 'the away phone is still in, on its side');
      expect(teams['phone-2'], _puzzleSide(other!));
      if (localId != null) expect(teams, contains(localId));
      expect(t.host.players.singleWhere((p) => p.id == 'phone-1').away, isTrue, reason: 'it is still away');
      expect(tester.takeException(), isNull);
    });
  }
}
