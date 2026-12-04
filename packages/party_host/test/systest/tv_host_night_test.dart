import 'city_rig.dart';
import 'systest_support.dart';

void main() {
  for (final phones in [5, 8]) {
    systestWidgets(
      'a TV host plays a whole night with $phones remote phones and no local player',
      (tester) => playWholeNight(tester, phones),
    );
  }
}
