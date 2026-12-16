import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:puzzle_game/puzzle_game.dart' show Level;
import 'package:toy_look/toy_look.dart';

import '../arena_settings_provider.dart';
import '../night/night_pick.dart';
import '../night/night_settings.dart';
import '../night/night_setup_options.dart';
import '../night/party_night.dart';
import '../night/variant.dart';
import '../providers.dart' show rallyOfferedProvider;
import '../text/night_setup_text.dart';
import 'night_setup_widgets.dart';

/// The Car speed's words between its minus and plus: as wide as the longest speed, "4.75x", so the plus never moves.
class _SpeedValue extends StatelessWidget {
  const _SpeedValue(this.words, {required this.widestWords, required this.valueKey});

  final String words;

  /// The longest words the value ever shows: the chip is as wide as these.
  final String widestWords;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    final style = nightSetupBodyStyle(context, ToyLookScope.of(context).colors.onBackground);
    final widest = TextPainter(
      text: TextSpan(text: widestWords, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    return SizedBox(
      width: widest.width.ceilToDouble() + 2,
      child: Text(words, key: valueKey, style: style, textAlign: TextAlign.center, maxLines: 1),
    );
  }
}

/// The night's game-specific rows of "Set up your night": the Wind-Up Rally's rows (laps, steering help, drift, car
/// speed and car size) when the pool names Wind-Up Rally, then the easiest and hardest rows. It reads the settings
/// and saves each change through the settings' notifier; a night already running shows them read-only.
class NightGameRows extends ConsumerWidget {
  const NightGameRows({super.key, this.editWhileRunning = false});

