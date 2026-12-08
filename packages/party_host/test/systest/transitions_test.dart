import 'package:flutter_test/flutter_test.dart';

/// S-transitions (docs/test/system-test-plan.md, startseq cases): the stripe wipe between main screens and the title
/// card. The steps are placeholders that slice 5 fills.
void main() {
  test('S-transitions: a wipe between main screens takes 0.5 s', () {}, skip: 'startseq slice 5');
  test('S-transitions: under reduced motion the wipe is a cut', () {}, skip: 'startseq slice 5');
  test('S-transitions: the title card shows at today\'s timing with no Ready gate', () {}, skip: 'startseq slice 5');
}
