import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:puzzle_game/puzzle_game.dart' show Level;
import 'package:toy_look/toy_look.dart';

import '../arena_settings_provider.dart';
import '../night/night_pick.dart';
import '../night/night_settings.dart';
import '../night/night_setup_options.dart';
import '../night/night_state.dart';
import '../night/party_night.dart';
import '../night/variant.dart';
import '../providers.dart' show rallyOfferedProvider;
import '../text/night_setup_text.dart';
import 'bolts_section.dart';
import 'city_rush_length.dart';
import 'host_button.dart';
import 'host_frame_screen.dart';
import 'night_footer_buttons.dart';
import 'night_setup_widgets.dart';
import 'scroll_more_hint.dart';
import 'show_intro_row.dart';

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

/// "Set up your night" (M17 night2b d2g): the length, the games, how hard and who picks the next game on one screen
/// that fits a phone as it fits a TV.
///
/// It is a [HostFrameScreen] whose body is one scrolling list, the frame's one region that may scroll: each setting is
/// a row (a label above a wrap of chips), so on a 360x640 or 320x640 phone, where the 960 px frame is drawn at a third
/// of its size, a row is reached by scrolling and nothing is shrunk. The chips are at least 48 dp tall on the device
/// ([NightSetupChip]). The Done button is the footer's, so it is always on screen. A night already running shows the
/// settings read-only. Every change goes through the settings' notifier, so it is saved.
class NightSetupScreen extends ConsumerWidget {
  const NightSetupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(nightSettingsProvider);
    final isRunning = ref.watch(partyNightProvider) != null;
    final colors = ToyLookScope.of(context).colors;
    void change(NightSettings next) => ref.read(nightSettingsProvider.notifier).update(next);
    Level tier(String mapId) => mapTierLevel(ref.read(arenaMapLibraryProvider).value, mapId);
    final rallyOffered = ref.watch(rallyOfferedProvider);
    VoidCallback? edit(NightSettings Function() next) => isRunning ? null : () => change(next());
    final text = nightSetupBodyStyle(context, colors.onBackground);
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop()},
      child: HostFrameScreen(
        title: NightSetupText.title,
        body: ScrollMoreHint(
          child: ListView(
            key: const Key('nightSetupList'),
            children: [
              const SizedBox(height: ToySizes.space8),
              // The Kids preset is a button of the list, not of the footer: the footer is 84 frame px, which is below
              // 48 dp on a phone, and a chip of the list is not.
              Padding(
                padding: const EdgeInsets.only(bottom: ToySizes.space24),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: NightSetupChip(
                    key: const Key('setupKids'),
                    label: NightSetupText.kidsNight,
                    isSelected: settings.isKids,
                    onPressed: isRunning ? null : ref.read(nightSettingsProvider.notifier).useKids,
                  ),
                ),
              ),
              // The intro switch is on the first screenful, not at the list's end: a list builds only what it shows,
              // so a row below the fold cannot be found (or focused) without scrolling to it first.
              const ShowIntroRow(),
              ..._rows(settings, edit, tier, rallyOffered: rallyOffered),
              const BoltsSection(),
              Text(NightSetupText.catNote, style: text),
              const SizedBox(height: ToySizes.space24),
            ],
          ),
        ),
        footer: [
          SizedBox(
            width: nightFooterButtonWidthFor(context, NightSetupText.done),
            child: HostButton(
              key: const Key('setupDone'),
              label: NightSetupText.done,
              icon: Icons.check,
              autofocus: true,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
        ],
      ),
    );
  }

  /// The night type row: a Quick night, or City Rush, which is five games only.
  Widget _nightTypeRow(NightSettings settings, VoidCallback? Function(NightSettings Function()) edit) {
    return NightSetupRow(
      label: NightSetupText.nightType,
      help: settings.cityRush ? NightSetupText.cityRushHelp : null,
      children: [
        NightSetupChip(
          key: const Key('setupNightType-quick'),
          label: NightSetupText.quickNight,
          isSelected: !settings.cityRush,
          onPressed: edit(() => settings.copyWith(cityRush: false)),
        ),
        NightSetupChip(
          key: const Key('setupNightType-cityRush'),
          label: NightSetupText.cityRushNight,
          isSelected: settings.cityRush,
          onPressed: edit(() => settings.copyWith(cityRush: true)),
        ),
      ],
    );
  }

  /// The six settings rows: night type, how long, games, easiest, hardest and who picks.
  List<Widget> _rows(
    NightSettings settings,
    VoidCallback? Function(NightSettings Function()) edit,
    Level Function(String) tier, {
    required bool rallyOffered,
  }) {
    final gamesOn = NightSetupOptions.gamesOn(settings, rallyOffered: rallyOffered);
    return [
      _nightTypeRow(settings, edit),
      NightSetupRow(
        label: NightSetupText.howLong,
        children: [
          // City Rush is five games only: the start card's fixed pill stands where the chips would be.
          if (settings.cityRush)
            const CityRushLength()
          else
            for (final length in NightSetupOptions.offeredLengths)
              NightSetupChip(
                key: Key('setupLength-${length.name}'),
                label: length == NightLength.three ? NightSetupText.threeRounds : NightSetupText.fiveRounds,
                isSelected: settings.length == length,
                onPressed: edit(() => settings.copyWith(length: length)),
              ),
        ],
      ),
      NightSetupRow(
        label: NightSetupText.games,
        children: [
          for (final game in NightSetupOptions.offeredGamesFor(rallyOffered: rallyOffered))
            NightSetupChip(
              key: Key('setupGame-${game.name}'),
              label: NightSetupText.gameName(game),
              isSelected: gamesOn.contains(game),
              onPressed: edit(() => NightSetupOptions.togglePoolGame(settings, game, tier, rallyOffered: rallyOffered)),
            ),
        ],
      ),
      if (rallyOffered && _poolNamesRally(settings)) ..._rallyRows(settings, edit),
      ..._rangeRows(settings, edit, tier, rallyOffered: rallyOffered),
      NightSetupRow(
        label: NightSetupText.whoPicks,
        help: NightSetupText.pickerHelp(settings.picker),
        children: [
          for (final picker in NightSetupOptions.offeredPickers)
            NightSetupChip(
              key: Key('setupPicker-${picker.name}'),
              label: NightSetupText.pickerName(picker),
              isSelected: settings.picker == picker,
              onPressed: edit(() => settings.copyWith(picker: picker)),
            ),
        ],
      ),
    ];
  }

  /// Whether the pool names Wind-Up Rally, by its name or one of its variant ids: that is what shows the rally's rows.
  bool _poolNamesRally(NightSettings settings) => settings.pool.any(
    (entry) => entry == VariantGame.windUpRally.name || entry.startsWith('${VariantGame.windUpRally.name}:'),
  );

  /// The Wind-Up Rally's three rows: the laps (3, 4 or 5), the steering help (off, light or strong) and the drift
  /// (quick, normal or slow).
  List<Widget> _rallyRows(NightSettings settings, VoidCallback? Function(NightSettings Function()) edit) {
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
  Widget _carSizeStepper(NightSettings settings, VoidCallback? Function(NightSettings Function()) edit) {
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
  Widget _speedStepper(NightSettings settings, VoidCallback? Function(NightSettings Function()) edit) {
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
  List<Widget> _rangeRows(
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
