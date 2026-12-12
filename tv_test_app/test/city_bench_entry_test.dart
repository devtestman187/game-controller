import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:tvtest/src/ui/home/home_screen.dart';

import 'support/pump_app.dart';

void main() {
  // The CITY_BENCH define (cityBenchEnabled) swaps the app's home for the map
  // benchmark. A test run has no --dart-define, so only the default is pinned
  // here: this test passes both before and after the entry was added. The
  // CITY_BENCH=true case cannot run in a test, since the const is fixed at
  // compile time; it is checked by a CITY_BENCH debug build on a device.
  testWidgets('without CITY_BENCH the app still opens on the home screen', (tester) async {
    expect(cityBenchEnabled, isFalse, reason: 'a test run has no --dart-define');
    await pumpApp(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(CityBenchScene), findsNothing);
  });
}
