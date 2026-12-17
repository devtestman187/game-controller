// Pure counting for the Godot TV night test. Plain Dart, no Flutter imports, so the unit test runs without a device.
import 'dart:math' show max;

/// One `stats` report and when it arrived (the test clock).
final class NightReport {
  const NightReport(this.atMs, this.fps, this.p95, this.draws);

  final int atMs;
  final int fps;
  final double p95;
  final int draws;
}

/// One visit to Godot: when its first `shown` arrived (null if never shown) and its reports.
final class NightVisitStats {
  const NightVisitStats(this.shownAtMs, this.reports);

  final int? shownAtMs;
  final List<NightReport> reports;
}

/// A visit's first window (the first report at or after shown) and the rest of its reports.
final class FirstWindow {
  const FirstWindow({required this.firstP95, required this.restWorstP95, required this.restCount});

  /// The first window's p95, or null when the visit has no report after shown.
  final double? firstP95;

  /// The worst p95 of the reports after the first window, or null when there are none.
  final double? restWorstP95;
  final int restCount;
}

FirstWindow firstWindow(NightVisitStats visit) {
  final shownAt = visit.shownAtMs;
  if (shownAt == null) {
    return const FirstWindow(firstP95: null, restWorstP95: null, restCount: 0);
  }
  final index = visit.reports.indexWhere((r) => r.atMs >= shownAt);
  if (index < 0) {
    return const FirstWindow(firstP95: null, restWorstP95: null, restCount: 0);
  }
  final rest = <double>[
    for (var i = 0; i < visit.reports.length; i++)
      if (i != index) visit.reports[i].p95,
  ];
  return FirstWindow(
    firstP95: visit.reports[index].p95,
    restWorstP95: rest.isEmpty ? null : rest.reduce(max),
    restCount: rest.length,
  );
}

/// The per-visit text on each `visit N` line: `first <x> ms rest worst <y> ms`, or `first none`.
String visitWindowText(NightVisitStats visit) {
  final w = firstWindow(visit);
  final first = w.firstP95;
  if (first == null) return 'first none';
  final rest = w.restWorstP95;
  return 'first ${first.toStringAsFixed(1)} ms rest worst ${rest == null ? 'none' : '${rest.toStringAsFixed(1)} ms'}';
}

/// The strict night figure: the worst p95 over the reports of visits 2 and later that arrived 1 s or more after their
/// visit's shown (the warm-up frame is left out); `p95 too few reports` under 3.
String p95Summary(List<NightVisitStats> visits) {
  final counted = <double>[];
  for (var i = 1; i < visits.length; i++) {
    final shownAt = visits[i].shownAtMs;
    if (shownAt == null) continue;
    for (final r in visits[i].reports) {
      if (r.atMs - shownAt >= 1000) counted.add(r.p95);
    }
  }
  if (counted.length < 3) return 'p95 too few reports';
  return 'p95 worst ${counted.reduce(max).toStringAsFixed(1)} ms over ${counted.length} reports (visits 2+)';
}

/// The first-window line for visits 2 and later: the worst first window (and its visit number), then the worst of the
/// other reports, with how many there were.
String firstWindowSummary(List<NightVisitStats> visits) {
  double? worstFirst;
  var worstVisit = 0;
  double? restWorst;
  var restCount = 0;
  for (var i = 1; i < visits.length; i++) {
    final w = firstWindow(visits[i]);
    final first = w.firstP95;
    if (first != null && (worstFirst == null || first > worstFirst)) {
      worstFirst = first;
      worstVisit = i + 1;
    }
    final rest = w.restWorstP95;
    if (rest != null) restWorst = restWorst == null ? rest : max(restWorst, rest);
    restCount += w.restCount;
  }
  final firstPart = worstFirst == null
      ? 'first-window worst none'
      : 'first-window worst ${worstFirst.toStringAsFixed(1)} ms (visit $worstVisit)';
  final restPart = restWorst == null
      ? 'rest worst none over 0 reports'
      : 'rest worst ${restWorst.toStringAsFixed(1)} ms over $restCount reports';
  return '$firstPart; $restPart (visits 2+)';
}
