import '../support/readability_scenes.dart';

/// The City Rush readability test at the phone sizes, 640x360 and 844x390 (the TV sizes are in readability_tv_test.dart).
/// The scenes, the rows and the table live in test/support/readability_scenes.dart; the known failures in
/// test/support/readability_known.dart. The table goes to build/readability/table-phone.md.
void main() {
  registerReadabilityScenes(group: 'phone', sizes: readabilityPhoneSizes);
}
