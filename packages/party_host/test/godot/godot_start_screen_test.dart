import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';

import '../systest/city_rig.dart';
import '../systest/systest_support.dart';

// The mounted map-home screen registers its Start tap for Godot and clears it when it goes (slice B, item 3).
void main() {
  systestWidgets('the mounted map-home screen registers Start and clears it on dispose', (tester) async {
    final rig = await CityRig.open(tester, mount: true);
    final registry = rig.container.read(godotStartRegistryProvider);
    expect(registry.isRegistered, isTrue, reason: 'the screen is up');
    await tester.pumpWidget(const SizedBox.shrink());
    expect(registry.isRegistered, isFalse, reason: 'the screen is gone');
  });
}
