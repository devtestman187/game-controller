import 'package:flutter_test/flutter_test.dart';

/// S-display-here (docs/test/system-test-plan.md, startseq cases): the map lobby by touch on a Display here host
/// (`controls: false`). The steps are placeholders that slice 4 fills.
void main() {
  test(
    'S-display-here: with 0 players Start is disabled, then 2 phones join and Start works',
    () {},
    skip: 'startseq slice 4',
  );
  test('S-display-here: with City Rush off, Display here shows the night card', () {}, skip: 'startseq slice 4');
  test('S-display-here: with a running night, Display here shows that night\'s map', () {}, skip: 'startseq slice 4');
  test('S-display-here: the consent prompt is shown above the lobby on first host', () {}, skip: 'startseq slice 4');
}
