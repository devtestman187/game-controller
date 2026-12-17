import 'package:flutter_test/flutter_test.dart';
import 'package:tvtest/src/godot_night_stats.dart';

// Visit 1 is never counted in the night figures (only visits 2 and later are).
final _visit1 = const NightVisitStats(0, [NightReport(100, 60, 99.0, 10)]);

// Spike visit: the first window (500 ms after shown) is 33.3, then 25.8, 23.8, 24.0.
final _spike = const NightVisitStats(1000, [
  NightReport(1500, 50, 33.3, 9),
  NightReport(2500, 58, 25.8, 9),
  NightReport(3500, 59, 23.8, 9),
  NightReport(4500, 59, 24.0, 9),
]);

// Calm visit: first window 27.0, then 22.0, 21.0, 21.5.
final _calm = const NightVisitStats(10000, [
  NightReport(10500, 50, 27.0, 9),
  NightReport(11500, 59, 22.0, 9),
  NightReport(12500, 59, 21.0, 9),
  NightReport(13500, 59, 21.5, 9),
]);

void main() {
  test('a spike first window is shown apart from the rest of its visit', () {
    expect(visitWindowText(_spike), 'first 33.3 ms rest worst 25.8 ms');
  });

  test('a visit with one report has a first window and no rest', () {
    final one = const NightVisitStats(1000, [NightReport(1500, 50, 30.0, 9)]);
    expect(visitWindowText(one), 'first 30.0 ms rest worst none');
  });

  test('a visit never shown has no first window', () {
    expect(visitWindowText(const NightVisitStats(null, [])), 'first none');
  });

  test('the strict night figure counts reports 1 s or more after shown, as before', () {
    // Visits 2+: spike 25.8, 23.8, 24.0 and calm 22.0, 21.0, 21.5 (the 33.3 and 27.0 windows are under 1 s).
    expect(p95Summary([_visit1, _spike, _calm]), 'p95 worst 25.8 ms over 6 reports (visits 2+)');
  });

  test('the strict night figure says too few reports under 3', () {
    final spikeOnly = const NightVisitStats(1000, [
      NightReport(1500, 50, 33.3, 9),
      NightReport(2500, 58, 25.8, 9),
      NightReport(3500, 59, 23.8, 9),
    ]);
    expect(p95Summary([_visit1, spikeOnly]), 'p95 too few reports');
  });

  test('the first-window line names the visit with the worst first window and the rest worst', () {
    expect(
      firstWindowSummary([_visit1, _spike, _calm]),
      'first-window worst 33.3 ms (visit 2); rest worst 25.8 ms over 6 reports (visits 2+)',
    );
  });

  test('the first-window line finds a later visit when it has the worst first window', () {
    const neverShown = NightVisitStats(null, []);
    expect(
      firstWindowSummary([_visit1, neverShown, _calm]),
      'first-window worst 27.0 ms (visit 3); rest worst 22.0 ms over 3 reports (visits 2+)',
    );
  });

  test('the first-window line with no visits 2+ shows none', () {
    expect(firstWindowSummary([_visit1]), 'first-window worst none; rest worst none over 0 reports (visits 2+)');
  });
}
