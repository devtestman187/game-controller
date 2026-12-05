import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The fonts the look's screens draw with, which the test bundle has none of:
/// Fredoka and Nunito travel with `toy_look` (OFL, design D13), so they are
/// read from the package (M13 3b, as the phone app's `test_font.dart` does).
///
/// Text measured in the test's own font has a box for every letter, so it wraps
/// where a device's text doesn't and every fit comes out too tight. Icons keep
/// their box size in any font, so the fit needs no icon font. Call it from
/// `setUpAll`: the engine's font work needs the real event loop.
Future<void> loadLookFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  // The type names them with the package (ToyType), and that is the family the
  // bundle looks up: `packages/toy_look/Fredoka`.
  await _load('packages/toy_look/Fredoka', '../toy_look/fonts/fredoka', ['Fredoka-Variable.ttf']);
  await _load('packages/toy_look/Nunito', '../toy_look/fonts/nunito', ['Nunito-Variable.ttf']);
}

/// The icon font the Material icons draw with, from the Flutter SDK's cache, so a picture shows the icons and not
/// boxes. The SDK is found from FLUTTER_ROOT, from the folder the test runner sits in, or from `flutter` on the PATH.
/// A test that only measures does not need it. Call it from `setUpAll`.
Future<void> loadMaterialIcons() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final font = _materialIconsFile();
  if (font == null) throw StateError('The Material icon font was not found in the Flutter SDK');
  final loader = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(font.readAsBytesSync())));
  await loader.load();
}

/// The SDK's icon font file, or null when no candidate root has it.
File? _materialIconsFile() {
  // The file's name is lower case in the SDK cache on Windows and mixed case elsewhere.
  const folder = 'bin/cache/artifacts/material_fonts';
  final roots = <String>[
    ?Platform.environment['FLUTTER_ROOT'],
    // The test runner sits at `<root>/bin/cache/artifacts/engine/<platform>/`: every folder above it is a candidate.
    for (var dir = File(Platform.resolvedExecutable).parent; dir.parent.path != dir.path; dir = dir.parent) dir.path,
    // `flutter` on the PATH sits in `<root>/bin`.
    for (final dir in (Platform.environment['PATH'] ?? '').split(Platform.isWindows ? ';' : ':'))
      if (dir.isNotEmpty) '$dir/..',
  ];
  for (final root in roots) {
    for (final name in ['MaterialIcons-Regular.otf', 'materialicons-regular.otf']) {
      final file = File('$root/$folder/$name');
      if (file.existsSync()) return file;
    }
  }
  return null;
}

/// Registers [faces], kept in [dir], as the family [family].
Future<void> _load(String family, String dir, List<String> faces) async {
  final loader = FontLoader(family);
  for (final face in faces) {
    // `flutter test` runs in the package's folder.
    loader.addFont(Future.value(ByteData.sublistView(File('$dir/$face').readAsBytesSync())));
  }
  await loader.load();
}
