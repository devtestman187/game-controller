import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/ui/city_face.dart';
import 'package:party_host/src/ui/city_sentence.dart';
import 'package:party_host/src/ui/map_shop/map_shop_body.dart';

import '../support/all_looks.dart';
import '../support/toy_fonts.dart';

// The top-left pill on the host's map: "Sam · After game 4 of 5" with the name as the player's face. The words are written
// out here (the pill's text as it was), and the name is found by its face's semantics label.

const _pillKey = Key('namePill');
const _words = ' · After game 4 of 5';

void main() {
  setUpAll(loadLookFonts);
  setUpAll(loadMaterialIcons);

  testWidgets('the pill shows the name as a face and the words after it as text', (tester) async {
    await pumpHostLook(
      tester,
      HostLook.menu,
      screen: const Center(
        child: NamePill(parts: [SentencePart.face(SentenceName('Sam', 0)), SentencePart.words(_words)]),
      ),
    );
    await tester.pump();
    final pill = find.byKey(_pillKey);
    expect(find.descendant(of: pill, matching: find.bySemanticsLabel('Sam')), findsOneWidget);
    expect(find.descendant(of: pill, matching: find.byType(CityFace)), findsOneWidget);
    expect(
      find.descendant(
        of: pill,
        matching: find.byWidgetPredicate((w) => w is RichText && w.text.toPlainText().contains(_words)),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a name with no seat stays words in the pill', (tester) async {
    await pumpHostLook(
      tester,
      HostLook.menu,
      screen: const Center(
        child: NamePill(parts: [SentencePart.face(SentenceName('Sam', null)), SentencePart.words(_words)]),
      ),
    );
    await tester.pump();
    expect(find.descendant(of: find.byKey(_pillKey), matching: find.byType(CityFace)), findsNothing);
  });
}
