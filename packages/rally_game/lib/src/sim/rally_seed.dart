/// A stable 32-bit FNV-1a hash over the UTF-16 code units of [text].
///
/// Unlike String.hashCode it gives the same number on every run and platform.
int rallyHash(String text) {
  var h = 0x811c9dc5;
  for (final unit in text.codeUnits) {
    h ^= unit;
    h = (h * 0x01000193) & 0xffffffff;
  }
  return h;
}
