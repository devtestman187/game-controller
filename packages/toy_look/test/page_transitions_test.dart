import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toy_look/toy_look.dart';

final _look = ToyLook.build(palette: ToyPalette.sunny, tv: false);

/// The app both hosts run: the look above [MaterialApp], which takes the
/// theme made from it, so a page's transition comes from the theme. The
/// [platform] and [disableAnimations] switches are the two the transition
/// reads: the theme's platform and the media query's disable-animations flag.
Widget _app({TargetPlatform platform = TargetPlatform.android, bool disableAnimations = false}) => ToyStillSky(
  child: ToyLookScope(
    look: _look,
    child: MaterialApp(
      theme: toyTheme(_look).copyWith(platform: platform),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: disableAnimations),
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => Column(
            children: [
              const Text('first page'),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => Scaffold(
                      body: Column(
                        children: [
                          const Text('second page'),
                          TextButton(
                            onPressed: () => showDialog<void>(
                              context: context,
                              builder: (_) => const AlertDialog(title: Text('a dialog')),
                            ),
                            child: const Text('open dialog'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                child: const Text('push'),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);

/// How many toy backgrounds stand behind [text].
Finder _backgroundBehind(String text) => find.ancestor(of: find.text(text), matching: find.byType(ToyBackground));

/// The opacity of every fade above [text] (the page's own transitions).
Iterable<double> _opacityAbove(WidgetTester tester, String text) => tester
    .widgetList<FadeTransition>(find.ancestor(of: find.text(text), matching: find.byType(FadeTransition)))
    .map((fade) => fade.opacity.value);

/// The scale of every scale transition above [text].
Iterable<double> _scaleAbove(WidgetTester tester, String text) => tester
    .widgetList<ScaleTransition>(find.ancestor(of: find.text(text), matching: find.byType(ScaleTransition)))
    .map((scale) => scale.scale.value);

void main() {
  testWidgets('a page under a toyTheme has a toy background behind it, and a transparent scaffold', (tester) async {
    await tester.pumpWidget(_app());
    expect(_backgroundBehind('first page'), findsOneWidget);
    // The scaffold paints nothing of its own: the page's own background is
    // the sky, so a page sliding over another never shows the one below.
    expect(Theme.of(tester.element(find.text('first page'))).scaffoldBackgroundColor, Colors.transparent);
  });

  testWidgets('a pushed page carries its own toy background, through the transition', (tester) async {
    await tester.pumpWidget(_app());
    await tester.tap(find.text('push'));
    await tester.pump();
    // Half-way through the transition, the page already has its own sky behind it.
    await tester.pump(const Duration(milliseconds: 150));
    expect(_backgroundBehind('second page'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(_backgroundBehind('second page'), findsOneWidget);
  });

  testWidgets('android: the sky is never faded, only the page content', (tester) async {
    await tester.pumpWidget(_app());
    await tester.tap(find.text('push'));
    await tester.pump();
    // Half-way through the push: the page below is still there, painted under the new page.
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('first page'), findsOneWidget);
    // No fade is an ancestor of the new page's sky: the sky is drawn opaque at once.
    expect(find.ancestor(of: _backgroundBehind('second page'), matching: find.byType(FadeTransition)), findsNothing);
    // The page's own content does fade, partly transparent mid-push.
    final contentFades = tester
        .widgetList<FadeTransition>(find.ancestor(of: find.text('second page'), matching: find.byType(FadeTransition)))
        .map((fade) => fade.opacity.value);
    expect(contentFades.where((o) => o > 0 && o < 1), isNotEmpty);
  });

  testWidgets('android: a pushed page fades in with a slight scale, and settles fully shown', (tester) async {
    await tester.pumpWidget(_app());
    await tester.tap(find.text('push'));
    await tester.pump();
    // Half-way through the 300 ms push: partly transparent and a little small.
    await tester.pump(const Duration(milliseconds: 150));
    final midOpacity = _opacityAbove(tester, 'second page');
    expect(midOpacity.where((o) => o > 0 && o < 1), isNotEmpty);
    final midScale = _scaleAbove(tester, 'second page');
    expect(midScale.where((s) => s >= 0.96 && s < 1), isNotEmpty);

    await tester.pumpAndSettle();
    final opacity = _opacityAbove(tester, 'second page');
    expect(opacity, isNotEmpty);
    expect(opacity.every((o) => o == 1), isTrue);
    final scale = _scaleAbove(tester, 'second page');
    expect(scale, isNotEmpty);
    expect(scale.every((s) => s == 1), isTrue);
  });

  testWidgets('android with disable-animations: a pushed page has no fade and no scale from the look', (tester) async {
    await tester.pumpWidget(_app(disableAnimations: true));
    await tester.tap(find.text('push'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(_opacityAbove(tester, 'second page').every((o) => o == 1), isTrue);
    expect(_scaleAbove(tester, 'second page').every((s) => s == 1), isTrue);
    expect(_backgroundBehind('second page'), findsOneWidget);
  });

  testWidgets('ios: the push hands over to the Cupertino transition, with no fade or scale of the look', (
    tester,
  ) async {
    await tester.pumpWidget(_app(platform: TargetPlatform.iOS));
    await tester.tap(find.text('push'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.ancestor(of: find.text('second page'), matching: find.byType(CupertinoPageTransition)), findsOneWidget);
    expect(_opacityAbove(tester, 'second page').every((o) => o == 1), isTrue);
    expect(_scaleAbove(tester, 'second page').every((s) => s == 1), isTrue);
    expect(_backgroundBehind('second page'), findsOneWidget);
  });

  testWidgets('the theme uses the toy transition for android and iOS', (tester) async {
    final builders = toyTheme(_look).pageTransitionsTheme.builders;
    expect(builders[TargetPlatform.android], isA<ToyPageTransitionsBuilder>());
    expect(builders[TargetPlatform.iOS], isA<ToyPageTransitionsBuilder>());
  });

  testWidgets('a dialog has no toy background of its own', (tester) async {
    await tester.pumpWidget(_app());
    await tester.tap(find.text('push'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('open dialog'));
    await tester.pumpAndSettle();
    expect(find.text('a dialog'), findsOneWidget);
    expect(_backgroundBehind('a dialog'), findsNothing);
  });
}
