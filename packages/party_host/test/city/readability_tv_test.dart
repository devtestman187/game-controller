import '../support/readability_scenes.dart';

/// The City Rush readability test at the TV sizes, 1280x800 and 1920x1080 (the phone sizes are in readability_test.dart).
/// The scenes, the rows and the table live in test/support/readability_scenes.dart; the known failures in
/// test/support/readability_known.dart. The table goes to build/readability/table-tv.md.
void main() {
  registerReadabilityScenes(group: 'tv', sizes: readabilityTvSizes);
}
