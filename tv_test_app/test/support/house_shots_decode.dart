/// Host helper for the house shots test (tv_test_app/integration_test/city_house_shots_emu_test.dart): rebuilds the PNGs
/// from the `HOUSE SHOT BEGIN <name>` / `HOUSE SHOT END <name>` chunk lines of a device log.
///
/// Run it with `dart run tv_test_app/test/support/house_shots_decode.dart LOG OUTDIR`.
library;

import 'dart:convert';
import 'dart:io';

final _begin = RegExp(r'HOUSE SHOT BEGIN (\S+)');
final _end = RegExp(r'HOUSE SHOT END (\S+)');
final _chunk = RegExp(r'^[A-Za-z0-9+/=]+$');

/// The PNG bytes by shot name found in [log]. Each chunk line is the last whitespace-separated word of the line, so a
/// logcat prefix is ignored. A shot with no END line (a cut log) is left out.
Map<String, List<int>> decodeHouseShots(String log) {
  final shots = <String, List<int>>{};
  String? open;
  final text = StringBuffer();
  for (final line in const LineSplitter().convert(log)) {
    final begin = _begin.firstMatch(line);
    if (begin != null) {
      open = begin.group(1);
      text.clear();
      continue;
    }
    final end = _end.firstMatch(line);
    if (end != null) {
      if (open == end.group(1)) shots[open!] = base64Decode(text.toString());
      open = null;
      continue;
    }
    if (open == null) continue;
    final words = line.trim().split(RegExp(r'\s+'));
    if (words.isNotEmpty && _chunk.hasMatch(words.last)) text.write(words.last);
  }
  return shots;
}

/// Writes `<name>.png` into [outDir] for every shot in the log file at [logPath]; returns the paths written.
List<String> writeHouseShots(String logPath, String outDir) {
  final shots = decodeHouseShots(File(logPath).readAsStringSync());
  Directory(outDir).createSync(recursive: true);
  return [
    for (final entry in shots.entries)
      (File('$outDir/${entry.key}.png')..writeAsBytesSync(entry.value)).path,
  ];
}

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln('usage: dart run tv_test_app/test/support/house_shots_decode.dart <log> <outdir>');
    exitCode = 64;
    return;
  }
  final written = writeHouseShots(args[0], args[1]);
  for (final path in written) {
    stdout.writeln(path);
  }
  if (written.isEmpty) {
    stderr.writeln('no complete HOUSE SHOT blocks found');
    exitCode = 1;
  }
}
