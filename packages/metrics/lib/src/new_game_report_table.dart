/// Shared helpers of the new game's tables: grouping, the "few" rule and
/// number formats. A group under [fewBelow] shows its count and "few" in
/// every stat cell, so a small group never shows a number.
library;

import 'new_game_report_data.dart';
import 'report_table.dart';

const fewBelow = 5;

/// Items by [key]; an item whose key is null is left out.
Map<String, List<T>> groupBy<T>(Iterable<T> items, String? Function(T) key) {
  final out = <String, List<T>>{};
  for (final item in items) {
    final k = key(item);
    if (k != null) (out[k] ??= []).add(item);
  }
  return out;
}

/// Labels in order: numbers by value, text by name, [unknown] last.
int compareLabels(String a, String b) {
  if (a == unknown || b == unknown) return (a == unknown ? 1 : 0) - (b == unknown ? 1 : 0);
  final x = num.tryParse(a);
  final y = num.tryParse(b);
  if (x != null && y != null) return x.compareTo(y);
  return a.compareTo(b);
}

/// A number with one decimal, or none when it is whole. Null (nothing
/// counted) shows as "-".
String fmt(double? v) {
  if (v == null) return '-';
  return v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);
}

/// The sum of [values], or null when there are none.
double? sumOf(Iterable<double> values) {
  final list = values.toList();
  if (list.isEmpty) return null;
  return list.reduce((a, b) => a + b);
}

/// The mean of [values], or null when there are none.
double? meanOf(Iterable<double> values) {
  final list = values.toList();
  if (list.isEmpty) return null;
  return list.reduce((a, b) => a + b) / list.length;
}

/// The largest of [values], or null when there are none.
double? maxOf(Iterable<double> values) {
  final list = values.toList();
  if (list.isEmpty) return null;
  return list.reduce((a, b) => a > b ? a : b);
}

/// A table with one row per group: the label, the count of items (under
/// [countHeader]), then [cells] of the group. A group under [fewBelow] shows
/// "few" in every stat cell. Use [statHeaders] ['Note'] and cells [''] for a
/// count-only table.
String groupTable<T>(
  String title,
  String labelHeader,
  String countHeader,
  Map<String, List<T>> groups,
  List<String> statHeaders,
  List<String> Function(List<T>) cells,
) {
  final labels = groups.keys.toList()..sort(compareLabels);
  final rows = [
    for (final label in labels)
      [
        label,
        '${groups[label]!.length}',
        if (groups[label]!.length < fewBelow) ...List.filled(statHeaders.length, 'few') else ...cells(groups[label]!),
      ],
  ];
  return plainTable(title, [labelHeader, countHeader, ...statHeaders], rows);
}
