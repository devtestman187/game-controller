import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:metrics/metrics.dart' hide Controls;
import 'package:toy_look/toy_look.dart';

import '../consent/consent_prompts.dart';
import '../consent/consent_state.dart';
import '../crash/crash_reporter.dart';
import '../providers.dart';
import '../stats_service.dart';
import '../stats_state.dart';
import '../text/consent_text.dart';
import '../text/host_text.dart';
import 'host_button.dart';
import 'host_card_button.dart';
import 'host_screen.dart';

part 'stats_screen_widgets.dart';

/// The Stats screen (PRD v2 T18): each session's summary for each phone and
/// input mode, Export of the session files, and the stats sharing choice
/// (T19). Works with the remote.
class StatsScreen extends ConsumerStatefulWidget {
  const StatsScreen({super.key});

  @override
  ConsumerState<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends ConsumerState<StatsScreen> {
  List<SessionFile> _sessions = const [];
  int _selected = 0;
  bool _loading = true;
  bool _failed = false;

  /// Whether a read of the saved sessions is still going. A Retry pressed
  /// while one is going reads nothing, so two quick presses cannot race and a slow
  /// failure cannot cover a newer table; it clears when the read ends,
  /// whether it worked or failed (M14 sentry1).
  bool _reading = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  /// Reads the saved sessions, as Retry does again: the read's own failure
  /// becomes the screen's error state and a crash report, so it never
  /// leaves the screen on its spinner and never throws on unhandled (M14
  /// sentry1). A second call while one read is going does nothing.
  Future<void> _load() {
    if (_reading) return Future<void>.value();
    _reading = true;
    return CrashReports.guard(_readSessions(), where: 'stats_load').whenComplete(() => _reading = false);
  }

  Future<void> _readSessions() async {
    final List<SessionFile> list;
    try {
      list = await ref.read(statsServiceProvider).sessions();
    } on Object {
      if (mounted) {
        setState(() {
          _failed = true;
          _loading = false;
        });
      }
      // The guard above reports it, under the stats_load tag.
      rethrow;
    }
    if (!mounted) return;
    setState(() {
      _sessions = list;
      _loading = false;
      _failed = false;
      _selected = _selected.clamp(0, list.isEmpty ? 0 : list.length);
    });
  }

  Future<void> _export() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final path = await ref.read(statsServiceProvider).exportAll();
      messenger.showSnackBar(SnackBar(content: Text(HostText.savedTo(path)), duration: const Duration(seconds: 8)));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(HostText.exportFailed(e))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final stats = ref.watch(statsStateProvider);
    // The live session first, then the saved ones (newest first).
    final current = stats.current;
    final entries = [
      if (current != null) (label: HostText.now, summary: current),
      for (final f in _sessions)
        if (f.id != current?['id']) (label: HostText.sessionTitle(f.summary), summary: f.summary),
    ];
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop()},
      child: HostScreen(
        title: HostText.stats,
        actions: [
          _SharingButton(consent: stats.consent),
          const _CrashSharingButton(),
          _ExportButton(onPressed: _export),
        ],
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(ToySizes.space16),
            child: _StatsBody(
              stats: stats,
              read: _SessionsRead(
                entries: entries,
                selected: _selected,
                onSelect: (i) => setState(() => _selected = i),
                isLoading: _loading,
                hasFailed: _failed,
                onRetry: () => unawaited(_load()),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One session on the paper: for each phone and input mode, time, presses,
/// empty taps, near misses and input delay (PRD v2 M9's first acceptance
/// test). Its length and rounds head the card, the note under the table
/// explains the columns.
class SessionView extends StatelessWidget {
  const SessionView({super.key, required this.summary});

  final Map<String, Object?> summary;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final rows = rowsOf(summary)..sort((a, b) => a.install.compareTo(b.install));
    final players = {
      for (final p in (summary['players'] as List?) ?? const [])
        if (p is Map && (p['install'] == null || p['install'] is String)) p['install'] as String?: p,
    };
    return ToyCard(
      padding: const EdgeInsets.all(ToySizes.space24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(HostText.sessionLine(summary), style: look.type.button),
          const SizedBox(height: ToySizes.space16),
          _SessionTable(rows: rows, players: players),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: ToySizes.space12),
              child: Text(HostText.noPlayersYet, style: look.type.body),
            ),
          const SizedBox(height: ToySizes.space16),
          Text(HostText.inputDelayNote, style: look.type.body),
        ],
      ),
    );
  }
}

/// One row for each phone and input mode.
class _SessionTable extends StatelessWidget {
  const _SessionTable({required this.rows, required this.players});

  final List<ModeRow> rows;

  /// Each phone's entry in the summary, by install id.
  final Map<String?, Map<Object?, Object?>> players;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final heading = look.type.button.copyWith(color: look.colors.inkSoft);
    return Table(
      key: const Key('sessionTable'),
      defaultColumnWidth: const IntrinsicColumnWidth(),
      children: [
        TableRow(children: [for (final h in HostText.sessionHeaders) _Cell(h, style: heading)]),
        for (final r in rows)
          TableRow(
            children: [
              _Cell(HostText.playerKind(players[r.install], r.deviceKind == 'unknown' ? r.platform : r.deviceKind)),
              _Cell(HostText.modeRow(r.mode)),
              _Cell(HostText.timePlaying(r.activeMs)),
              _Cell('${r.presses}'),
              _Cell('${r.empty}'),
              _Cell('${r.near}'),
              _Cell('${r.slide}'),
              _Cell(r.inputMedianMs == null ? HostText.dash : HostText.inputDelayRow(r.inputMedianMs!, r.inputP95Ms)),
              _Cell(
                r.good + r.okay + r.bad == 0
                    ? HostText.dash
                    : [
                        if (r.good > 0) '${r.good} good',
                        if (r.okay > 0) '${r.okay} okay',
                        if (r.bad > 0) '${r.bad} bad',
                      ].join(', '),
              ),
            ],
          ),
      ],
    );
  }
}

/// One cell of the table, on the paper.
class _Cell extends StatelessWidget {
  const _Cell(this.text, {this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: ToySizes.space24, bottom: ToySizes.space8),
    child: Text(text, style: style ?? ToyLookScope.of(context).type.body),
  );
}
