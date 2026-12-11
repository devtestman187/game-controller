import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/ui/city_face.dart';
import 'package:party_host/src/ui/map_tap_card_view.dart';
import 'package:toy_look/toy_look.dart';

/// The map tap card in a host-sized frame, with its look in scope.
Widget _card(TapCardLines lines) => MaterialApp(
  home: Scaffold(
    body: ToyLookScope(
      look: ToyLook.build(palette: ToyPalette.sunny, tv: false),
      child: Center(
        child: TapCardView(lines: lines, side: TapSide.above, along: 100, onClose: () {}),
      ),
    ),
  ),
);

void main() {
  testWidgets('a token card shows its player as a face, found by the name on its semantics label', (tester) async {
    await tester.pumpWidget(
      _card(
        const TapCardLines.token(
          name: 'Ana',
          face: (seat: 2, name: 'Ana'),
          standing: '2nd, 4 to go',
          bolts: '3 Bolts',
          dot: null,
        ),
      ),
    );

    expect(find.bySemanticsLabel('Ana'), findsOneWidget, reason: 'the face keeps the name for screen readers');
    expect(find.text('Ana'), findsNothing, reason: 'the name is not drawn as text');
    expect(tester.widget<CityFace>(find.byType(CityFace)).seat, 2);
    expect(find.text('2nd, 4 to go'), findsOneWidget, reason: 'every other word stays');
    expect(find.text('3 Bolts'), findsOneWidget);
  });

  testWidgets('a token card for the player themself keeps the word "You" and draws no face', (tester) async {
    await tester.pumpWidget(
      _card(const TapCardLines.token(name: 'You', standing: '1st, 0 to go', bolts: '0 Bolts', dot: null)),
    );

    expect(find.text('You'), findsOneWidget);
    expect(find.byType(CityFace), findsNothing);
  });

  testWidgets('a gate card puts the owner as a face inside the title and the body, and keeps the words around it', (
    tester,
  ) async {
    await tester.pumpWidget(
      _card(
        const TapCardLines.gate(
          title: "Bridge on Sam's road",
          body: 'Sam pays 3 Bolts to open it. No new tile.',
          titleFace: (seat: 3, name: 'Sam'),
          titleAround: (before: 'Bridge on ', after: "'s road"),
          bodyFace: (seat: 3, name: 'Sam'),
          bodyAround: (before: '', after: ' pays 3 Bolts to open it. No new tile.'),
        ),
      ),
    );

    expect(find.bySemanticsLabel('Sam'), findsNWidgets(2), reason: 'one face in the title and one in the body');
    expect(find.byType(CityFace), findsNWidgets(2));
    expect(find.textContaining('Bridge on'), findsOneWidget, reason: 'the kind word stays');
    expect(find.textContaining("'s road"), findsOneWidget);
    expect(find.textContaining('pays 3 Bolts to open it. No new tile.'), findsOneWidget);
    expect(find.textContaining('Sam'), findsNothing, reason: 'the name is not drawn as text');
  });

  testWidgets('a gate card with no owner face (the player\'s own road) is the plain sentence', (tester) async {
    await tester.pumpWidget(
      _card(const TapCardLines.gate(title: 'Bridge on your road', body: 'You pay 3 Bolts to open it. No new tile.')),
    );

    expect(find.byType(CityFace), findsNothing);
    expect(find.text('Bridge on your road'), findsOneWidget);
    expect(find.text('You pay 3 Bolts to open it. No new tile.'), findsOneWidget);
  });
}
