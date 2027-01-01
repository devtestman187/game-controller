import 'dart:convert';
import 'dart:io';

/// The new game's answers file. The game alone writes it (newgame/scripts/stats/sharing_file.gd); the app reads it
/// as the game does: nothing unclear is a yes.
const sharingFile = 'data_sharing.json';

const _version = 1;
const _maxBytes = 65536;

/// What the file in [folder] says about crash reports: true for a yes, null when the player was not asked in the new
/// game (no file, or no crash answer in it), and false for a no or for anything unclear. A second file is the newer save
/// and wins; one that is not a whole save may hold a no that cannot be read, so then nothing counts.
bool? crashSaid(Directory folder) {
  final path = '${folder.path}/$sharingFile';
  var newest = '$path.new';
  if (!_isThere(newest)) newest = path;
  if (!_isThere(newest)) return null;
  final held = _held(File(newest));
  if (held == null) return false;
  return switch (held['crash']) {
    null || '' => null,
    final answer => answer == 'yes',
  };
}

bool _isThere(String path) => FileSystemEntity.typeSync(path) != FileSystemEntityType.notFound;

/// A whole save of this version, or null. The game writes plain ASCII in one line; anything else is damage.
Map<String, Object?>? _held(File file) {
  try {
    final bytes = file.readAsBytesSync();
    if (bytes.length > _maxBytes || bytes.any((byte) => byte < 32 || byte > 126)) return null;
    final held = jsonDecode(ascii.decode(bytes));
    return held is Map<String, Object?> && held['version'] == _version ? held : null;
  } on FileSystemException {
    return null;
  } on FormatException {
    return null;
  }
}
