import 'package:flutter_test/flutter_test.dart';

/// S-play-here-night (docs/test/system-test-plan.md, startseq cases): Play here on a TV host opens the map lobby.
/// The steps are placeholders that slice 4 (the map lobby) fills.
void main() {
  test(
    'S-play-here-night: Play here with City Rush saved opens the lobby and 3 joining players appear',
    () {},
    skip: 'startseq slice 4',
  );
  test(
    'S-play-here-night: the Settings round trip keeps the session, the code and the players',
    () {},
    skip: 'startseq slice 4',
  );
  test(
    'S-play-here-night: Start night, then the vote, the opening, Skip, then the first stop',
    () {},
    skip: 'startseq slice 4',
  );
  test('S-play-here-night: with City Rush off, Play here shows the night card', () {}, skip: 'startseq slice 4');
  test('S-play-here-night: with a running night, Play here shows that night\'s map', () {}, skip: 'startseq slice 4');
  test('S-play-here-night: 2 host taps from Home reach the opening', () {}, skip: 'startseq slice 4');
}
