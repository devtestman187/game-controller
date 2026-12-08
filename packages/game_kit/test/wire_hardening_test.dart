import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart';
import 'package:protocol/protocol.dart';

import 'support/fake_view.dart';

/// A viewer that reads `x` with a hard cast, the way a careless decoder would: a
/// wrong-typed field throws a TypeError, not a FormatException.
final class _CastingViewer implements GameViewer {
  const _CastingViewer();

  @override
  GameSnapshot decode(Map<String, Object?> json) => DotSnapshot((json['x'] as int).toDouble());

  @override
  Widget build(BuildContext context, GameSnapshot snapshot, ViewContext view) =>
      DotDraw(snapshot: snapshot as DotSnapshot, view: view);
}

final class _CastingModule implements GameModule {
  const _CastingModule();

  @override
  String get id => 'dot';

  @override
  int get snapshotVersion => DotSnapshot.version;

  @override
  GameViewer createViewer(Map<String, Object?> setup) => const _CastingViewer();
}

ViewFrame _frame(int n, int atMs, Object? x) =>
    ViewFrame(FrameMessage(n: n, atMs: atMs, snapshot: {'v': DotSnapshot.version, 'x': x}), atMs);

void main() {
  group('the schema validator', () {
    test('a reference to a place the schema does not have is a FormatException', () {
      expect(
        () => JsonSchema({r'$ref': '#/defs/missing'}).issues(1, root: 'the level'),
        throwsA(isA<FormatException>()),
      );
    });

    test('a reference through a value that is not an object is a FormatException', () {
      expect(
        () => JsonSchema({r'$ref': '#/title/deeper', 'title': 'text'}).issues(1, root: 'the level'),
        throwsA(isA<FormatException>()),
      );
    });

    test('a reference that ends on something other than an object is a FormatException', () {
      expect(
        () => JsonSchema({r'$ref': '#/title', 'title': 'text'}).issues(1, root: 'the level'),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('the frame view receive path', () {
    late StreamController<ViewEvent> events;
    late List<String> logged;
    late DebugPrintCallback oldPrint;

    setUp(() {
      events = StreamController<ViewEvent>.broadcast();
      logged = [];
      oldPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) => logged.add(message ?? '');
    });

    tearDown(() {
      debugPrint = oldPrint;
      return events.close();
    });

    Future<void> mount(WidgetTester tester, List<double> drawnXs, {Stream<ViewEvent>? stream}) => tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: FrameView(
          views: stream ?? events.stream,
          registry: GameRegistry([const _CastingModule()]),
          stats: ViewerStats(hz: 60),
          nowMs: () => 1000,
          pxPerMm: 6,
          onDrawn: (snapshot) => drawnXs.add((snapshot as DotSnapshot).x),
        ),
      ),
    );

    Future<void> send(WidgetTester tester, ViewEvent event) async {
      events.add(event);
      await tester.pump();
      await tester.pump();
    }

    const start = ViewStarted(
      ViewStartMessage(game: 'dot', snapshotVersion: DotSnapshot.version, setup: {'start': 0}, hz: 60),
    );

    testWidgets('a frame the viewer cannot cast is dropped and logged by error type only; the next one is drawn', (
      tester,
    ) async {
      final drawnXs = <double>[];
      await mount(tester, drawnXs);
      await send(tester, start);

      await send(tester, _frame(0, 1000, 'secret-contents'));
      expect(tester.takeException(), isNull);
      expect(drawnXs, isEmpty);
      expect(logged, hasLength(1));
      expect(logged.single, contains('TypeError'));
      expect(logged.single, isNot(contains('secret-contents')));

      await send(tester, _frame(1, 1016, 7));
      expect(tester.takeException(), isNull);
      expect(drawnXs, [7.0]);

      await tester.pumpWidget(const SizedBox.shrink());
      debugPrint = oldPrint;
    });

    testWidgets('an error event on the stream does not end the subscription', (tester) async {
      final drawnXs = <double>[];
      await mount(tester, drawnXs);
      await send(tester, start);

      events.addError(StateError('broken'));
      await tester.pump();
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(logged.where((l) => l.contains('StateError')), hasLength(1));
      expect(logged.join(), isNot(contains('broken')));

      await send(tester, _frame(0, 1000, 3));
      expect(drawnXs, [3.0], reason: 'the view still hears the stream after the error');

      await tester.pumpWidget(const SizedBox.shrink());
      debugPrint = oldPrint;
    });
  });
}
