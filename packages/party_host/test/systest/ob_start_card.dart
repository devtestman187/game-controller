import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:protocol/protocol.dart';

import '../support/host_harness.dart';
import '../support/night_harness.dart';
import 'ob_phone.dart';
import 'opening_support.dart';
import 'systest_support.dart';

/// The capabilities of a phone of the new build: the choices and the opening and city messages.
const newPhoneCapabilities = [Capability.choices, Capability.opening, Capability.city];

/// A real host (a WebSocket server and its game host) under the app's own screens, so the real start card runs the
/// opening over real phones: [ObStartCard.open] leaves the night's start card up.
final class ObStartCard {
  ObStartCard._(this.t, this.phones, this.real);

  /// The system test whose server and game host the app uses.
  final Systest t;

  /// The raw phones, by id.
  final Map<String, ObPhone> phones;

  /// The real phones (a [ControllerClient] each, of the new build), `real-1` up.
  final List<SystestPhone> real;

  /// The app's providers.
  ProviderContainer get container => appContainer(t.tester);

  /// Opens the host, joins [newPhones] phones of the new build and [oldPhones] of the old one, adds a local player when
  /// [localPlayer], saves [settings] and opens the start card. [realPhones] more phones of the new build are real
  /// controller clients; [overrides] go to the app's providers.
  static Future<ObStartCard> open(
    WidgetTester tester, {
    int newPhones = 2,
    int oldPhones = 0,
    bool localPlayer = false,
    NightSettings settings = cityRushNight,
    int realPhones = 0,
    List<Override> overrides = const [],
  }) async {
    final t = await openSystest(tester, webSocket: true);
    await pumpHost(
      tester,
      screen: const StubHome(),
      overrides: [gameHostProvider.overrideWithValue(t.host), ...overrides],
    );
    restoreLifecycle(tester);
    if (localPlayer) t.host.addLocalPlayer(nickname: 'Keys');
    final phones = <String, ObPhone>{};
    for (var i = 1; i <= newPhones; i++) {
      phones['new-$i'] = await ObPhone.join(t, 'new-$i', capabilities: newPhoneCapabilities);
    }
    for (var i = 1; i <= oldPhones; i++) {
      phones['old-$i'] = await ObPhone.join(t, 'old-$i');
    }
    final real = [
      for (var i = 1; i <= realPhones; i++) await t.addPhone('real-$i', capabilities: newPhoneCapabilities),
    ];
    final card = ObStartCard._(t, phones, real);
    card.container.read(nightSettingsProvider.notifier).update(settings);
    await openNight(tester);
    return card;
  }

  /// The phones of the new build.
  List<ObPhone> get newOnes => [for (final e in phones.entries.where((e) => e.key.startsWith('new'))) e.value];

  /// The phones of the old build.
  List<ObPhone> get oldOnes => [for (final e in phones.entries.where((e) => e.key.startsWith('old'))) e.value];

  /// Lets what is in flight on the sockets arrive.
  Future<void> settle() => t.settle();
}
