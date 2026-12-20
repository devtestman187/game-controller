part of 'diagnostics_screen.dart';

/// The Diagnostics "3D map" section (batch A3): the last problem the 3D map kept, whether it is on, a button to turn it
/// back on, and a list that arms a test problem for the next start. Shown only with keep-running on and a run store.
class _Map3dSection extends ConsumerStatefulWidget {
  const _Map3dSection(this.store);

  final party.GodotRunStore store;

  @override
  ConsumerState<_Map3dSection> createState() => _Map3dSectionState();
}

class _Map3dSectionState extends ConsumerState<_Map3dSection> {
  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final allowed = store.allowed;
    return _Section(
      key: const Key('map3dSection'),
      SettingsText.map3dHeading,
      [
        (SettingsText.map3dProblemRow, _lastProblemText(store)),
        (SettingsText.map3dRow, allowed ? SettingsText.map3dOn : SettingsText.map3dOffAfterProblem),
      ],
      footer: [
        if (!allowed)
          ToyButton(
            label: SettingsText.map3dTurnOn,
            onPressed: () {
              ref.read(godotAllowAgainProvider)();
              // The block is read from disk, so the section asks again.
              setState(() {});
            },
          ),
        ToyButton(
          label: SettingsText.map3dTestCrash,
          onPressed: () => showDialog<void>(
            context: context,
            builder: (dialogContext) => _TestList(
              onChoose: (kind) {
                ref.read(godotTestProblemProvider.notifier).arm(kind);
                Navigator.of(dialogContext).pop();
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// The time and step of the kept problem's last readable line, or the "None" text when none is kept.
String _lastProblemText(party.GodotRunStore store) {
  final lines = store.lastProblem;
  if (lines == null) return SettingsText.map3dNone;
  for (final text in lines.reversed) {
    final line = party.GodotRecordLine.parse(text);
    if (line == null) continue;
    // `2026-12-19T10:00:00.000Z` reads as `2026-12-19 10:00:00 UTC`.
    final t = line.time;
    return '${t.substring(0, 10)} ${t.substring(11, 19)} UTC, ${line.step.name}';
  }
  return SettingsText.map3dNone;
}

/// The list of test problems: one toy button each, in a dialog that scrolls when a short screen leaves it too little.
class _TestList extends StatelessWidget {
  const _TestList({required this.onChoose});

  /// The same 520 px sheet width as the host start sheet, on the phone's look.
  static const _widthShare = 520 / 48;

  final void Function(GodotTestProblem kind) onChoose;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    const choices = [
      (SettingsText.map3dTestChoiceCrash, GodotTestProblem.crash),
      (SettingsText.map3dTestChoiceAppCloses, GodotTestProblem.exit),
      (SettingsText.map3dTestChoiceFreeze, GodotTestProblem.hang),
      (SettingsText.map3dTestChoiceNeverStarts, GodotTestProblem.noready),
      (SettingsText.map3dTestChoiceNone, GodotTestProblem.none),
    ];
    return Dialog(
      key: const Key('map3dTestList'),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: look.sizes.buttonHeight * _widthShare),
        child: SingleChildScrollView(
          child: ToyCard(
            header: SettingsText.map3dTestCrash,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (label, kind) in choices) ...[
                  ToyButton(label: label, onPressed: () => onChoose(kind)),
                  const SizedBox(height: ToySizes.space8),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
