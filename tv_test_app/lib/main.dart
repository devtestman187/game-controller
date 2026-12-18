import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:godot_host/godot_host.dart';
import 'package:party_host/party_host.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'src/debug_start.dart';
import 'src/keyboard_player.dart';
import 'src/tv_host_presence.dart';
import 'src/tv_host_setup.dart';
import 'src/tv_text.dart';
import 'src/ui/home/home_screen.dart';
import 'src/ui/rally_bench_scene.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  // This instance's crash reporting, before any screen can go wrong: on from
  // the start only after a yes, and only with a DSN (design sentry-consent.md).
  final crashReporter = await tvStartCrashReporting(prefs);
  // The look's shader, loaded before the first screen (M13 design section 6):
  // a slow TV box shows its splash a little longer rather than a stalled first
  // menu, and the Canvas fallback draws everything if it doesn't arrive.
  final shaders = await ToyShaders.load().timeout(toyShaderLoadTimeout, onTimeout: () => ToyShaders.none);
  // The fonts' licences, for the licence page only, so nothing waits for them.
  unawaited(registerToyFontLicenses());
  // The shell's own inputs for the host: its identity, its folders and its
  // uploader come from `tv_host_setup.dart`, its local player from the
  // keyboard player on a desktop (M12 design §2.6).
  runApp(
    ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        // This build asks the crash question only where a report could go, and
        // the answer turns that reporter on or off live (design sentry-consent.md).
        crashAvailableProvider.overrideWithValue(sentryDsn.isNotEmpty),
        crashReporterProvider.overrideWithValue(crashReporter),
        // The lobby whose names a crash report must hide (design
        // sentry-consent.md): this TV's own players.
        crashLobbyProvider.overrideWith((ref) => ref.watch(gamePlayersProvider)),
        hostIdentityProvider.overrideWithValue(tvHostIdentity()),
        hostDirectoriesProvider.overrideWithValue(const TvDirectories()),
        sessionUploaderProvider.overrideWith((ref) => tvUploader()),
        localPlayerSourceProvider.overrideWithValue(tvKeyboardPlayer),
        // The dev build shares its game with the phones when SHARE_VIEW names
        // it, so a measuring run needs only the TV and a joined phone (m12
        // §2.9).
        shareViewProvider.overrideWithValue(shareViewEnabled()),
        // The map's corners live: window lights, walkers and chimney smoke.
        cityLifeProvider.overrideWithValue(true),
        // The TV's away state, so the phones that show the game say it is
        // waiting for the host while the app is hidden (M16 item 2).
        hostAwayProvider.overrideWith((ref) => ref.watch(tvHostPresenceProvider).away),
        // The host's music plays on while the Godot map home is in front (nothing in front: a build without Godot).
        godotInFrontOverride,
        // This is the TV (M13): the TV's type and sizes, and the shader it
        // just loaded.
        toyTvProvider.overrideWithValue(true),
        toyShadersProvider.overrideWithValue(shaders),
      ],
      child: const TvTestApp(),
    ),
  );
}

/// The app in the toy look (M13): the look over everything, and the theme made
/// from it, so every screen and every route draws in it.
class TvTestApp extends ConsumerWidget {
  const TvTestApp({super.key, this.game = startGame});

  /// The game to start in, from the build's `START_GAME` (see
  /// `debug_start.dart`); tests pass one in.
  final String game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final look = ref.watch(toyLookProvider);
    // Keeps the crash reports free of the lobby's names (design
    // sentry-consent.md).
    ref.watch(crashNamesProvider);
    // The TV's host presence for the app's whole life (M16 item 2): hidden
    // while the app is hidden, so the phones it hosts show the away card.
    ref.watch(tvHostPresenceProvider);
    // The Godot map home's hooks into the night (GODOT_HOST builds only; a no-op otherwise).
    ref.watch(godotHomeDriverProvider);
    return ToyLookScope(
      look: look,
      child: Shortcuts(
        // The remote's OK button and the gamepad's A press what has the focus.
        shortcuts: hostActivateShortcuts,
        child: MaterialApp(
          title: TvText.name,
          navigatorKey: tvNavigatorKey,
          // The phones work every screen like the remote (PRD v2 T21), and
          // every screen, dialog and overlay is drawn in the host's frame
          // (M16 phonehost1 S1, DESIGN section 5).
          builder: (context, child) =>
              CityBoardTimeRoot(child: hostFrameBuilder(context, ControllerMenus(child: child!))),
          debugShowCheckedModeBanner: false,
          theme: toyTheme(look),
          // A page's push or pop works the palette out again (design D1),
          // never a dialog's.
          navigatorObservers: [ref.watch(toyLookRouteObserverProvider)],
          // The CITY_BENCH map-redesign benchmark entry: with the define on,
          // the app opens on the bench scene; normal builds are unchanged.
          // The RALLY_BENCH entry works the same way, for the rally viewer.
          home: cityBenchEnabled
              ? const CityBenchScene()
              : rallyBenchEnabled
              ? const RallyBenchScene()
              : (debugStartScreen(game) ?? const HomeScreen()),
        ),
      ),
    );
  }
}
