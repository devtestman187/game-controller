import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toy_look/toy_look.dart';

final _look = ToyLook.build(palette: ToyPalette.sunny, tv: false);

final _stripes = find.byKey(const Key('toyWipeStripes'));

/// A home page with a button that pushes a [ToyWipeRoute] to a page reading NEXT.
Widget _app({bool disableAnimations = false}) => ToyStillSky(
  child: ToyLookScope(
    look: _look,
    child: MaterialApp(
      theme: toyTheme(_look),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: disableAnimations),
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(ToyWipeRoute<void>(builder: (_) => const Text('NEXT'))),
            child: const Text('push'),
          ),
        ),
      ),
    ),
  ),
);

Future<void> _push(WidgetTester tester, {bool disableAnimations = false}) async {
  await tester.pumpWidget(_app(disableAnimations: disableAnimations));
  await tester.tap(find.text('push'));
  await tester.pump();
}

void main() {
  testWidgets('at 0.12 s the stripes cover the old page and NEXT is not shown yet', (tester) async {
    await _push(tester);
    await tester.pump(const Duration(milliseconds: 120));
    expect(_stripes, findsOneWidget);
    expect(find.text('NEXT'), findsNothing);
  });

  testWidgets('at 0.37 s the stripes are retreating and NEXT is shown', (tester) async {
    await _push(tester);
    await tester.pump(const Duration(milliseconds: 370));
    expect(_stripes, findsOneWidget);
    expect(find.text('NEXT'), findsOneWidget);
  });

  testWidgets('after 0.5 s the route settles with NEXT shown and no stripes', (tester) async {
    await _push(tester);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pumpAndSettle();
    expect(find.text('NEXT'), findsOneWidget);
    expect(_stripes, findsNothing);
  });

  testWidgets('the swap happens at 0.25 s: hidden at 0.24 s, shown at 0.26 s', (tester) async {
    await _push(tester);
    await tester.pump(const Duration(milliseconds: 240));
    expect(find.text('NEXT'), findsNothing);
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.text('NEXT'), findsOneWidget);
  });

  testWidgets('once settled the wiped page stands on exactly one ToyBackground of its own', (tester) async {
    await _push(tester);
    await tester.pumpAndSettle();
    expect(find.ancestor(of: find.text('NEXT'), matching: find.byType(ToyBackground)), findsOneWidget);
  });

  testWidgets('with disable-animations the wiped page also stands on exactly one ToyBackground', (tester) async {
    await _push(tester, disableAnimations: true);
    await tester.pumpAndSettle();
    expect(find.ancestor(of: find.text('NEXT'), matching: find.byType(ToyBackground)), findsOneWidget);
  });

  testWidgets('with disable-animations the page is a plain cut with no stripes', (tester) async {
    await _push(tester, disableAnimations: true);
    await tester.pump();
    expect(find.text('NEXT'), findsOneWidget);
    expect(_stripes, findsNothing);
  });
}
