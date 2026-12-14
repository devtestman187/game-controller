import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toy_look/toy_look.dart';

/// Mounts [child] under a look with the [effects] setting and a MediaQuery
/// with the [reduceMotion] (calm) setting.
Widget _app({required Widget child, bool effects = true, bool reduceMotion = false}) => ToyLookScope(
  look: ToyLook.build(palette: ToyPalette.sunny, tv: false, effects: effects),
  child: MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: Directionality(textDirection: TextDirection.ltr, child: child),
  ),
);

void main() {
  testWidgets('a ToyBoardTime day scope reads as day', (tester) async {
    ToyTime? seenOf;
    ToyTime? seenMaybe;
    await tester.pumpWidget(
      ToyBoardTime(
        time: ToyTime.day,
        child: Builder(
          builder: (context) {
            seenOf = ToyBoardTime.of(context);
            seenMaybe = ToyBoardTime.maybeOf(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(seenOf, ToyTime.day);
    expect(seenMaybe, ToyTime.day);
  });

  testWidgets('with no ToyBoardTime scope the board time is night and maybeOf is null', (tester) async {
    ToyTime? seenOf;
    ToyTime? seenMaybe;
    var ran = false;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          seenOf = ToyBoardTime.of(context);
          seenMaybe = ToyBoardTime.maybeOf(context);
          ran = true;
          return const SizedBox();
        },
      ),
    );
    expect(ran, isTrue);
    expect(seenOf, ToyTime.night);
    expect(seenMaybe, isNull);
  });

  testWidgets('toyLightTime returns t when motion and effects are on', (tester) async {
    double? got;
    await tester.pumpWidget(
      _app(
        child: Builder(
          builder: (context) {
            got = toyLightTime(context, 2.5);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(got, 2.5);
  });

  testWidgets('toyLightTime returns 0 under reduced motion and under effects off', (tester) async {
    double? calm;
    await tester.pumpWidget(
      _app(
        reduceMotion: true,
        child: Builder(
          builder: (context) {
            calm = toyLightTime(context, 2.5);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(calm, 0);

    double? effectsOff;
    await tester.pumpWidget(
      _app(
        effects: false,
        child: Builder(
          builder: (context) {
            effectsOff = toyLightTime(context, 2.5);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(effectsOff, 0);
  });

  testWidgets('toyLightTime with no ToyLookScope above returns t and does not throw', (tester) async {
    double? got;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(),
        child: Builder(
          builder: (context) {
            got = toyLightTime(context, 2.5);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(got, 2.5);
  });
}