  /// Whether the rows may be changed while a night runs: the settings screen between games sets it (every round reads
  /// the settings afresh); the setup screen leaves it off, so a running night's setup shows read-only.
  final bool editWhileRunning;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Stretched, so each row gets the width the list gives it, as it does when it is a direct child of the list.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows(ref, editWhileRunning: editWhileRunning),
    );
  }

  /// The rows as separate widgets, for a list that wants them as its own children (the night setup list builds only
  /// what it shows, and a row's height changing inside one child would move the list's extent during layout).
  static List<Widget> rows(WidgetRef ref, {bool editWhileRunning = false}) {
    final settings = ref.watch(nightSettingsProvider);
    final isRunning = !editWhileRunning && ref.watch(partyNightProvider) != null;
    final rallyOffered = ref.watch(rallyOfferedProvider);
    void change(NightSettings next) => ref.read(nightSettingsProvider.notifier).update(next);
    Level tier(String mapId) => mapTierLevel(ref.read(arenaMapLibraryProvider).value, mapId);
    VoidCallback? edit(NightSettings Function() next) => isRunning ? null : () => change(next());
    return [
      if (rallyOffered && _poolNamesRally(settings)) ..._rallyRows(settings, edit),
      ..._rangeRows(settings, edit, tier, rallyOffered: rallyOffered),
    ];
  }

  /// Whether the pool names Wind-Up Rally, by its name or one of its variant ids: that is what shows the rally's rows.
  static bool _poolNamesRally(NightSettings settings) => settings.pool.any(
    (entry) => entry == VariantGame.windUpRally.name || entry.startsWith('${VariantGame.windUpRally.name}:'),
  );

  /// The Wind-Up Rally's five rows: the laps (3, 4 or 5), the steering help (off, light or strong), the drift
  /// (quick, normal or slow), the car speed and the car size.
  static List<Widget> _rallyRows(NightSettings settings, VoidCallback? Function(NightSettings Function()) edit) {
    return [
      NightSetupRow(
        label: NightSetupText.laps,
        children: [
          for (final laps in rallyLapChoices)
            NightSetupChip(
              key: Key('setupRallyLaps-$laps'),
              label: NightSetupText.lapsName(laps),
              isSelected: settings.rallyLaps == laps,
              onPressed: edit(() => settings.copyWith(rallyLaps: laps)),
            ),
        ],
      ),
      NightSetupRow(
        label: NightSetupText.steeringHelp,
        children: [
          for (final help in RallySteeringHelp.values)
            NightSetupChip(
              key: Key('setupRallyHelp-${help.name}'),
              label: NightSetupText.steeringHelpName(help),
              isSelected: settings.steeringHelp == help,
              onPressed: edit(() => settings.copyWith(steeringHelp: help)),
            ),
        ],
      ),
      NightSetupRow(
        label: NightSetupText.drift,
        children: [
          for (final drift in RallyDrift.values)
            NightSetupChip(
              key: Key('setupRallyDrift-${drift.name}'),
              label: NightSetupText.driftName(drift),
              isSelected: settings.drift == drift,
              onPressed: edit(() => settings.copyWith(drift: drift)),
            ),
        ],
      ),
      NightSetupRow(label: NightSetupText.carSpeed, children: [_speedStepper(settings, edit)]),
      NightSetupRow(label: NightSetupText.carSize, children: [_carSizeStepper(settings, edit)]),
    ];
  }

  /// The Car size's minus, size and plus in one [Row]. Minus makes the cars smaller and plus bigger, one place in
  /// [rallyCarSizeChoices] (listed from 100% down) per press, and saves. At 50% minus and at 100% plus the press does
  /// nothing, but the chip keeps a callback so it stays focusable: the remote's focus would be lost on a null one.
  static Widget _carSizeStepper(NightSettings settings, VoidCallback? Function(NightSettings Function()) edit) {
    final index = rallyCarSizeChoices.indexOf(settings.rallyCarSize);
    VoidCallback? step(int by) {
      final target = index + by;
      if (target < 0 || target >= rallyCarSizeChoices.length) {
        return edit(() => settings) == null ? null : () {};
      }
      return edit(() => settings.copyWith(rallyCarSize: rallyCarSizeChoices[target]));
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        NightSetupChip(
          key: const Key('setupRallyCarSizeDown'),
          label: NightSetupText.speedDown,
          isSelected: false,
          onPressed: step(1),
        ),
        const SizedBox(width: ToySizes.space8),
        _SpeedValue(
          NightSetupText.carSizeName(settings.rallyCarSize),
          widestWords: NightSetupText.carSizeName(1.0),
          valueKey: const Key('setupRallyCarSizeValue'),
        ),
        const SizedBox(width: ToySizes.space8),
        NightSetupChip(
          key: const Key('setupRallyCarSizeUp'),
          label: NightSetupText.speedUp,
          isSelected: false,
          onPressed: step(-1),
        ),
      ],
    );
  }

  /// The Car speed's minus, speed and plus in one [Row], so the three never split over two lines. A press moves one
  /// place in [rallySpeedChoices] and saves. At 1x minus and at 5x plus the press does nothing, but the chip keeps a
  /// callback so it stays focusable: the remote's focus would be lost on a null one.
  static Widget _speedStepper(NightSettings settings, VoidCallback? Function(NightSettings Function()) edit) {
    final index = rallySpeedChoices.indexOf(settings.rallySpeed);
    VoidCallback? step(int by) {
      final target = index + by;
      if (target < 0 || target >= rallySpeedChoices.length) {
        return edit(() => settings) == null ? null : () {};
      }
      return edit(() => settings.copyWith(rallySpeed: rallySpeedChoices[target]));
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        NightSetupChip(
          key: const Key('setupRallySpeedDown'),
          label: NightSetupText.speedDown,
          isSelected: false,
          onPressed: step(-1),
        ),
        const SizedBox(width: ToySizes.space8),
        _SpeedValue(
          NightSetupText.speedName(settings.rallySpeed),
          widestWords: NightSetupText.speedName(4.75),
          valueKey: const Key('setupRallySpeedValue'),
        ),
        const SizedBox(width: ToySizes.space8),
        NightSetupChip(
          key: const Key('setupRallySpeedUp'),
          label: NightSetupText.speedUp,
          isSelected: false,
          onPressed: step(1),
        ),
      ],
    );
  }

  /// The easiest and hardest rows.
  static List<Widget> _rangeRows(
    NightSettings settings,
    VoidCallback? Function(NightSettings Function()) edit,
    Level Function(String) tier, {
    required bool rallyOffered,
  }) {
    return [
      NightSetupRow(
        label: NightSetupText.easiest,
        children: [
          for (final level in Level.values)
            NightSetupChip(
              key: Key('setupEasiest-${level.name}'),
              label: NightSetupText.levelName(level),
              isSelected: settings.difficultyMin == level,
              onPressed: edit(
                () => NightSetupOptions.withDifficulty(settings, tier, min: level, rallyOffered: rallyOffered),
              ),
            ),
        ],
      ),
      NightSetupRow(
        label: NightSetupText.hardest,
        children: [
          for (final level in Level.values)
            NightSetupChip(
              key: Key('setupHardest-${level.name}'),
              label: NightSetupText.levelName(level),
              isSelected: settings.difficultyMax == level,
              onPressed: edit(
                () => NightSetupOptions.withDifficulty(settings, tier, max: level, rallyOffered: rallyOffered),
              ),
            ),
        ],
      ),
    ];
  }
}
