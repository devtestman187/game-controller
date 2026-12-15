import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'support/house_shots_decode.dart';

/// The host helper that rebuilds the house-shot PNGs from the BEGIN/END chunk lines of a device log. Expected bytes are
/// literals: "AQID" is base64 of [1, 2, 3], "BAUG" of [4, 5, 6], "Bw==" of [7].
void main() {
  test('chunks between BEGIN and END join into one file per name, log prefixes ignored', () {
    const log = '''
I/flutter ( 123): some other line
I/flutter ( 123): HOUSE SHOT name=day-off path=/x/day-off.png w=2 h=1
I/flutter ( 123): HOUSE SHOT BEGIN day-off
I/flutter ( 123): AQID
I/flutter ( 123): BAUG
I/flutter ( 123): HOUSE SHOT END day-off
I/flutter ( 123): HOUSE SHOT BEGIN night-on
AQID
Bw==
HOUSE SHOT END night-on
''';
    final shots = decodeHouseShots(log);
    expect(shots.keys, ['day-off', 'night-on']);
    expect(shots['day-off'], [1, 2, 3, 4, 5, 6]);
    expect(shots['night-on'], [1, 2, 3, 7]);
  });

  test('a shot with no END line is dropped, and no shots give an empty map', () {
    expect(decodeHouseShots('HOUSE SHOT BEGIN a\nAQID\n'), isEmpty);
    expect(decodeHouseShots('nothing here'), isEmpty);
  });

  test('writeHouseShots writes <name>.png files into the out folder', () {
    final dir = Directory.systemTemp.createTempSync('house_shots_decode_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final log = File('${dir.path}/run.log')
      ..writeAsStringSync('HOUSE SHOT BEGIN day-on\n${base64Encode([9, 8, 7])}\nHOUSE SHOT END day-on\n');
    final written = writeHouseShots(log.path, '${dir.path}/out');
    expect(written, ['${dir.path}/out/day-on.png']);
    expect(File(written.single).readAsBytesSync(), [9, 8, 7]);
  });
}
