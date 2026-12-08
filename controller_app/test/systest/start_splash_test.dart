import 'package:flutter_test/flutter_test.dart';

/// S-start-splash (docs/test/system-test-plan.md, startseq cases): the title beat on the phone's cold start. The
/// steps are placeholders that slice 3 (splash wiring) fills.
void main() {
  test(
    'S-start-splash: cold launch, not paired: the title shows at least 0.8 s, then Home with its buttons',
    () {},
    skip: 'startseq slice 3',
  );
  test(
    'S-start-splash: paired: the title, then the pad, then the consent prompt is visible',
    () {},
    skip: 'startseq slice 3',
  );
  test('S-start-splash: a tap skips the beat', () {}, skip: 'startseq slice 3');
  test('S-start-splash: reduced motion gives the still frame', () {}, skip: 'startseq slice 3');
}
