import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The hard limit of docs/coding-guidelines.md section 3, for the Swift files: no Dart tool counts them.
void main() {
  test('no Swift file under ios/Sources is over 400 lines', () {
    final sources = Directory('ios/Sources')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.swift'))
        .toList();
    expect(sources, isNotEmpty);
    final over = <String>[
      for (final file in sources)
        if (file.readAsLinesSync().length > 400) '${file.path}: ${file.readAsLinesSync().length}',
    ];
    expect(over, isEmpty);
  });
}
