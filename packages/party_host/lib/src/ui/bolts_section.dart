import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:toy_look/toy_look.dart';

import '../bolts_setting.dart';
import '../text/bolts_text.dart';
import 'host_button.dart';
import 'night_setup_widgets.dart';

/// The host settings' "Bolts" section: the build cost, the Bolts for each finishing place (1 to 8) and the save bonus,
/// each a stepper that stops at its bounds, and a button that puts every value back to the standard one. Every change
/// goes through [boltsSettingsProvider], so it is saved; a night reads the values once, when it starts.
class BoltsSection extends ConsumerWidget {
  const BoltsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(boltsSettingsProvider);
    final notifier = ref.read(boltsSettingsProvider.notifier);
    final colors = ToyLookScope.of(context).colors;
    final style = nightSetupBodyStyle(context, colors.onBackground);
    return Padding(
      padding: const EdgeInsets.only(bottom: ToySizes.space24),
      child: Column(
        key: const Key('boltsSection'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            BoltsText.title,
            key: const Key('boltsTitle'),
            style: style.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: ToySizes.space8),
          BoltsStepper(
            idPrefix: 'boltsBuildCost',
            label: BoltsText.buildCost,
            value: settings.shownBuildCost,
            min: boltsBuildCostMin,
            max: boltsBuildCostMax,
            onChanged: notifier.setBuildCost,
          ),
          Padding(
            padding: const EdgeInsets.only(top: ToySizes.space8),
            child: Text(BoltsText.placesTitle, style: style),
          ),
          for (var place = 1; place <= boltsPlaceCount; place++)
            BoltsStepper(
              idPrefix: 'boltsPlace$place',
              label: BoltsText.place(place),
              value: settings.placeBolts[place - 1],
              min: boltsPlaceMin,
              max: boltsPlaceMax,
              onChanged: (bolts) => notifier.setPlaceBolts(place, bolts),
            ),
          BoltsStepper(
            idPrefix: 'boltsSaveBonus',
            label: BoltsText.saveBonus,
            value: settings.saveBonus,
            min: boltsSaveBonusMin,
            max: boltsSaveBonusMax,
            onChanged: notifier.setSaveBonus,
          ),
          const SizedBox(height: ToySizes.space8),
          Align(
            alignment: Alignment.centerLeft,
            child: HostButton(
              key: const Key('boltsResetDefaults'),
              label: BoltsText.resetDefaults,
              icon: Icons.restart_alt,
              onPressed: notifier.resetToDefaults,
            ),
          ),
        ],
      ),
    );
  }
}

/// One compact row of the Bolts section: a [label], a minus chip, the [value] and a plus chip. The chips carry the keys
/// `<idPrefix>Minus` and `<idPrefix>Plus` and the value text `<idPrefix>Value`; a chip at its bound is unpickable.
class BoltsStepper extends StatelessWidget {
  const BoltsStepper({
    super.key,
    required this.idPrefix,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String idPrefix;
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  /// A minus or plus button, at least [nightSetupTouchDp] on the device; a null [onPressed] is a button at its bound.
  Widget _step(BuildContext context, Key key, String text, VoidCallback? onPressed) {
    final touchPx = nightSetupAtLeastDp(context, 0, nightSetupTouchDp);
    return ConstrainedBox(
      constraints: BoxConstraints(minWidth: touchPx, minHeight: touchPx),
      child: HostButton(key: key, label: text, onPressed: onPressed, compact: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = ToyLookScope.of(context).colors;
    final style = nightSetupBodyStyle(context, colors.onBackground);
    return Padding(
      padding: const EdgeInsets.only(bottom: ToySizes.space8),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          _step(context, Key('${idPrefix}Minus'), '-', value > min ? () => onChanged(value - 1) : null),
          SizedBox(
            width: 56,
            child: Text('$value', key: Key('${idPrefix}Value'), style: style, textAlign: TextAlign.center),
          ),
          _step(context, Key('${idPrefix}Plus'), '+', value < max ? () => onChanged(value + 1) : null),
        ],
      ),
    );
  }
}
