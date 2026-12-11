import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/ui/city_face.dart';
import 'package:party_host/src/ui/city_sentence.dart';
import 'package:party_host/src/ui/stop_reveal_map.dart';

import '../support/all_looks.dart';

// The shared sentence of parts (M8b): words as text, each name as that player's face inline, the words unchanged. The
// literals are the sentences as the host showed them before ("Ann passes Bo!", "Road crew! Ann built a tile").

const _ann = SentenceName('Ann', 0);
const _bo = SentenceName('Bo', 1);

/// The words of the text under [of], with each face left out.
String _words(WidgetTester tester, Finder of) {
  final text = tester.widget<Text>(find.descendant(of: of, matching: find.byType(Text)));
  return text.textSpan!.toPlainText(includePlaceholders: false);
}

void main() {
  test('a sentence with two names is cut into words and faces at the names, in order', () {
    final parts = sentenceParts([_ann, _bo], (n) => '${n[0]} passes ${n[1]}!');
    expect(parts, const [
      SentencePart.face(_ann),
      SentencePart.words(' passes '),
      SentencePart.face(_bo),
      SentencePart.words('!'),
    ]);
  });

  test('a sentence with one name keeps the words before and after it', () {
    final parts = sentenceParts([_ann], (n) => 'Road crew! ${n[0]} built a tile');
    expect(parts, const [
      SentencePart.words('Road crew! '),
      SentencePart.face(_ann),
      SentencePart.words(' built a tile'),
    ]);
  });

  test('a sentence with no name is one run of words', () {
    expect(sentenceParts(const [], (_) => 'No gate'), const [SentencePart.words('No gate')]);
  });

  testWidgets('the sentence draws no name as text: the words and a face per name, the faces at least the floor', (
    tester,
  ) async {
    await pumpHostLook(
      tester,
      HostLook.tv,
      size: const Size(1920, 1080),
      screen: Center(
        child: CitySentence(
          key: const Key('probeSentence'),
          parts: sentenceParts([_ann, _bo], (n) => '${n[0]} passes ${n[1]}!'),
          style: const TextStyle(fontSize: 40),
        ),
      ),
    );
    final box = find.byKey(const Key('probeSentence'));
    expect(_words(tester, find.byKey(const Key('probeSentence')).first), ' passes !');
    expect(find.descendant(of: box, matching: find.text('Ann')), findsNothing);
    final faces = tester.widgetList<CityFace>(find.descendant(of: box, matching: find.byType(CityFace))).toList();
    expect(faces.map((f) => f.name), ['Ann', 'Bo']);
    for (final face in faces) {
      final side = tester.getSize(find.byWidget(face)).width;
      expect(side, greaterThanOrEqualTo(43.2), reason: '4% of a 1080 px high screen');
    }
  });

  testWidgets('a name with no seat stays as words, so the sentence reads the same', (tester) async {
    await pumpHostLook(
      tester,
      HostLook.menu,
      screen: const Center(
        child: CitySentence(
          key: Key('probeSentence'),
          parts: [SentencePart.face(SentenceName('Ann', null)), SentencePart.words(' passes Bo!')],
          style: TextStyle(fontSize: 20),
        ),
      ),
    );
    expect(find.text('Ann passes Bo!'), findsOneWidget);
    expect(find.byType(CityFace), findsNothing);
  });

  testWidgets('the overtake callout names both players by face, with the words around them as before', (tester) async {
    await pumpHostLook(
      tester,
      HostLook.tv,
      size: const Size(1920, 1080),
      screen: Center(
        child: OvertakeCallout(
          parts: sentenceParts([_ann, _bo], (n) => '${n[0]} passes ${n[1]}!'),
          dotColor: Colors.red,
        ),
      ),
    );
    final box = find.byKey(const Key('stopOvertake'));
    expect(_words(tester, box), ' passes !');
    expect(find.descendant(of: box, matching: find.byType(CityFace)), findsNWidgets(2));
    expect(find.descendant(of: box, matching: find.text('Ann')), findsNothing);
    final names = tester.widgetList<CityFace>(find.descendant(of: box, matching: find.byType(CityFace)));
    expect(names.map((f) => f.name), ['Ann', 'Bo']);
  });
}
