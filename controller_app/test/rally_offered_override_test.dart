import 'dart:io';

import 'package:controller/src/host/host_overrides.dart';
import 'package:controller/src/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;

import 'support/host_app.dart';

/// A container with the phone host's overrides on a device that is a tablet or not.
ProviderContainer _container({required bool tablet}) {
  final dir = Directory.systemTemp.createTempSync('thumb-party-rally-offered-');
  addTearDown(() => dir.deleteSync(recursive: true));
  final container = ProviderContainer(
    overrides: [
      ...phoneHostOverrides(directories: TempHostDirectories(dir)),
      isTabletProvider.overrideWithValue(tablet),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a tablet host offers Wind-Up Rally in a night', () {
    expect(_container(tablet: true).read(party.rallyOfferedProvider), isTrue);
  });

  test('a phone host does not offer Wind-Up Rally in a night', () {
    expect(_container(tablet: false).read(party.rallyOfferedProvider), isFalse);
  });
}
